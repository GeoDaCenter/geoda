'''
Code signing helpers for the macOS GeoDa bundle.

Signing with a Developer ID certificate uses ``codesign --timestamp``, which
contacts Apple's timestamp server for every file. A GeoDa bundle contains ~200
Homebrew dylibs (GDAL, arrow, abseil, ...), and those requests occasionally
time out or get rate limited. When that happens codesign exits non-zero with

    <path>: A timestamp was expected but was not found.

The failure is transient: the same file signs fine seconds later, and the same
build passes on a rerun. Retry it instead of failing the package.

The helpers also make sure that *every* code item the bundle ships is signed:
install_name.py copies and signs transitive Homebrew dependencies, but a dylib
added by a future Homebrew update may slip past that walk. ``sign_directory``
walks the Frameworks directory -- including the contents of nested
.framework/.bundle directories -- signs anything that is not already signed
with the expected identity, and ``verify_directory`` fails loudly if anything
is left unsigned. That is much easier to diagnose than the error the final
``codesign GeoDa.app`` used to produce:

    build/GeoDa.app: code object is not signed at all
    In subcomponent: .../Frameworks/libblosc.1.dylib

The command line also signs a single file or disk image with the same retry
behaviour (``--dmg``, no hardened runtime, optional ``-i`` identifier): the
installer DMG is signed after the app, and the same timestamp-server timeout
would otherwise fail the job one step later.

``--identity`` accepts either a certificate common name ("Developer ID
Application: ... (TEAM)") or the 40-hex SHA-1 that ``security find-identity``
prints. A hash is resolved to its common name when the certificate is in the
keychain, so the Authority check stays strict; when it cannot be resolved (the
certificate is not in this keychain), a successful ``codesign --verify
--strict`` is the strongest check available.
'''
import os
import re
import subprocess
import sys
import time

TIMESTAMP_ERROR = "A timestamp was expected but was not found"
MAX_ATTEMPTS = 5
INITIAL_DELAY = 2  # seconds, doubled after each retry

MACHO_MAGICS = (
    b'\xfe\xed\xfa\xce',  # MH_MAGIC (32-bit)
    b'\xfe\xed\xfa\xcf',  # MH_MAGIC_64
    b'\xce\xfa\xed\xfe',  # MH_CIGAM
    b'\xcf\xfa\xed\xfe',  # MH_CIGAM_64
    b'\xca\xfe\xba\xbe',  # FAT_MAGIC
    b'\xbe\xba\xfe\xca',  # FAT_CIGAM
)

SHA1_RE = re.compile(r'^[0-9a-fA-F]{40}$')
BUNDLE_SUFFIXES = ('.framework', '.bundle', '.app', '.xpc')

USAGE = '''usage: codesign_utils.py [--adhoc | --identity ID] PATH [PATH ...]
       codesign_utils.py [--adhoc | --identity ID] --frameworks DIR
       codesign_utils.py --identity ID [--dmg] [-i IDENTIFIER] DISK_IMAGE
'''


def is_macho(path):
    '''True when path looks like a Mach-O file (dylib, bundle executable...).'''
    try:
        with open(path, 'rb') as f:
            return f.read(4) in MACHO_MAGICS
    except OSError:
        return False


def sign(path, identity='', identifier='', hardened_runtime=True):
    '''Sign one file, disk image or bundle, retrying timestamp failures.

    An empty identity produces an ad-hoc signature, which is what CI uses when
    the Developer ID certificate is not available (pull requests from forks).
    Ad-hoc signatures cannot carry a secure timestamp, so --timestamp is only
    passed for a real identity. ``hardened_runtime`` is off for disk images,
    which are not executables.
    '''
    cmd = ['codesign', '--force']
    if identity:
        cmd.append('--timestamp')
        if hardened_runtime:
            cmd += ['--options', 'runtime']
        cmd += ['--sign', identity]
    else:
        cmd += ['--sign', '-']
    if identifier:
        cmd += ['--identifier', identifier]
    cmd.append(path)

    delay = INITIAL_DELAY
    last_error = ''
    for attempt in range(1, MAX_ATTEMPTS + 1):
        result = subprocess.run(cmd, capture_output=True, text=True)
        if result.returncode == 0:
            return
        last_error = (result.stderr or result.stdout or '').strip()
        # Only the timestamp failure is worth retrying: a bad identity, a
        # missing file or an unsigned nested bundle fails the same way every
        # time, and retrying would just hide the real message.
        if TIMESTAMP_ERROR not in last_error or attempt == MAX_ATTEMPTS:
            raise RuntimeError(
                'codesign failed for {} (attempt {}/{}):\n{}'.format(
                    path, attempt, MAX_ATTEMPTS, last_error))
        print('codesign attempt {}/{} failed for {}: {}'.format(
            attempt, MAX_ATTEMPTS, path, last_error))
        print('retrying in {}s ...'.format(delay))
        time.sleep(delay)
        delay *= 2


def _is_sha1(value):
    return bool(SHA1_RE.match((value or '').strip()))


_IDENTITY_CACHE = {}


def _resolve_identity(identity):
    '''Map a certificate SHA-1 to its common name when the certificate exists.

    The Xcode Run Script in GeoDa.m1.xcodeproj passes the SHA-1 that
    ``security find-identity`` prints. codesign accepts it, but the output of
    ``codesign --display`` only carries the common name, so the Authority check
    needs the mapping. Returns the input unchanged when it is already a common
    name or when the certificate is not in this keychain.
    '''
    identity = (identity or '').strip()
    if not _is_sha1(identity):
        return identity
    if identity in _IDENTITY_CACHE:
        return _IDENTITY_CACHE[identity]

    resolved = identity
    try:
        result = subprocess.run(
            ['security', 'find-identity', '-v', '-p', 'codesigning'],
            capture_output=True, text=True)
        if result.returncode == 0:
            for line in (result.stdout + result.stderr).splitlines():
                # 1) 0046C0AE0D6933F7CD8A67875F820AF13CD63439 "Developer ID Application: ... (TEAM)"
                match = re.search(r'([0-9A-Fa-f]{40})\s+"([^"]+)"', line)
                if match and match.group(1).lower() == identity.lower():
                    resolved = match.group(2)
                    break
    except OSError:
        pass
    _IDENTITY_CACHE[identity] = resolved
    return resolved


def _display_metadata(path):
    '''Return the output of codesign --display, or None if it fails.'''
    result = subprocess.run(
        ['codesign', '--display', '--verbose=2', path],
        capture_output=True, text=True)
    if result.returncode != 0:
        return None
    return result.stderr + result.stdout


def _is_adhoc(output):
    return any(line.strip() == 'Signature=adhoc' for line in output.splitlines())


def _authorities(output):
    '''Normalised values of the Authority= lines in codesign --display output.'''
    values = []
    for line in output.splitlines():
        line = line.strip()
        if line.startswith('Authority='):
            values.append(line.split('=', 1)[1].strip().casefold())
    return values


def is_signed_with(path, identity='', deep=False):
    '''True when path has a valid signature from identity (or is ad-hoc).

    ``deep`` additionally verifies nested code inside a bundle. When identity
    is a SHA-1 that cannot be resolved to a common name, the signature is
    verified but its Authority cannot be compared; a successful strict
    verification is the strongest check available in that case.
    '''
    verify = ['codesign', '--verify', '--strict']
    if deep:
        verify.append('--deep')
    verify.append(path)
    result = subprocess.run(verify, capture_output=True, text=True)
    if result.returncode != 0:
        return False

    output = _display_metadata(path)
    if output is None:
        return False

    identity = (identity or '').strip()
    if not identity:
        return _is_adhoc(output)

    resolved = _resolve_identity(identity)
    if _is_sha1(resolved):
        return True
    return resolved.casefold() in _authorities(output)


def _iter_code(directory):
    '''Yield (path, is_bundle) for every code item under directory.

    Bundle contents are yielded before the bundle itself, because nested code
    has to be signed before the bundle that contains it.
    '''
    for name in sorted(os.listdir(directory)):
        path = os.path.join(directory, name)
        if os.path.isdir(path) and not os.path.islink(path):
            if name.endswith(BUNDLE_SUFFIXES):
                for item in _iter_code(path):
                    yield item
                yield path, True
            else:
                for item in _iter_code(path):
                    yield item
        elif is_macho(path):
            yield path, False


def sign_directory(directory, identity=''):
    '''Sign every Mach-O file and bundle under directory.

    Items already signed with the expected identity are skipped, so a sweep
    over a directory that install_name.py has already signed costs no
    timestamp requests. Returns the paths that were signed.
    '''
    signed = []
    seen = set()
    for path, is_bundle in _iter_code(directory):
        real = os.path.realpath(path)
        if real in seen:
            continue
        seen.add(real)
        if is_signed_with(path, identity, deep=is_bundle):
            continue
        sign(path, identity)
        signed.append(path)
    return signed


def verify_directory(directory, identity=''):
    '''Raise if any code under directory is unsigned or has a broken signature.'''
    bad = []
    seen = set()
    for path, is_bundle in _iter_code(directory):
        real = os.path.realpath(path)
        if real in seen:
            continue
        seen.add(real)
        if not is_signed_with(path, identity, deep=is_bundle):
            bad.append(path)
    if bad:
        raise RuntimeError(
            'bundled code is not signed correctly:\n  ' + '\n  '.join(bad))


def _usage_error(message):
    sys.stderr.write('codesign_utils: {}\n{}'.format(message, USAGE))
    return 2


def main(argv):
    identity = ''
    identifier = ''
    dmg = False
    paths = []
    sweep_dirs = []

    i = 0
    while i < len(argv):
        arg = argv[i]
        if arg in ('-h', '--help'):
            print(USAGE)
            return 0
        if arg in ('--identity', '--identifier', '-i', '--frameworks'):
            if i + 1 >= len(argv):
                return _usage_error('{} requires a value'.format(arg))
            value = argv[i + 1]
            if arg == '--identity':
                identity = value
            elif arg == '--frameworks':
                sweep_dirs.append(value)
            else:
                identifier = value
            i += 2
            continue
        if arg == '--adhoc':
            identity = ''
        elif arg == '--dmg':
            dmg = True
        elif arg.startswith('-') and arg != '-':
            return _usage_error('unknown option {}'.format(arg))
        else:
            paths.append(arg)
        i += 1

    if not paths and not sweep_dirs:
        return _usage_error('nothing to sign')

    try:
        for directory in sweep_dirs:
            signed = sign_directory(directory, identity)
            print('signed {} bundled item(s) in {}'.format(
                len(signed), directory))
            verify_directory(directory, identity)

        for path in paths:
            if not os.path.exists(path):
                sys.stderr.write(
                    'codesign_utils: no such file or directory: {}\n'.format(
                        path))
                return 1
            sign(path, identity, identifier=identifier,
                 hardened_runtime=not dmg)
    except RuntimeError as exc:
        sys.stderr.write('codesign_utils: {}\n'.format(exc))
        return 1

    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))

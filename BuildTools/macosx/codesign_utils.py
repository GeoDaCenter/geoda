'''
Code signing helpers for the macOS GeoDa bundle.

Signing with a Developer ID certificate uses ``codesign --timestamp``, which
contacts Apple's timestamp server for every file. A GeoDa bundle contains ~200
Homebrew dylibs (GDAL, arrow, abseil, ...), and those requests occasionally
time out or get rate limited. When that happens codesign exits non-zero with

    <path>: A timestamp was expected but was not found.

The failure is transient: the same file signs fine seconds later, and the same
build passes on a rerun. Retry it instead of failing the package.

The helpers also make sure that *every* Mach-O file the bundle ships is signed:
install_name.py copies and signs transitive Homebrew dependencies, but a dylib
added by a future Homebrew update may slip past that walk. ``sign_directory``
sweeps the Frameworks directory and signs anything that is not already signed
with the expected identity, and ``verify_directory`` fails loudly if anything
is left unsigned -- which is much easier to diagnose than the error the final
``codesign GeoDa.app`` used to produce:

    build/GeoDa.app: code object is not signed at all
    In subcomponent: .../Frameworks/libblosc.1.dylib
'''
import os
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


def is_macho(path):
    '''True when path looks like a Mach-O file (dylib, bundle executable...).'''
    try:
        with open(path, 'rb') as f:
            return f.read(4) in MACHO_MAGICS
    except OSError:
        return False


def sign(path, identity=''):
    '''Sign one file or bundle, retrying transient timestamp failures.

    An empty identity produces an ad-hoc signature, which is what CI uses when
    the Developer ID certificate is not available (pull requests from forks).
    Ad-hoc signatures cannot carry a secure timestamp, so --timestamp is only
    passed for a real identity.
    '''
    cmd = ['codesign', '--force']
    if identity:
        cmd += ['--timestamp', '--options', 'runtime', '--sign', identity]
    else:
        cmd += ['--sign', '-']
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


def is_signed_with(path, identity=''):
    '''True when path has a valid signature from identity (or is ad-hoc).'''
    verified = subprocess.run(
        ['codesign', '--verify', '--strict', path],
        capture_output=True, text=True)
    if verified.returncode != 0:
        return False
    result = subprocess.run(
        ['codesign', '--display', '--verbose=2', path],
        capture_output=True, text=True)
    if result.returncode != 0:
        return False
    output = result.stderr + result.stdout
    if identity:
        return 'Authority={}'.format(identity) in output
    return 'Signature=adhoc' in output


BUNDLE_SUFFIXES = ('.framework', '.bundle', '.app', '.xpc')


def _iter_code(directory):
    '''Yield (path, is_bundle) for every code item under directory.'''
    for name in sorted(os.listdir(directory)):
        path = os.path.join(directory, name)
        if os.path.isdir(path) and not os.path.islink(path):
            if name.endswith(BUNDLE_SUFFIXES):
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
    for path, _ in _iter_code(directory):
        real = os.path.realpath(path)
        if real in seen:
            continue
        seen.add(real)
        if is_signed_with(path, identity):
            continue
        sign(path, identity)
        signed.append(path)
    return signed


def verify_directory(directory, identity=''):
    '''Raise if any code under directory is unsigned or has a broken signature.'''
    bad = []
    seen = set()
    for path, _ in _iter_code(directory):
        real = os.path.realpath(path)
        if real in seen:
            continue
        seen.add(real)
        if not is_signed_with(path, identity):
            bad.append(path)
    if bad:
        raise RuntimeError(
            'bundled code is not signed correctly:\n  ' + '\n  '.join(bad))


def main(argv):
    identity = ''
    paths = []
    sweep_dirs = []
    i = 0
    while i < len(argv):
        arg = argv[i]
        if arg == '--identity':
            i += 1
            identity = argv[i]
        elif arg == '--adhoc':
            identity = ''
        elif arg == '--frameworks':
            i += 1
            sweep_dirs.append(argv[i])
        elif arg in ('-h', '--help'):
            print(__doc__)
            return 0
        else:
            paths.append(arg)
        i += 1

    for directory in sweep_dirs:
        signed = sign_directory(directory, identity)
        print('signed {} bundled item(s) in {}'.format(len(signed), directory))
        verify_directory(directory, identity)

    for path in paths:
        if not os.path.exists(path):
            raise SystemExit('codesign_utils: no such file or directory: '
                             + path)
        sign(path, identity)

    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))

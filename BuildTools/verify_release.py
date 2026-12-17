"""Check the artifacts of one GeoDa build and optionally the GitHub draft."""
import argparse
import json
import re
from pathlib import Path


def installers(version):
    if not re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+', version):
        raise ValueError(f'Invalid version {version!r}')
    for arch in ('x86', 'x64', 'arm64'):
        yield f'GeoDa-Windows-{arch}-installer/GeoDa_{version}_{arch}_Setup.exe'
        if arch != 'arm64':
            yield f'GeoDa-Windows7+-{arch}-installer/GeoDa_{version}_win7+{arch}_Setup.exe'
    for arch in ('x86_64', 'arm64'):
        yield f'GeoDa-{version}-{arch}-MacOS/GeoDa{version}-{arch}-Installer.dmg'
    yield f'GeoDa-{version}-AppImage/GeoDa-{version}-x86_64.AppImage'


def verify(directory, version, draft=None):
    expected = set(installers(version))
    files = {p.relative_to(directory).as_posix(): p.stat().st_size
             for p in directory.rglob('*') if p.is_file()}
    if files.keys() != expected:
        raise ValueError(f'Missing {sorted(expected - files.keys())}, '
                         f'unexpected {sorted(files.keys() - expected)}')
    for path, size in sorted(files.items()):
        if not size:
            raise ValueError(f'Empty installer {path}')
        print(f'{path} ({size} bytes)')
    if draft is not None:
        local = {Path(path).name: size for path, size in files.items()}
        remote = {a['name']: a['size'] for a in draft['assets'] if a['state'] == 'uploaded'}
        if not draft['isDraft'] or len(draft['assets']) != len(files) or local != remote:
            raise ValueError(f'Draft uploads differ from build: {remote}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    parser.add_argument('version')
    parser.add_argument('draft', nargs='?', type=Path)
    args = parser.parse_args()
    verify(args.directory, args.version, json.loads(args.draft.read_text()) if args.draft else None)

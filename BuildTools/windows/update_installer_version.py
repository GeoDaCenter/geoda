"""Synchronize Inno Setup metadata and output names with the CMake version."""
import re
import subprocess
from pathlib import Path


def update_installer_file(path, version):
    # Preserve each file's encoding and line endings, including CRLF.
    content = path.read_bytes()
    for pattern in (rb'^(AppVersion=)[0-9.]+(?=\r?$)',
                    rb'^(OutputBaseFilename=GeoDa_)[0-9.]+(?=_)'):
        content, count = re.subn(pattern, lambda m: m[1] + version.encode('ascii'),
                                 content, flags=re.MULTILINE)
        if count != 1:
            raise ValueError(f'{path}: expected one match for {pattern}, got {count}')
    if content != path.read_bytes():
        path.write_bytes(content)


def main():
    here = Path(__file__).resolve().parent
    version = subprocess.check_output(
        ['cmake', '-P', str(here.parent / 'version.cmake')],
        text=True, stderr=subprocess.STDOUT).strip()
    if not re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+', version):
        raise ValueError(f'Unexpected CMake version output: {version}')
    for arch in ('32bit', '64bit', 'arm64'):
        directory = here / 'installer' / arch
        update_installer_file(directory / 'GeoDa.iss', version)
        if arch != 'arm64':
            update_installer_file(directory / 'GeoDa-win7+.iss', version)
    print(f'All five Windows installer definitions use GeoDa {version}')


if __name__ == '__main__':
    main()

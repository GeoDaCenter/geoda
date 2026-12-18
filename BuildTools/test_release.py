"""Offline release checks. Run with python3 BuildTools/test_release.py."""
import contextlib
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

from unittest.mock import patch

from macosx import bundle_dylibs
from verify_release import installers, verify
from verify_spatial import REFERENCE, check_fit, compare_packages


TOOLS = Path(__file__).resolve().parent


class ReleaseTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.tools = self.root / 'BuildTools'
        windows = self.tools / 'windows'
        windows.mkdir(parents=True)
        self.updater = windows / 'update_installer_version.py'
        shutil.copy(TOOLS / 'windows' / self.updater.name, self.updater)
        shutil.copy(TOOLS / 'version.cmake', self.tools)
        for path in (TOOLS / 'windows' / 'installer').glob('*/*.iss'):
            dest = windows / 'installer' / path.parent.name / path.name
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(path, dest)
        (self.root / 'version.h').write_text(
            'const int version_major = 2;\nconst int version_minor = 0;\n'
            'const int version_build = 0;\n')
        self.env_file = self.root / 'github_env'
        self.env = dict(os.environ, GITHUB_ENV=str(self.env_file),
                        GITHUB_REF_TYPE='tag', GITHUB_REF_NAME='v2.0.0')

    def test_new_version(self):
        for _ in range(2):  # rerunning the updater must also succeed
            subprocess.run([sys.executable, self.updater], check=True, env=self.env)
        self.assertIn('GEODA_VER=2.0.0', self.env_file.read_text().splitlines())
        names = []
        for path in self.tools.glob('windows/installer/*/*.iss'):
            lines = path.read_bytes().splitlines()
            self.assertIn(b'AppVersion=2.0.0', lines)
            names.extend(line.split(b'=')[1].decode() + '.exe' for line in lines
                         if line.startswith(b'OutputBaseFilename='))
        self.assertEqual(len(names), 5)
        self.assertCountEqual(names, [Path(f).name for f in installers('2.0.0')
                                      if f.endswith('.exe')])

    def test_gdal_staging(self):
        source = self.root / 'share/gdal'
        (source / 'proj').mkdir(parents=True)
        (source / 'proj/proj.db').write_text('old')
        (source / 'gdalvrt.xsd').write_text('current')
        (source / 'GDALConfig.cmake').touch()
        for path in ('GeoDa.app/Contents/Resources/gdaldata', 'Release/data', 'gdaldata'):
            dest = self.root / 'bin' / path
            (dest / 'proj').mkdir(parents=True)
            (dest / 'proj/proj.db').touch()
            subprocess.run(['cmake', f'-Dsource={source}', f'-Ddestination={dest}',
                            '-P', TOOLS / 'stage_gdal.cmake'], cwd=self.root, check=True)
            self.assertEqual(list(dest.iterdir()), [dest / 'gdalvrt.xsd'])
            self.assertEqual((dest / 'gdalvrt.xsd').read_text(), 'current')

    def test_macos_bundled_libraries(self):
        frameworks = self.root / 'Frameworks'
        frameworks.mkdir()
        library = frameworks / 'local.dylib'
        library.touch()
        refs = {'GeoDa': [bundle_dylibs.NEW_REF + library.name],
                str(library): ['/usr/lib/libSystem.B.dylib']}
        with patch.object(bundle_dylibs, 'otool_deps', side_effect=refs.__getitem__):
            bundle_dylibs.verify_bundle('GeoDa', frameworks)
            for missing in ['/opt/homebrew/lib/libgdal.dylib', bundle_dylibs.NEW_REF + 'absent.dylib']:
                refs[str(library)] = [missing]
                with self.assertRaisesRegex(RuntimeError, 'unbundled dependency'):
                    bundle_dylibs.verify_bundle('GeoDa', frameworks)

    def test_windows_installer_inputs(self):
        for path in self.tools.glob('windows/installer/*/*.iss'):
            arch = {'32bit': 'x86', '64bit': 'x64', 'arm64': 'arm64'}[path.parent.name]
            text = path.read_text()
            self.assertIn(f'#define RuntimeArch "{arch}"', text)
            self.assertIn(r'#include "..\vc_runtime.iss"', text)
            self.assertIn('Parameters: "{code:RuntimeParameters}"', text)
            sources = [line.split('"')[1] for line in text.splitlines()
                       if line.startswith('Source:')]
            self.assertIn(r'{#GeoDaBuild}\VC_redist.' + arch + '.exe', sources)
            for suffix in ['GeoDa.exe', '*.dll', '*.cl', 'proj\\*', 'data\\*']:
                self.assertIn('{#GeoDaBuild}\\bin\\Release\\' + suffix, sources)
            self.assertFalse(any(s.startswith('VC_redist.') or '\\temp\\' in s
                                 for s in sources))

    def test_first_sample(self):
        import re
        import sqlite3
        source = (TOOLS.parent / 'GdaConst.cpp').read_text(encoding='utf-8')
        layer = re.search(r'sample_layer_names\(\{\s*"([^"]+)"', source).group(1)
        self.assertEqual(layer, 'Chicago Community Areas')
        data = TOOLS / 'CommonDistFiles/web_plugins'
        self.assertTrue((data / 'ChicagoCommunityAreas.png').is_file())
        with sqlite3.connect((data / 'samples.sqlite').as_uri() + '?mode=ro', uri=True) as db:
            self.assertEqual(db.execute('SELECT count(tot_pop) FROM "Chicago Community Areas" '
                                        'WHERE geometry IS NOT NULL').fetchone(), (77,))

    def test_spatial_reference(self):
        result = dict(observations=77, links=394, **REFERENCE)
        check_fit(result)
        for change in [dict(links=392),
                       dict(lag=dict(REFERENCE['lag'], rho=float('nan'))),
                       dict(error=dict(REFERENCE['error'], se_lambda=0.0))]:
            with self.assertRaises(ValueError):
                check_fit(dict(result, **change))

    def test_spatial_package_comparison(self):
        result = dict(observations=77, links=394, **REFERENCE)
        for package in ('Windows-x86-installer', 'Windows-x64-installer',
                        'Windows7+-x86-installer', 'Windows7+-x64-installer',
                        'Windows-arm64-installer', 'x86_64-MacOS', 'arm64-MacOS', 'AppImage'):
            report = self.root / ('Map-' + package) / 'spatial.json'
            report.parent.mkdir()
            report.write_text(json.dumps(result))
        with contextlib.redirect_stdout(io.StringIO()):
            compare_packages(self.root, '2.0.0')
            # A small deviation from the independent solver is allowed,
            # but the same GeoDa code must agree more closely across builds.
            lag = dict(result['lag'])
            lag['rho'] += 1e-7
            result['lag'] = lag
            check_fit(result)
            report.write_text(json.dumps(result))
            with self.assertRaisesRegex(ValueError, 'Platform disagreement for lag.rho'):
                compare_packages(self.root, '2.0.0')
            report.unlink()
            with self.assertRaisesRegex(ValueError, 'Missing.*AppImage'):
                compare_packages(self.root, '2.0.0')

    def test_mismatched_tag(self):
        self.env['GITHUB_REF_NAME'] = 'v2.0.1'
        result = subprocess.run(['cmake', '-P', self.tools / 'version.cmake'],
                                env=self.env, capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('does not match', result.stderr)
        self.assertFalse(self.env_file.exists())

    def test_missing_output_name(self):
        path = self.tools / 'windows/installer/arm64/GeoDa.iss'
        path.write_bytes(b'AppVersion=1.22.2\n')
        result = subprocess.run([sys.executable, self.updater], env=self.env,
                                capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('OutputBaseFilename', result.stderr)

    def test_artifacts_and_draft(self):
        directory = self.root / 'artifacts'
        assets = []
        for relative in installers('2.0.0'):
            path = directory / relative
            path.parent.mkdir(parents=True)
            path.write_bytes(b'abc')
            assets.append(dict(name=path.name, state='uploaded', size=3))
        self.assertEqual(len(assets), 8)
        self.assertIn('GeoDa2.0.0-arm64-Installer.dmg', [a['name'] for a in assets])
        self.assertIn('GeoDa2.0.0-x86_64-Installer.dmg', [a['name'] for a in assets])
        with contextlib.redirect_stdout(io.StringIO()):
            verify(directory, '2.0.0', dict(isDraft=True, assets=assets))
            for incomplete in (assets[:-1], assets[:-1] + [dict(assets[-1], size=1)],
                               assets[:-1] + [dict(assets[-1], state='starter')]):
                with self.assertRaises(ValueError):
                    verify(directory, '2.0.0', dict(isDraft=True, assets=incomplete))
            with self.assertRaises(ValueError):
                verify(directory, '2.0.1')
            path.write_bytes(b'')
            with self.assertRaisesRegex(ValueError, 'Empty'):
                verify(directory, '2.0.0')
            path.unlink()
            with self.assertRaisesRegex(ValueError, 'Missing'):
                verify(directory, '2.0.0')


if __name__ == '__main__':
    unittest.main()

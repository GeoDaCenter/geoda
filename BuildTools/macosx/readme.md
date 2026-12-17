# macOS builds

Install Xcode Command Line Tools, Homebrew and CMake. From the repository
root, run the same command as the [macOS workflow](../../.github/workflows/osx_build.yml).

```sh
cmake -P BuildTools/build.cmake
```

[build.sh](../build.sh) installs missing Homebrew packages and runs CMake
with Ninja. On Intel Macs, it downloads a checksum-verified micromamba and
installs GDAL and PROJ together from conda-forge in `build/auto/gdal`.
On Apple Silicon both come from Homebrew. To reuse installed dependencies
without package installation, use `cmake -DGEODA_SKIP_INSTALL=ON -P BuildTools/build.cmake`.

CMake uses `share/gdal` under the selected GDAL library prefix. An explicit
`GEODA_GDAL_DATA_DIR` can supply a nonstandard location. The app contains a
single PROJ database. The bundling step verifies all non-system references
recursively and fails if any still rely on the build machine.

`GEODA_PROJ_DATA_DIR` must point at the `share/proj` directory of the PROJ
version GeoDa links (PROJ 9 rejects the old pre-6.2 `proj.db`). The build
stages the database, `proj.ini`, the dictionary and the small datum-shift
files from it, but not Homebrew's full optional PROJ-data grid set (several
hundred MB). It lands in `build/auto/bin/GeoDa.app/Contents/Resources/proj`, the
non-system dylibs are copied into `Contents/Frameworks`, and the bundle is
ad-hoc signed so it runs locally. `BuildTools/verify_proj_db.py` checks the
staged database.

Packaging and signing, as the workflow does it:

- `bundle_dylibs.py` runs as a POST_BUILD step: it copies every non-system
  dylib into `Contents/Frameworks` and rewrites the load commands.
- `codesign_utils.py` signs each bundled dylib (retrying transient Apple
  timestamp-server failures), then the app, then the DMG; notarization uses
  `xcrun notarytool` and `xcrun stapler`.
- `create-dmg/geoda.sh` assembles the installer DMG.

`GeoDa.m1.xcodeproj` is legacy and not a supported packaging entry point: its
Run Script contains hard-coded `/Users/...` paths and old dylib versions and
is not kept in sync with the CMake build.

Files:

- `codesign_utils.py` — retrying codesign helper (dylibs, app, DMG).
- `bundle_dylibs.py` — copies and rewrites the bundled dylibs.
- `create-dmg/` — DMG assembly.
- `GeoDa-GDAL-Info.plist`, `GeoDa-Xcode-Info.plist` — bundle metadata.
- `dep/` — vendored dependency sources kept for reference.

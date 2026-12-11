**Build instructions**

GeoDa builds with the root `CMakeLists.txt`; the CI build is
[`.github/workflows/osx_build.yml`](../../.github/workflows/osx_build.yml).

Dependencies come from Homebrew: `brew install wxwidgets boost eigen gdal`.
Homebrew no longer supports Intel macOS, so on x86_64 the CI installs GDAL
from conda-forge and passes `-DGDAL_INCLUDE_DIR`/`-DGDAL_LIBRARY`.

Configure and build:

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
  -DGEODA_USE_CLAPACK_EXTERNAL=ON \
  -DGEODA_PROJ_DATA_DIR="$(brew --prefix proj)/share/proj"
cmake --build build -j"$(sysctl -n hw.ncpu)"
```

`GEODA_PROJ_DATA_DIR` must point at the `share/proj` directory of the PROJ
version GeoDa links (PROJ 9 rejects the old pre-6.2 `proj.db`). The build
stages the database, `proj.ini`, the dictionary and the small datum-shift
files from it, but not Homebrew's full optional PROJ-data grid set (several
hundred MB). It lands in `build/bin/GeoDa.app/Contents/Resources/proj`, the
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

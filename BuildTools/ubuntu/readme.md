**Build instructions**

GeoDa builds with the root `CMakeLists.txt`. The Linux CI build is
[`.github/workflows/appimage-build.yml`](../../.github/workflows/appimage-build.yml),
which produces the portable AppImage:

1. Install the system development packages (GDAL, Boost, Eigen, curl,
   WebKitGTK) and build wxWidgets 3.2 from source, because the distro wx is
   too old. The recipe is in `create_deps.sh` and is reproduced inline in the
   workflow.
2. Configure and build GeoDa:

   ```bash
   cmake -S . -B build -G Ninja \
     -DCMAKE_BUILD_TYPE=Release \
     -DGEODA_USE_CLAPACK_EXTERNAL=ON \
     -DGEODA_PROJ_DATA_DIR=/usr/share/proj \
     -DwxWidgets_ROOT_DIR="$PWD/BuildTools/ubuntu/libraries"
   cmake --build build
   ```

   `GEODA_PROJ_DATA_DIR` must be the `share/proj` directory of the PROJ
   version that is linked; `BuildTools/verify_proj_db.py` checks the bundled
   database.
3. The AppImage script assembles `GeoDa.AppDir` from `build/bin` and
   `/usr/share/{gdal,proj}`, then runs `linuxdeploy`/`appimagetool`.

The AppImage is the Linux release artifact. The per-distro `.deb` packages
and `ubuntu_build.yml` were removed with the legacy build.

Files:

- `create_deps.sh` — builds wxWidgets 3.2 from source (used by the AppImage
  workflow).
- `package/` — desktop file and icon used to assemble the AppImage.
- `dep/` — vendored dependency sources kept for reference.

(NOTE: other old build scripts were removed with the GNUmake toolchain.)

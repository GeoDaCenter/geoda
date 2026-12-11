**Build instructions**

GeoDa builds with the root `CMakeLists.txt`; the CI build is
[`.github/workflows/windows_build.yml`](../../.github/workflows/windows_build.yml).

Dependencies (see `deps.md`):

- GDAL, curl and zlib from vcpkg, pinned to `VCPKG_COMMIT` in the workflow.
- Boost 1.75 (x86/x64) and Boost 1.88 built from source (ARM64).
- wxWidgets 3.1.4 built with `nmake` (non-monolithic), CLAPACK 3.1.1,
  Eigen3, OpenCL.
- Inno Setup 6.7.1 for the installers.

Configure and build from a Developer Command Prompt, with vcpkg already
installed:

```bat
cmake -S . -B build -A x64 ^
  -DCMAKE_BUILD_TYPE=Release ^
  -DCMAKE_TOOLCHAIN_FILE=BuildTools\windows\vcpkg\scripts\buildsystems\vcpkg.cmake ^
  -DVCPKG_TARGET_TRIPLET=x64-windows ^
  -DGEODA_PROJ_DATA_DIR=BuildTools\windows\vcpkg\installed\x64-windows\share\proj ^
  -DwxWidgets_ROOT_DIR=BuildTools\windows\temp\wxWidgets ^
  -DwxWidgets_LIB_DIR=BuildTools\windows\temp\wxWidgets\lib\vc_x64_dll ^
  -DGEODA_CLAPACK_PATH=BuildTools\windows\temp\CLAPACK-3.1.1-VisualStudio\LIB\x64 ^
  -DBoost_ROOT=BuildTools\windows\temp\boost ^
  -DBoost_LIBRARY_DIR=BuildTools\windows\temp\boost\lib\win64 ^
  -DBoost_COMPILER=-vc142 ^
  -DBoost_NO_BOOST_CMAKE=ON ^
  -DEIGEN3_INCLUDE_DIR=BuildTools\windows\temp\eigen3 ^
  -DOpenCL_INCLUDE_DIR=BuildTools\windows\temp\OpenCL\sdk\include ^
  -DOpenCL_LIBRARY=BuildTools\windows\temp\OpenCL\sdk\lib\x64\OpenCL.lib
cmake --build build --config Release
```

The exe lands in `build\bin\Release\GeoDa.exe` with its runtime data staged
beside it. `GEODA_PROJ_DATA_DIR` must point at the `share/proj` directory of
the PROJ version GeoDa links (PROJ 9 rejects the old pre-6.2 `proj.db`);
`BuildTools/verify_proj_db.py` checks the staged database.

Installers are compiled by `ISCC.exe` from
`BuildTools\windows\installer\{32bit,64bit,arm64}\*.iss` after copying the
exe to `BuildTools\windows\Release\GeoDa.exe`:
`GeoDa-<arch>` and `GeoDa-win7+<arch>` variants. Their `[Files]` sections take
the runtime DLLs from `vcpkg\installed\<triplet>\bin`, wxWidgets from
`temp\wxWidgets\lib\vc*_dll`, and the PROJ database from
`vcpkg\installed\<triplet>\share\proj`.

`update_installer_version.py` keeps `AppVersion` in the `.iss` files in sync
with `version.h`.

Files:

- `deps.md` — dependency versions and the vcpkg/Build notes.
- `update_installer_version.py` — updates the installer version from `version.h`.
- `installer/` — Inno Setup scripts and the VC redistributables.
- `dep/` — vendored dependency sources (CLAPACK, wxWidgets setup) kept for
  reference.

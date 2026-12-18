# Windows dependencies

[build.ps1](build.ps1) pins the vcpkg checkout for GDAL, curl, zlib, Eigen
and OpenCL. All targets compile upstream Boost 1.88 and wxWidgets 3.1.4.
The build verifies SHA-256 before extracting the archives and applies
the wxWidgets setup headers from `dep/`. CMake fetches json_spirit 4.08,
Spectra 0.8.0 and [Netlib CLAPACK 3.2.1](../clapack/CMakeLists.txt).
The three Windows architectures use the same f2c, BLAS and LAPACK sources
as macOS and Linux. The old CLAPACK 3.1.1 VS projects are unused.

The GDAL libkml dependency installs a partial Boost. The script removes
its CMake wrapper and headers within the private vcpkg tree so FindBoost
uses the complete static build. The ARM64 cross build bootstraps b2 with
the host x64 compiler. Only the resulting libraries target ARM64.

[package.ps1](package.ps1) obtains the target's VC redistributable from
Visual Studio 2022 or Microsoft's VS 17 download channel. It verifies the
Microsoft signature and passes the runtime version to Inno Setup. The old
executables beside the installer definitions are unused.

Driver coverage vs the old SDK:
- New: Parquet, Arrow (x64 only; Apache Arrow C++ does not build for 32-bit
  MSVC, so x86 is built without those two features).
- Dropped: the old SDK's FileGDB (Esri), MSSQLSpatial and OCI plugin DLLs are
  not produced by vcpkg. The PostgreSQL driver is compiled into gdal.dll via
  the `postgresql` feature.

Minimum OS: vcpkg builds with the VS2022 (v143) toolset targeting the current
Windows SDK, so the bundled GDAL/Arrow/curl DLLs and GeoDa.exe require
Windows 8.1 or newer. The installers keep the "win7+" name for release
continuity (`installer/*bit/GeoDa-win7+.iss`), but they do NOT run on
Windows 7.

First cold build compiles the full GDAL dependency tree (geos, hdf5, netcdf,
Arrow, ...) from source and can take 2-4h on a 2-core GitHub runner; warm runs
restore the completed dependency tree from actions/cache. The PROJ database
is bundled from the vcpkg PROJ that GDAL links
(`installed/<triplet>/share/proj`): PROJ 9 refuses the old PROJ <= 6.1
`proj.db` that used to live in `CommonDistFiles/proj` (removed). The Build
GeoDa step passes `-DGEODA_PROJ_DATA_DIR` at that directory and
`BuildTools/verify_proj_db.py` checks the staged database in CI.

# Ubuntu builds

Run this command at the repository root with CMake installed.

```sh
cmake -P BuildTools/build.cmake
```

If CMake is missing, `bash BuildTools/build.sh` also installs CMake.
The script uses apt with sudo when needed. Ubuntu 24.04 uses distribution
wxWidgets. Ubuntu 22.04 ships an older wxWidgets, so [create_deps.sh](create_deps.sh)
builds and caches wxWidgets 3.2.4 in `build/auto/wx`. The main CMake project
fetches json_spirit, Spectra and CLAPACK and stages the runtime data.

The executable is `build/auto/bin/GeoDa`. To reuse installed dependencies
without running apt, use `cmake -DGEODA_SKIP_INSTALL=ON -P BuildTools/build.cmake`.
For other distributions, supply the development packages listed in
[build.sh](../build.sh) and configure the root CMake project directly.

See [AppImage packaging](../../APPIMAGE_BUILD.md) for the Linux release.

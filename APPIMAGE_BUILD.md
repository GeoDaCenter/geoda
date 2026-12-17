# Linux AppImage

The [AppImage workflow](.github/workflows/appimage-build.yml) builds x86_64
on Ubuntu 22.04. It runs on master pushes, pull requests to master and
manual dispatch. [Create Release](RELEASE_WORKFLOW.md) also calls it for
rehearsals and version tags.

Follow the [Ubuntu build instructions](BuildTools/ubuntu/readme.md) to build
the application locally. CI caches the static wxWidgets installation using
the hash of its build script. It stages the CMake output from `build/auto/bin`
in `GeoDa.AppDir/usr/bin`, adds the distribution GDAL and PROJ data, desktop
file and icon, then runs linuxdeploy with appimagetool as a fallback.

The workflow checks the PROJ database, extracts the AppImage, and checks the
required glibc symbols against the 2.35 baseline and the GLIBCXX requirements
against the bundled libstdc++. It does not test every Linux distribution.

Download `GeoDa-<version>-x86_64.AppImage` and mark it executable before
launching it. If FUSE is unavailable, use `--appimage-extract-and-run`.

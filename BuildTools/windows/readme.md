# Windows builds

Use a short checkout path on an x64 host with CMake, Git, PowerShell 7.4+
and Visual Studio 2022 Desktop development with C++ and the Windows SDK.
Include ARM64 build tools for that target. Run from the repository root.

```powershell
cmake -P BuildTools/build.cmake
cmake -DGEODA_ARCH=x86 -P BuildTools/build.cmake
cmake -DGEODA_ARCH=arm64 -P BuildTools/build.cmake
```

Choose one command. The default is x64. [build.ps1](build.ps1) loads the
compiler environment, prepares [the dependencies](deps.md) and invokes
the root CMake project. It checks downloaded archives before extraction.
A cold GDAL build can take hours. Each architecture reuses its completed
`build/<arch>/deps` tree until the script or its source overlays change.
Partial and obsolete trees are preserved as `deps-old-*`.

The executable and runtime files land in
`build/<arch>/bin/Release`. The [Windows workflow](../../.github/workflows/windows_build.yml)
also installs Inno Setup 6.7.1, tests startup for x86 and x64, verifies PROJ
and packages the installers.

To package an existing build with Python 3 and Inno Setup 6.7.1 installed,
run `pwsh -File BuildTools/windows/package.ps1 -Target x64` (or x86 or arm64).
The installer uses the staged DLLs, kernels and PROJ data and a signed VC
runtime. See [installer versioning](INSTALLER_VERSION_UPDATE.md).

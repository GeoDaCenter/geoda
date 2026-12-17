#requires -Version 7.4
# Run with pwsh -File so the compiler environment stays in the child process.
param([ValidateSet('x64','x86','arm64')] [string] $Target = 'x64')

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$ProgressPreference = 'SilentlyContinue'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$build = "$root\build\$Target"
$triplet = "$Target-windows"
$arch = if ($Target -eq 'x86') { 'Win32' } else { $Target }
$pin = '127402f1c75bb3d5ff6bce04b285faa4930a5aca'

# Use the x64 SDK tools even for arm64. An arm64 rc.exe or mt.exe cannot
# run on the host. Import the environment in process to preserve PATH entries
# containing parentheses and avoid trailing spaces from cmd redirection.
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products '*' -version '[17.0,18.0)' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'Install VS 2022 with Desktop development with C++.' }
$vsDevCmd = "$vs\Common7\Tools\VsDevCmd.bat"
cmd.exe /d /c "call `"$vsDevCmd`" -no_logo -arch=$Target -host_arch=x64 >nul && set" | ForEach-Object {
    if ($_ -match '^([^=]+)=(.*)$') {
        [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process')
    }
}
$hostTools = "$env:VCToolsInstallDir\bin\Hostx64"
$sdk = "$env:WindowsSdkDir\bin\$env:WindowsSDKVersion\x64"
$env:PATH = "$sdk;$hostTools\$Target;$hostTools\x64;$env:PATH"
foreach ($key in 'LIB','INCLUDE','LIBPATH','PATH') {
    $entries = [Environment]::GetEnvironmentVariable($key) -split ';' | ForEach-Object {
        $entry = $_.Trim()
        if ($entry.StartsWith('\\')) { $entry } elseif ($entry) { $entry -replace '\\+', '\' }
    }
    [Environment]::SetEnvironmentVariable($key, ($entries -join ';'), 'Process')
}
if (!(Test-Path "$hostTools\$Target\cl.exe") -or !(Test-Path "$sdk\rc.exe") -or
    !($env:LIB -split ';' | Where-Object { Test-Path "$_\kernel32.lib" })) {
    throw "Missing VS 2022 $Target toolchain or Windows SDK"
}

function Expand-Dependency($url, $hash, $destination = '.') {
    $zip = Split-Path $url -Leaf
    if (!(Test-Path $zip) -or (Get-FileHash $zip).Hash -ne $hash) {
        Invoke-WebRequest $url -OutFile $zip -MaximumRetryCount 3
    }
    if ((Get-FileHash $zip).Hash -ne $hash) { throw "SHA256 mismatch for $zip" }
    if (Get-Command 7z.exe -ErrorAction SilentlyContinue) {
        7z.exe x -y $zip "-o$destination" | Out-Null
    } else {
        $archive = (Resolve-Path $zip).Path
        New-Item -ItemType Directory -Force $destination | Out-Null
        Push-Location $destination
        try { cmake -E tar xf $archive } finally { Pop-Location }
    }
}

# Keep the build and its dependency tree isolated per target.
$deps = "$build\deps"
$temp = "$deps\temp"
$vcpkg = "$deps\vcpkg"
$installed = "$vcpkg\installed\$triplet"
$wx = "$temp\wxWidgets"
$clapack = "$temp\CLAPACK-3.1.1-VisualStudio"
$boost = "$temp\boost"
$software = 'https://github.com/GeoDaCenter/software/releases/download/v2000'

$clapackLib = @{ x86='Win32'; x64='x64'; arm64='a64' }[$Target]

function Install-Dependencies {
    New-Item -ItemType Directory -Force $temp | Out-Null
    Set-Location $deps
    git clone --depth 1 https://github.com/microsoft/vcpkg.git
    Set-Location $vcpkg
    git fetch --depth 1 origin $pin
    git checkout --detach $pin
    .\bootstrap-vcpkg.bat -disableMetrics
    $env:VCPKG_MAX_CONCURRENCY = $env:NUMBER_OF_PROCESSORS
    $ports = @("curl:$triplet", "zlib:$triplet", "eigen3:$triplet", "opencl:$triplet")
    if ($Target -eq 'arm64') {
        $ports += "gdal:$triplet"
    } else {
        $features = 'recommended-features,mysql-libmariadb,postgresql,libkml,libxml2,netcdf,libspatialite,openjpeg,webp,zstd,lzma,gif'
        if ($Target -eq 'x64') { $features += ',parquet,arrow' }
        $ports += "gdal[$features]:$triplet"
    }
    .\vcpkg.exe install --clean-after-build @ports
    # libkml pulls in a partial Boost. Keep it out of FindBoost (see deps.md).
    foreach ($dir in 'share\boost','include\boost') {
        if (Test-Path "$installed\$dir") { Remove-Item "$installed\$dir" -Recurse -Force }
    }

    Set-Location $temp
    Expand-Dependency 'https://github.com/wxWidgets/wxWidgets/releases/download/v3.1.4/wxWidgets-3.1.4.zip' `
        '85b19dd109eb24ff491f8b0c1cdc31a1526523965c0a2bdee55629a42a5ca95e' $wx
    Copy-Item "$PSScriptRoot\dep\wxWidgets\*" $wx -Recurse -Force
    Set-Location "$wx\build\msw"
    $cpu = switch ($Target) { 'arm64' { 'TARGET_CPU=ARM64' } 'x64' { 'TARGET_CPU=AMD64' } }
    nmake -f makefile.vc UNICODE=1 SHARED=1 RUNTIME_LIBS=dynamic BUILD=release MONOLITHIC=0 USE_OPENGL=1 USE_POSTSCRIPT=1 $cpu

    Set-Location $temp
    # Build the same upstream Boost sources for all three targets. b2 itself
    # must run on the host even when the libraries are built for ARM64.
    Expand-Dependency 'https://archives.boost.io/release/1.88.0/source/boost_1_88_0.zip' `
        '8ee21476f1aca1978339f0f4a218b9b8a6746eec83070f32630f97b09c7e91b7'
    Set-Location boost_1_88_0
    cmd.exe /d /c "call `"$vsDevCmd`" -arch=x64 >nul && bootstrap.bat"
    $family = if ($Target -eq 'arm64') { 'arm' } else { 'x86' }
    $bits = if ($Target -eq 'x86') { 32 } else { 64 }
    .\b2.exe "-j$env:NUMBER_OF_PROCESSORS" toolset=msvc "architecture=$family" "address-model=$bits" `
        abi=ms pch=off variant=release link=static runtime-link=shared threading=multi --layout=versioned `
        --with-atomic --with-chrono --with-date_time --with-regex --with-system --with-thread install --prefix=..\boost
    Move-Item "$boost\include\boost-1_88\boost" "$boost\include\boost"
    Set-Location $temp

    Expand-Dependency "$software/CLAPACK-3.1.1-VisualStudio.zip" `
        'a8d6acbbc1e987fc3718a67a67593b3f6c829694d2d105b46098d6273476b596'
    Copy-Item "$PSScriptRoot\dep\CLAPACK-3.1.1-VisualStudio\*" $clapack -Recurse -Force
    Set-Location $clapack
    $msbuildArch = if ($Target -eq 'arm64') { 'ARM64' } else { $arch }
    $toolset = 'vs2022'
    foreach ($project in 'libf2c','BLAS\blas','clapack') {
        msbuild.exe "clapack_$toolset.sln" "/t:${project}_$toolset" /p:Configuration=ReleaseDLL "/p:Platform=$msbuildArch"
    }

    foreach ($lib in 'libf2c.lib','BLAS.lib','clapack.lib') {
        if (!(Test-Path "$clapack\LIB\$clapackLib\$lib")) { throw "CLAPACK did not produce $lib" }
    }
}

# Refuse to reuse a partial build or a different recipe. Preserve the old
# files for inspection, including on retry after a failed download.
$overlays = Get-ChildItem "$PSScriptRoot\dep\wxWidgets", "$PSScriptRoot\dep\CLAPACK-3.1.1-VisualStudio" -Recurse -File | Sort-Object FullName
$recipe = (Get-FileHash $PSCommandPath).Hash + (($overlays | Get-FileHash).Hash -join '')
if (!(Test-Path "$deps\.complete") -or (Get-Content "$deps\.complete" -Raw) -ne $recipe) {
    if (Test-Path $deps) { Rename-Item $deps "deps-old-$([guid]::NewGuid())" }
    Install-Dependencies
    Set-Content "$deps\.complete" $recipe -NoNewline
}

Set-Location $root
$wxLib = @{ x86='vc_dll'; x64='vc_x64_dll'; arm64='vc_arm64_dll' }[$Target]
cmake -S $root -B $build -G 'Visual Studio 17 2022' -A $arch `
    "-DCMAKE_TOOLCHAIN_FILE=$vcpkg\scripts\buildsystems\vcpkg.cmake" "-DVCPKG_TARGET_TRIPLET=$triplet" `
    "-DwxWidgets_ROOT_DIR=$wx" "-DwxWidgets_LIB_DIR=$wx\lib\$wxLib" `
    "-DGEODA_CLAPACK_PATH=$clapack\LIB\$clapackLib" `
    "-DBoost_ROOT=$boost" "-DBoost_LIBRARY_DIR=$boost\lib" -DBoost_COMPILER=-vc143 -DBoost_USE_STATIC_LIBS=ON -DBoost_NO_BOOST_CMAKE=ON `
    "-DOpenCL_INCLUDE_DIR=$installed\include" "-DOpenCL_LIBRARY=$installed\lib\OpenCL.lib" `
    "-DGDAL_INCLUDE_DIR=$installed\include" "-DGDAL_LIBRARY=$installed\lib\gdal.lib" `
    "-DCURL_INCLUDE_DIR=$installed\include" "-DCURL_LIBRARY=$installed\lib\libcurl.lib" `
    "-DZLIB_INCLUDE_DIR=$installed\include" "-DZLIB_LIBRARY=$installed\lib\zlib.lib" `
    "-DGEODA_PROJ_DATA_DIR=$installed\share\proj"
cmake --build $build --config Release

# Make the local executable runnable without a developer PATH. CI smoke-tests
# this directory and Inno Setup packages these exact files.
$output = "$build\bin\Release"
Copy-Item "$wx\lib\$wxLib\*.dll" $output -Force
Copy-Item "$installed\bin\*.dll" $output -Force
# Windows installers have always shipped the full vcpkg PROJ data set.
Copy-Item "$installed\share\proj\*" "$output\proj" -Recurse -Force

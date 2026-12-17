#requires -Version 7.4
param([ValidateSet('x64','x86','arm64')] [string] $Target = 'x64')

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$ProgressPreference = 'SilentlyContinue'
Set-Location $PSScriptRoot
$build = (Resolve-Path "..\..\build\$Target").Path
$output = "$build\bin\Release"
$iscc = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
if (!(Test-Path $iscc)) { throw "Install Inno Setup 6.7.1 before packaging." }
foreach ($name in 'GeoDa.exe','OpenCL.dll','wxmsw*.dll','gdal*.dll','proj*.dll',
                  'proj\proj.db','lisa_kernel.cl','distmat_kernel.cl','localjc_kernel.cl') {
    if (!(Test-Path "$output\$name")) { throw "Missing $name in $output" }
}

# Use the signed redistributable from VS 2022 or Microsoft's VS 17 channel.
# Do not use the old copies committed beside the Inno Setup scripts.
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products '*' -version '[17.0,18.0)' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$redist = "VC_redist.$Target.exe"
$local = "$vs\VC\Redist\MSVC\v143\$redist"
$package = "$build\$redist"
if (Test-Path $local) {
    Copy-Item $local $package -Force
} else {
    Invoke-WebRequest "https://aka.ms/vs/17/release/$redist" -OutFile $package -MaximumRetryCount 3
}
$signature = Get-AuthenticodeSignature -LiteralPath $package
if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch '(^|, )CN=Microsoft Corporation(,|$)') {
    throw "Invalid Microsoft signature on $package"
}
$version = (Get-Item $package).VersionInfo.FileVersionRaw
if ($version.Major -ne 14) { throw "Unexpected VC runtime version: $version" }
Write-Host "Packaging $redist $version, SHA256 $((Get-FileHash $package).Hash)"

python update_installer_version.py
$folder = @{x86='32bit'; x64='64bit'; arm64='arm64'}[$Target]
$scripts = @('GeoDa.iss')
if ($Target -ne 'arm64') { $scripts += 'GeoDa-win7+.iss' }
foreach ($script in $scripts) {
    & $iscc /q "/DGeoDaBuild=$build" "/DRedistVersion=$version" "installer\$folder\$script"
}

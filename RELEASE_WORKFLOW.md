# GeoDa releases

The [Create Release workflow](.github/workflows/create_release.yml) calls the
same Windows, macOS and Linux workflows that check pull requests. Each runs
[the CMake build](BuildTools/build.cmake) from the checked-out commit.
The spreg engine has a separate release process.

## Rehearse before tagging

1. Set `version_major`, `version_minor` and `version_build` in
   [version.h](version.h). Check the result with `cmake -P BuildTools/version.cmake`.
   The same parser supplies CMake, the macOS bundle, the Windows installer
   definitions and all artifact names.
2. Run `python3 BuildTools/test_release.py` for offline checks of a version
   bump, tag matching, the installer list and draft uploads.
3. In Actions, run **Create Release** manually on the candidate branch.
   This builds all six targets and tests the eight packages without creating
   a GitHub release. Inspect the signing logs and the `Map-*` artifacts.
   Branch builds can use ad-hoc Mac signatures when secrets are unavailable.

## Linear algebra checks

All six targets build [Netlib CLAPACK 3.2.1](BuildTools/clapack/CMakeLists.txt)
from the same SHA-256 checked archive. GeoDa uses f2c's `long` integer
interface and wrapped BLAS symbols. A system LAPACK with different integer
widths or symbol names would require an adapter. The
[geoda_linalg test](tests/clapack_numeric.c) checks pivots, solutions, dot
products, singular values, eigenvalues and QR using GeoDa's headers.
Native builds run it through CTest. Windows ARM64 runs the cross-compiled
test on the native installer runner. The test executable stays outside
the packages.

## Installed application tests

Each package runs on a fresh runner without the build tree. Windows runs
Inno Setup silently in Program Files, verifies the installed PE architecture
and clicks the first Sample Data button. The ARM64 build runs on Windows 11
ARM. Both x86 and x64 variants run on Windows Server 2022. The legacy
`win7+` filename does not certify Windows 7 compatibility.

Linux needs a desktop graphics stack (X11, EGL and OpenGL) and FUSE 2.
The headless Ubuntu runner installs those host libraries and runs the
AppImage under Xvfb to click the first thumbnail.

On macOS the job copies GeoDa from the DMG to Applications, detaches the
disk and checks the signature before and after use. The macOS launch option
`--click-first-sample` opens the data source dialog and triggers the native
click on its first visible Sample Data button. The test checks that the
button fired `OnSample`, that no project file was opened and that the latest
recent data source points to the installed app's `samples.sqlite` database.

[The GUI test](BuildTools/test_installed_map.py) uses GeoDa's local MCP
endpoint to check for 77 Chicago Community Areas, open a five-class
population map and verify that every class appears on the rendered canvas.
It then runs `regress/classic` on `medinc` using `unemprt` and `lt_high`.
Both the intercept and no-intercept models must match independent reference
coefficients and standard errors. The intercept model also checks R²,
adjusted R² and the F statistic. A failed install, launch, map or regression
check blocks assembly and publication.

The same installed process then fits spatial lag and spatial error by
maximum likelihood with a constant and the same variables. The
[test command](tests/chicago_spatial.cpp) calls the native regression dialog
estimators. It is available only in test builds launched with
`GEODA_TEST_SPATIAL_ML=1`. It builds first-order Queen weights from the
77 polygons (394 directed links), which GeoDa row-standardizes.

Each `Map-*` artifact contains a `spatial.json` report with the coefficients,
standard errors, log likelihood, innovation variance and GeoDa's R².
[The verifier](BuildTools/verify_spatial.py) checks the fits against
independent estimates (relative tolerance 1e-6, absolute 1e-8). Before
publishing, it requires all eight reports and compares the minimum and
maximum for each field (relative tolerance 1e-8, absolute 1e-10). To
recompute the independent reference, run `python3 tests/chicago_reference.py`
with NumPy, SciPy and Shapely 2 installed. These packages are only needed
to regenerate the reference.

## Publish

Push a new tag of the form `vX.Y.Z` at the verified commit. The number must
match `version.h`. The workflow needs permission to write release contents
and the [macOS signing and notarization secrets](.github/workflows/README_NOTARIZATION.md).
Tag builds fail if either Mac installer cannot be signed and notarized.

GitHub Actions waits for every matrix job through `needs`. There is no polling
or download from a different run. The assembly job downloads the following
files from this run and checks the names, versions and nonzero sizes.

| Platform | Targets | Files |
| --- | --- | --- |
| Windows | x86, x64, arm64 | `GeoDa_<version>_<arch>_Setup.exe` |
| Windows compatibility builds | x86, x64 | `GeoDa_<version>_win7+<arch>_Setup.exe` |
| macOS | x86_64, arm64 | `GeoDa<version>-<arch>-Installer.dmg` |
| Linux | x86_64 | `GeoDa-<version>-x86_64.AppImage` |

Only a tag push can publish. The job creates a draft with generated notes,
uploads the files, then compares the draft's uploaded names and byte counts
against the local set before publishing. See [verify_release.py](BuildTools/verify_release.py).

## Recovery

A missing installer or failed build blocks publication. Inspect the failed
job and rerun failed jobs if the cause was transient. A failed upload may
leave an unpublished draft. Inspect it before retrying, since the workflow
does not overwrite existing releases. For source changes, rehearse the
corrected commit and use a new version and tag.

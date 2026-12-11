# GeoDa Release Workflow

This document explains the automated release workflow for GeoDa.

## Overview

Pushing a version tag (e.g. `v1.22.2`) starts the build workflows and the
release workflow, which publishes a GitHub release with the installer
artifacts.

## How it works

1. **Tag creation**: `git push origin v1.22.2` triggers
   `.github/workflows/{windows_build,osx_build,appimage-build}.yml` for that
   tag and `.github/workflows/create_release.yml`.
2. **Builds**:
   - **Windows**: 32-bit, 64-bit and ARM64 installers, plus the win7+
     variants (`.github/workflows/windows_build.yml`).
   - **macOS**: Intel (x86_64) and Apple Silicon (ARM64) DMG installers,
     signed with `codesign_utils.py` and notarized
     (`.github/workflows/osx_build.yml`).
   - **Linux**: the portable AppImage
     (`.github/workflows/appimage-build.yml`).
3. **Release creation**: the release workflow waits for the newest run of
   each build workflow started by the tag (up to 90 minutes), downloads their
   artifacts, creates the release, and uploads the installers as assets. Each
   upload uses `continue-on-error: true`, so a missing artifact does not stop
   the release; check the workflow log for warnings.

## Creating a release

### Prerequisites

- The build workflows must be working.
- Push access to the repository.
- `version.h` must contain the new version.

### Steps

1. Update `version.h` (and the changelog) and commit.
2. Create and push the tag:

   ```bash
   git tag v1.22.2
   git push origin v1.22.2
   ```

   The Windows build runs `update_installer_version.py`, which writes the
   version from `version.h` into `AppVersion` of every installer `.iss`.

3. Monitor the Actions tab. The release is created once the build workflows
   finish.

### Expected artifacts

**Windows:**

- `GeoDa_<version>_x86_Setup.exe` (32-bit)
- `GeoDa_<version>_x64_Setup.exe` (64-bit)
- `GeoDa_<version>_arm64_Setup.exe` (ARM64)
- `GeoDa_<version>_win7+x86_Setup.exe` (win7+ 32-bit)
- `GeoDa_<version>_win7+x64_Setup.exe` (win7+ 64-bit)

**macOS:**

- `GeoDa<version>-x86_64-Installer.dmg` (Intel)
- `GeoDa<version>-arm64-Installer.dmg` (Apple Silicon)

**Linux:**

- `GeoDa-<version>-x86_64.AppImage`

## Workflow files

- `.github/workflows/create_release.yml` — release creation and asset upload
- `.github/workflows/windows_build.yml` — Windows builds
- `.github/workflows/osx_build.yml` — macOS builds
- `.github/workflows/appimage-build.yml` — Linux AppImage build

## Troubleshooting

### Build failures

A failed build workflow does not stop the release: the remaining artifacts
are uploaded with a warning. Check the build logs and, if necessary, re-run
the failed workflow and then re-run the release workflow.

### Missing artifacts

Each upload is best-effort. If an artifact is missing, download it from the
build workflow run and upload it to the release manually.

### Timing

The release workflow waits up to 90 minutes (180 checks, 30 seconds apart)
for the build workflows started by the tag. A re-run of a workflow adds
another run; the newest run of each workflow is the one that counts.

### Manual release creation

If the automated workflow fails, create the release manually: download the
artifacts from the build runs for the tag and attach them to a new release.

## Configuration

### Version format

Tags are `vX.Y.Z` (e.g. `v1.22.2`); the `v` prefix is stripped for the
version string. The version itself comes from `version.h`, which drives the
installer names and the app bundle metadata.

## Security

The workflow uses the default `GITHUB_TOKEN` to read workflow runs and
artifacts and to create the release. The macOS signing and notarization
credentials are separate repository secrets; see
`.github/workflows/README_NOTARIZATION.md`.

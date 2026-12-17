# Windows installer versions

[update_installer_version.py](update_installer_version.py) reads the same
[version.h](../../version.h) values as the application via
[version.cmake](../version.cmake). It updates both `AppVersion` and the
version in `OutputBaseFilename` for the five Inno Setup definitions.
An absent or duplicate field stops packaging.

The Windows workflow runs the updater before invoking Inno Setup. To update
the working copies manually, run `python BuildTools/windows/update_installer_version.py`
from the repository root. To test a version change in temporary copies, run
`python BuildTools/test_release.py`.

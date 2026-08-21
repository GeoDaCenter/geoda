[Setup]
AppName=GeoDa                                                      
AppPublisher=GeoDa Center
AppPublisherURL=https://spatial.uchicago.edu/
AppSupportURL=https://spatial.uchicago.edu/
AppUpdatesURL=https://spatial.uchicago.edu/
AppSupportPhone=(480)965-7533
AppVersion=1.22.2
DefaultDirName={pf}\GeoDa Software
DefaultGroupName=GeoDa Software
; Since no icons will be created in "{group}", we don't need the wizard
; to ask for a Start Menu folder name:
;DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\GeoDa.exe
Compression=lzma2
SolidCompression=yes
OutputDir=..\..
OutputBaseFilename=GeoDa_1.22.2_x64_Setup
;OutputDir=userdocs:Inno Setup Examples Output

; "ArchitecturesAllowed=x64" specifies that Setup cannot run on
; anything but x64.
; Note: We don't set ProcessorsAllowed because we want this
; installation to run on all architectures (including Itanium,
; since it's capable of running 32-bit code too).
ArchitecturesAllowed=x64

; "ArchitecturesInstallIn64BitMode=x64" requests that the install be
; done in "64-bit mode" on x64, meaning it should use the native
; 64-bit Program Files directory and the 64-bit view of the registry.
ArchitecturesInstallIn64BitMode=x64

ChangesAssociations=yes
UninstallLogMode=new
; Inno's default. It only takes effect on Windows 10 22H2+/Windows 11;
; older Windows ignores it, so the pre-delete checks remain required.
RedirectionGuard=yes

ShowLanguageDialog=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "portuguese"; MessagesFile: "compiler:Languages\Portuguese.isl"
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[dirs]
; Keep the ACL the application folder inherits from Program Files. Granting
; Everyone write access here would let any local account replace GeoDa.exe,
; the uninstaller, or one of the DLLs GeoDa loads. User state is written to
; %APPDATA%\GeoDa on Windows, so this folder only needs read access.
Name: "{app}\basemap_cache"
Name: "{app}\lang"
Name: "{app}\proj"

[Files]
Source: "..\..\Release\GeoDa.exe"; DestDir: "{app}"; DestName: "GeoDa.exe"; Check: IsX64; Flags: ignoreversion overwritereadonly
Source: "..\..\..\CommonDistFiles\GeoDa.ico"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\copyright.txt"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\GPLv3.txt"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\cache.sqlite"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\geoda_prefs.sqlite"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\geoda_prefs.json"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\web_plugins\*"; DestDir: "{app}\web_plugins"; Flags: recursesubdirs
Source: "..\..\..\CommonDistFiles\proj\*"; DestDir: "{app}\proj"; Flags: recursesubdirs

Source: "VC_redist.x64.exe"; DestDir: "{app}"; Flags: dontcopy
Source: "..\..\temp\OpenCL\sdk\bin\x64\OpenCL.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
; wxWidgets is built non-monolithic (MONOLITHIC=0) so CMake's FindwxWidgets can
; resolve per-component libs; package every split DLL from the build dir.
Source: "..\..\temp\wxWidgets\lib\vc_x64_dll\*.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\expat.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\freexl.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\gdal302.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\geos.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\geos_c.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\iconv.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\libcrypto-1_1-x64.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\libcurl.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\libmysql.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\libpq.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\libssl-1_1-x64.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\libxml2.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\openjp2.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\proj.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\proj_6_1.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\spatialite.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\sqlite3.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\xerces-c_3_2.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\zlib1.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\gdal\plugins\ogr_OCI.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\gdal\plugins-optional\ogr_PG.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\gdal\plugins-optional\ogr_MSSQLSpatial.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\libraries\bin\gdal\plugins-external\ogr_FileGDB.dll"; DestDir: "{app}"; Flags: ignoreversion overwritereadonly
Source: "..\..\..\..\Algorithms\lisa_kernel.cl"; DestDir: "{app}"
Source: "..\..\..\..\internationalization\lang\*"; DestDir: "{app}\lang"; Flags: recursesubdirs
; Add lang data back to {app} so they can be copied to other new windows users
Source: "..\..\..\..\internationalization\lang\*"; DestDir: "{app}\lang"; Flags: recursesubdirs
Source: "..\..\..\..\spreg_engine\manifest\*"; DestDir: "{app}\spreg_engine\manifest"; Flags: recursesubdirs
Source: "..\..\..\..\spreg_engine\solver\*"; DestDir: "{app}\spreg_engine\solver"; Flags: recursesubdirs
Source: "..\..\libraries\bin\gdal-data\*"; DestDir: "{app}\data"; Flags: recursesubdirs

;Source: "Readme.txt"; DestDir: "{app}"; Flags: isreadme

[Icons]
Name: "{group}\GeoDa"; Filename: "{app}\GeoDa.exe"
;Name: "{group}\GeoDa"; Filename: "{app}\run_geoda.bat"; IconFilename: "{app}\GeoDa.ico"
Name: "{group}\Uninstall"; Filename: "{uninstallexe}"
Name: "{commondesktop}\GeoDa"; Filename: "{app}\GeoDa.exe"
;Name: "{commondesktop}\GeoDa"; Filename: "{app}\run_geoda.bat"; IconFilename: "{app}\GeoDa.ico"

[Registry]
; set PATH
; set GEODA_GDAL_DATA
; Root: HKCU; Subkey: "Environment"; ValueType:string; ValueName:"GDAL_DATA"; ValueData:"{app}\data"; Flags: preservestringtype uninsdeletevalue
; set GEODA_OGR_DRIVER_PATH
; Root: HKCU; Subkey: "Environment"; ValueType:string; ValueName:"OGR_DRIVER_PATH"; ValueData:"{app}"; Flags: preservestringtype uninsdeletevalue
; Root: HKCU; Subkey: "Environment"; ValueType:string; ValueName:"PROJ_LIB"; ValueData:"{app}\proj"; Flags: preservestringtype uninsdeletevalue

Root: HKCR; Subkey: ".gda"; ValueType: string; ValueName: ""; ValueData: "GeoDaProjectFile"; Flags: uninsdeletevalue
Root: HKCR; Subkey: "GeoDaProjectFile"; ValueType: string; ValueName: ""; ValueData: "GeoDa Project File"; Flags: uninsdeletekey
Root: HKCR; Subkey: "GeoDaProjectFile\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\GeoDa.exe,0"
Root: HKCR; Subkey: "GeoDaProjectFile\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\GeoDa.exe"" ""%1"""

; set Browser Emulation for wxWebView to IE 11.  IE 10 or earlier does not work with current D3
Root: "HKCU"; Subkey: "Software\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION"; ValueType: dword; ValueName:"GeoDa.exe"; ValueData:"$2AF9"

;Local Machine
Root: "HKLM"; Subkey: "SOFTWARE\Microsoft\Internet Explorer\MAIN\FeatureControl\FEATURE_BROWSER_EMULATION"; ValueType: dword; ValueName: "GeoDa.exe"; ValueData: "$2AF9"

;64 Bit Mode
Root: "HKLM"; Subkey: "SOFTWARE\Wow6432Node\Microsoft\Internet Explorer\MAIN\FeatureControl\FEATURE_BROWSER_EMULATION"; ValueType: dword; ValueName: "GeoDa.exe"; ValueData: "$2AF9"; Check: IsWin64
;run as admin
;Root: "HKLM"; Subkey: "SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers\"; ValueType: String; ValueName: "{app}\GeoDa.exe"; ValueData: "RUNASADMIN"; Flags: uninsdeletekeyifempty uninsdeletevalue; MinVersion: 0,6.1

[Code]
var
  PreviousInstallDir: String;
  PreviousUninstaller: String;
  SkipOldUninstaller: Boolean;
  AclCheckInconclusive: Boolean;
  OldUnsafeFolder1: String;
  OldUnsafeFolder2: String;

// GetVolumeInformation and GetDriveType are not built-in support functions;
// declare them so the installer can tell a local NTFS volume (where the ACL
// check applies) from FAT, exFAT, a UNC share or a mapped network drive
// (where it must not block a fresh install).
function GetVolumeInformation(
  lpRootPathName: string; lpVolumeNameBuffer: string; nVolumeNameSize: DWORD;
  var lpVolumeSerialNumber: DWORD; var lpMaximumComponentLength: DWORD;
  var lpFileSystemFlags: DWORD; lpFileSystemNameBuffer: string;
  nFileSystemNameSize: DWORD): BOOL;
  external 'GetVolumeInformationW@kernel32.dll stdcall';

function GetDriveTypeW(lpRootPathName: string): DWORD;
  external 'GetDriveTypeW@kernel32.dll stdcall';

function GetFullPathNameW(lpFileName: String; nBufferLength: DWORD;
  lpBuffer: String; lpFilePart: DWORD): DWORD;
  external 'GetFullPathNameW@kernel32.dll stdcall';

function IsX64: Boolean;
begin
  Result := Is64BitInstallMode and (ProcessorArchitecture = paX64);
end;

function VCRedistNeedsInstall: Boolean;
begin
  Result := not RegKeyExists(HKLM,'SOFTWARE\WOW6432Node\Microsoft\VisualStudio\14.0\VC\Runtimes\X64');
end;

function IsGeoDaInstalled: Boolean;
begin
  Result := RegValueExists(HKEY_LOCAL_MACHINE,'Software\Microsoft\Windows\CurrentVersion\Uninstall\GeoDa_is1', 'UninstallString') or
            RegValueExists(HKEY_LOCAL_MACHINE,'Software\Microsoft\Windows\CurrentVersion\Uninstall\GeoDa_is2', 'UninstallString') or
            RegValueExists(HKEY_CURRENT_USER,'Software\Microsoft\Windows\CurrentVersion\Uninstall\GeoDa_is1', 'UninstallString') or
            RegValueExists(HKEY_CURRENT_USER,'Software\Microsoft\Windows\CurrentVersion\Uninstall\GeoDa_is2', 'UninstallString');
end;

// Returns the uninstaller path registered under HKLM for the given uninstall
// key, if any. Only the machine-wide registration is used to decide what may
// run elevated: a per-user (HKCU) entry can be created by any local account.
function GetMachineUninstallString(KeyName: String): String;
var
  S: String;
begin
  Result := '';
  if RegQueryStringValue(HKLM,
      'Software\Microsoft\Windows\CurrentVersion\Uninstall\' + KeyName,
      'UninstallString', S) then
    Result := RemoveQuotes(S);
end;

// HKCU registrations are only used to find the previous folder for cleanup,
// never to decide what may run elevated.
function GetUserUninstallString(KeyName: String): String;
var
  S: String;
begin
  Result := '';
  if RegQueryStringValue(HKCU,
      'Software\Microsoft\Windows\CurrentVersion\Uninstall\' + KeyName,
      'UninstallString', S) then
    Result := RemoveQuotes(S);
end;

function GetExistingUninstaller: String;
begin
  Result := GetMachineUninstallString('GeoDa_is1');
  if Result = '' then
    Result := GetMachineUninstallString('GeoDa_is2');
end;

// Canonicalizes a path for trust comparisons: strips a \\?\ prefix, resolves
// . and .. components, and removes a trailing backslash except on a root.
function CanonicalizePath(Path: String): String;
var
  Buf: String;
  Len: DWORD;
begin
  Result := Path;
  if Result = '' then
    Exit;
  if Copy(Result, 1, 4) = '\\?\' then
  begin
    if CompareText(Copy(Result, 5, 4), 'UNC\') = 0 then
      Result := '\\' + Copy(Result, 9, Length(Result) - 8)
    else if (Length(Result) >= 7) and (Copy(Result, 6, 1) = ':') then
      Result := Copy(Result, 5, Length(Result) - 4);
  end;
  SetLength(Buf, 4096);
  Len := GetFullPathNameW(Result, Length(Buf), Buf, 0);
  if (Len > 0) and (Len < 4096) then
  begin
    if Pos(#0, Buf) > 0 then
      Result := Copy(Buf, 1, Pos(#0, Buf) - 1);
  end;
  while (Length(Result) > 3) and (Copy(Result, Length(Result), 1) = '\') do
    Result := Copy(Result, 1, Length(Result) - 1);
end;

function NormalizeDir(Dir: String): String;
begin
  Result := CanonicalizePath(Dir);
end;

function GetParentDir(Path: String): String;
begin
  Result := NormalizeDir(ExtractFilePath(Path));
end;

function JoinDir(Dir, Name: String): String;
begin
  if Dir = '' then
    Result := ''
  else
  begin
    Dir := NormalizeDir(Dir);
    if (Length(Dir) > 0) and (Copy(Dir, Length(Dir), 1) = '\') then
      Result := Dir + Name
    else
      Result := Dir + '\' + Name;
  end;
end;

// Inno Setup names its uninstaller unins<number>.exe. Requiring the same
// prefix and extension keeps the per-user cleanup from acting on an arbitrary
// executable.
function IsInnoUninstallerName(Name: String): Boolean;
begin
  Result := (CompareText(Copy(Name, 1, 5), 'unins') = 0) and
            (CompareText(ExtractFileExt(Name), '.exe') = 0);
end;

// True when Dir is a drive root (C:\ or a UNC share root).
function IsDriveRootDir(Dir: String): Boolean;
var
  Root: String;
begin
  Root := ExtractFileDrive(Dir);
  Result := (Root <> '') and
            (CompareText(NormalizeDir(Dir), NormalizeDir(Root + '\')) = 0);
end;

// True for a drive root, {pf}/{win} themselves, the Program Files folders and
// anything under the Windows folder. Such a path is never removed recursively.
function IsProtectedSystemDir(Dir: String): Boolean;
var
  N, W: String;
begin
  N := NormalizeDir(Dir);
  W := NormalizeDir(ExpandConstant('{win}'));
  Result := (N = '') or IsDriveRootDir(Dir) or
            (CompareText(N, NormalizeDir(ExpandConstant('{pf}'))) = 0) or
            (CompareText(N, W) = 0) or
            (CompareText(N, 'C:\Program Files') = 0) or
            (CompareText(N, 'C:\Program Files (x86)') = 0) or
            (CompareText(Copy(N, 1, Length(W) + 1), W + '\') = 0);
end;

// True when Dir is provably GeoDa's own installation tree: the registered Inno
// uninstaller and its log live in Dir, GeoDa.exe is there, and Dir is not a
// drive root or a protected system directory.
function IsProvenGeoDaTree(Dir, ExePath: String): Boolean;
var
  DataPath: String;
begin
  Result := False;
  if (Dir = '') or (ExePath = '') then
    Exit;
  if IsProtectedSystemDir(Dir) then
  begin
    Log('Refusing to treat a protected system directory as a GeoDa install tree: ' + Dir);
    Exit;
  end;
  if not IsInnoUninstallerName(ExtractFileName(ExePath)) then
    Exit;
  if CompareText(NormalizeDir(GetParentDir(ExePath)), NormalizeDir(Dir)) <> 0 then
    Exit;
  if not FileExists(ExePath) then
  begin
    Log('The registered uninstaller does not exist: ' + ExePath);
    Exit;
  end;
  DataPath := ChangeFileExt(ExePath, '.dat');
  if not FileExists(DataPath) then
  begin
    Log('The registered uninstaller log does not exist: ' + DataPath);
    Exit;
  end;
  if not FileExists(JoinDir(Dir, 'GeoDa.exe')) then
  begin
    Log('The folder does not contain GeoDa.exe: ' + Dir);
    Exit;
  end;
  Result := True;
end;

// True when the recorded previous install folder can be removed recursively.
function PreviousInstallIsGeoDaTree: Boolean;
begin
  Result := IsProvenGeoDaTree(PreviousInstallDir, PreviousUninstaller);
end;

// True when Dir is one of the default GeoDa installation folders. These are
// admin-only, so the recursive removal may proceed without enumerating them.
function IsDefaultGeoDaDir(Dir: String): Boolean;
var
  N: String;
begin
  N := NormalizeDir(Dir);
  Result := (CompareText(N, NormalizeDir(ExpandConstant('{pf}\GeoDa Software'))) = 0) or
            (CompareText(N, 'C:\Program Files\GeoDa Software') = 0) or
            (CompareText(N, 'C:\Program Files (x86)\GeoDa Software') = 0);
end;

// True when Name is an entry GeoDa's installers create in {app}. The arm64
// installer ships libraries\bin\*.dll, so any root-level DLL is accepted.
function IsAllowedGeoDaEntry(Name: String; Attr: LongWord): Boolean;
var
  Lower, Ext: String;
begin
  Lower := Lowercase(Name);
  if (Attr and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
  begin
    Result := (Lower = 'basemap_cache') or (Lower = 'data') or
              (Lower = 'lang') or (Lower = 'proj') or
              (Lower = 'spreg_engine') or (Lower = 'web_plugins');
    Exit;
  end;
  if Copy(Lower, 1, 5) = 'unins' then
  begin
    Ext := ExtractFileExt(Lower);
    if (Ext = '.exe') or (Ext = '.dat') or (Ext = '.msg') then
    begin
      Result := True;
      Exit;
    end;
  end;
  if ExtractFileExt(Lower) = '.dll' then
  begin
    Result := True;
    Exit;
  end;
  Result := (Lower = 'geoda.exe') or (Lower = 'geoda.ico') or
            (Lower = 'copyright.txt') or (Lower = 'gplv3.txt') or
            (Lower = 'cache.sqlite') or (Lower = 'geoda_prefs.sqlite') or
            (Lower = 'geoda_prefs.json') or (Lower = 'lisa_kernel.cl') or
            (Lower = 'vc_redist.x64.exe') or (Lower = 'vc_redist.x86.exe') or
            (Lower = 'vc_redist.arm64.exe');
end;

// True when every top-level entry of Dir is something GeoDa's installers
// create. Directories GeoDa creates are accepted as a whole.
function TreeHasOnlyGeoDaEntries(Dir: String): Boolean;
var
  FindRec: TFindRec;
  Name: String;
begin
  Result := False;
  if (Dir = '') or (not DirExists(Dir)) then
    Exit;
  Result := True;
  if not FindFirst(AddBackslash(Dir) + '*', FindRec) then
    Exit;
  repeat
    Name := FindRec.Name;
    if (Name <> '.') and (Name <> '..') then
    begin
      if not IsAllowedGeoDaEntry(Name, FindRec.Attributes) then
      begin
        Log('Unexpected entry in the previous installation folder: ' + Name);
        Result := False;
      end;
    end;
  until (not Result) or (not FindNext(FindRec));
  FindClose(FindRec);
end;

// True when the recorded previous folder is GeoDa's own tree and, for a custom
// folder, contains nothing but GeoDa's own entries.
function PreviousInstallCanBeRemoved: Boolean;
begin
  Result := IsProvenGeoDaTree(PreviousInstallDir, PreviousUninstaller) and
            (IsDefaultGeoDaDir(PreviousInstallDir) or
             TreeHasOnlyGeoDaEntries(PreviousInstallDir));
end;

// True for system folders that are safe as the nearest existing ancestor of a
// new destination.
function IsTrustedAncestorDir(Dir: String): Boolean;
var
  N: String;
begin
  N := NormalizeDir(Dir);
  Result := (N <> '') and
            ((CompareText(N, NormalizeDir(ExpandConstant('{pf}'))) = 0) or
             (CompareText(N, NormalizeDir(ExpandConstant('{win}'))) = 0) or
             (CompareText(N, 'C:\Program Files') = 0) or
             (CompareText(N, 'C:\Program Files (x86)') = 0));
end;

// True when Dir does not exist and its nearest existing ancestor is a trusted
// system folder. A fresh default {pf}\GeoDa Software install then needs no
// PowerShell-based ACL check.
function NearestExistingAncestorIsTrusted(Dir: String): Boolean;
var
  Cur, Parent: String;
begin
  Cur := NormalizeDir(Dir);
  while (Cur <> '') and (not DirExists(Cur)) do
  begin
    Parent := GetParentDir(Cur);
    if (Parent = '') or (Parent = Cur) then
    begin
      Cur := '';
      Break;
    end;
    Cur := Parent;
  end;
  Result := (Cur <> '') and IsTrustedAncestorDir(Cur);
end;

// Returns the previous installation folder. HKLM is authoritative. An HKCU
// registration is only used to locate a folder for cleanup, never to decide
// what may run elevated, and it must look like a GeoDa uninstaller pointing at
// a folder that actually contains GeoDa.exe. The removal step still validates
// the ancestors before deleting anything.
function GetExistingInstallDir: String;
var
  Candidate, DefaultDir, ExePath: String;
begin
  Result := '';
  PreviousUninstaller := '';
  // HKLM is authoritative.
  ExePath := GetExistingUninstaller;
  if ExePath <> '' then
  begin
    PreviousUninstaller := ExePath;
    Result := GetParentDir(ExePath);
    Exit;
  end;
  // A per-user registration is only used to locate a folder for cleanup. It
  // must be a real Inno uninstaller that exists, in the standard Program Files
  // folder, and that folder must contain GeoDa.exe before it may authorize a
  // deletion. It is never used to decide what runs elevated.
  ExePath := GetUserUninstallString('GeoDa_is1');
  if ExePath = '' then
    ExePath := GetUserUninstallString('GeoDa_is2');
  if ExePath = '' then
    Exit;
  if not IsInnoUninstallerName(ExtractFileName(ExePath)) then
  begin
    Log('Ignoring the per-user uninstall entry: it is not an Inno Setup uninstaller (' + ExePath + ').');
    Exit;
  end;
  if not FileExists(ExePath) then
  begin
    Log('Ignoring the per-user uninstall entry: the uninstaller does not exist (' + ExePath + ').');
    Exit;
  end;
  Candidate := GetParentDir(ExePath);
  if Candidate = '' then
    Exit;
  DefaultDir := ExpandConstant('{pf}\GeoDa Software');
  if CompareText(NormalizeDir(Candidate), NormalizeDir(DefaultDir)) <> 0 then
  begin
    Log('Ignoring the per-user uninstall entry outside the standard installation folder (' + Candidate + ').');
    Exit;
  end;
  if not FileExists(JoinDir(Candidate, 'GeoDa.exe')) then
  begin
    Log('Ignoring the per-user uninstall entry: ' + Candidate + ' does not contain GeoDa.exe.');
    Exit;
  end;
  PreviousUninstaller := ExePath;
  Result := Candidate;
end;

// True when Dir is the folder recorded by a successful install of a fixed
// installer (see CurStepChanged). The record lives in HKLM, so a standard
// user cannot create it.
function IsSecureInstallDir(Dir: String): Boolean;
var
  SecureDir: String;
begin
  Result := False;
  if (Dir = '') or
     (not RegQueryStringValue(HKLM, 'Software\GeoDaCenter\GeoDa',
                              'SecureAppDir', SecureDir)) then
    Exit;
  Result := (SecureDir <> '') and
            (CompareText(NormalizeDir(SecureDir), NormalizeDir(Dir)) = 0);
end;

// True when Path is on a network share, where the NTFS ACL check does not
// apply.
function IsUncPath(Path: String): Boolean;
begin
  Result := (Copy(Path, 1, 2) = '\\') or (Copy(Path, 1, 2) = '//');
end;

// True when Path is a mapped network drive. Get-Acl over SMB is not a local
// ACL check and may fail or inspect the server instead.
function IsRemotePath(Path: String): Boolean;
var
  Root: String;
begin
  Result := False;
  Root := ExtractFileDrive(Path);
  if Root = '' then
    Exit;
  Result := GetDriveTypeW(Root + '\') = 4; // DRIVE_REMOTE
end;

// True when Path lives on an NTFS volume. FAT/exFAT and network paths have no
// NTFS ACLs, so the check cannot run there.
function IsNtfsPath(Path: String): Boolean;
var
  Root, VolName, FsName: String;
  Serial, MaxComp, Flags: DWORD;
begin
  Result := False;
  Root := ExtractFileDrive(Path);
  if Root = '' then
    Exit;
  Root := Root + '\';
  SetLength(VolName, 260);
  SetLength(FsName, 260);
  if GetVolumeInformation(Root, VolName, Length(VolName), Serial, MaxComp, Flags,
                          FsName, Length(FsName)) then
  begin
    if Pos(#0, FsName) > 0 then
      FsName := Copy(FsName, 1, Pos(#0, FsName) - 1);
    Result := CompareText(Trim(FsName), 'NTFS') = 0;
  end;
end;

// True when the local NTFS ACL check can run for Path.
function CanVerifyAcl(Path: String): Boolean;
begin
  Result := False;
  Path := CanonicalizePath(Path);
  if Path = '' then
    Exit;
  // Short-circuit so a UNC path never reaches GetVolumeInformation.
  if IsUncPath(Path) then
    Exit;
  if IsRemotePath(Path) then
    Exit;
  Result := IsNtfsPath(Path);
end;

// Runs the ACL/owner check for Path in PowerShell. Upgrades and custom
// destinations require a working Windows PowerShell; a failure is
// inconclusive and setup fails closed. Returns True when the check
// completed, storing in Unsafe whether the path itself may be modified, in
// Reparse whether the path (or a parent, when CheckParent is True) is a
// reparse point, and in AncestorsUnsafe whether a parent folder may be
// modified or replaced by a non-administrator. For the path and its immediate
// parent all modification rights are checked; higher ancestors are checked for
// the rights needed to replace a child, ignoring inherit-only entries.
function CheckAcl(Path: String; CheckParent: Boolean; var Unsafe, Reparse, AncestorsUnsafe: Boolean): Boolean;
var
  ScriptFile, Script, Params, ParentFlag, P: String;
  ResultCode: Integer;
begin
  Result := False;
  Unsafe := True;
  Reparse := True;
  AncestorsUnsafe := True;
  if Path = '' then
    Exit;
  Path := CanonicalizePath(Path);
  if (not CheckParent) and (not FileExists(Path)) and (not DirExists(Path)) then
    Exit;
  ScriptFile := ExpandConstant('{tmp}\geoda-acl-check.ps1');
  Script :=
    'param([string]$Path, [string]$CheckParent)' + #13#10 +
    '$ErrorActionPreference = ''Stop''' + #13#10 +
    '$Trusted = @(''S-1-5-18'', ''S-1-5-32-544'', ''S-1-3-0'', ''S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'')' + #13#10 +
    '$UnsafeContents = [int][System.Security.AccessControl.FileSystemRights]::Write -bor [int][System.Security.AccessControl.FileSystemRights]::Delete -bor [int][System.Security.AccessControl.FileSystemRights]::DeleteSubdirectoriesAndFiles -bor [int][System.Security.AccessControl.FileSystemRights]::ChangePermissions -bor [int][System.Security.AccessControl.FileSystemRights]::TakeOwnership -bor 268435456 -bor 1073741824' + #13#10 +
    '$UnsafeReplace = [int][System.Security.AccessControl.FileSystemRights]::Delete -bor [int][System.Security.AccessControl.FileSystemRights]::DeleteSubdirectoriesAndFiles -bor [int][System.Security.AccessControl.FileSystemRights]::ChangePermissions -bor [int][System.Security.AccessControl.FileSystemRights]::TakeOwnership -bor 268435456' + #13#10 +
    '$Me = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value' + #13#10 +
    '$Targets = @()' + #13#10 +
    '$Contents = @{}' + #13#10 +
    '$Parents = @{}' + #13#10 +
    'if (Test-Path -LiteralPath $Path) { $Targets += $Path; $Contents[$Path] = $true }' + #13#10 +
    'if ($CheckParent -eq ''1'') {' + #13#10 +
    '    $Parent = [System.IO.Path]::GetDirectoryName($Path)' + #13#10 +
    '    $Found = $false' + #13#10 +
    '    if (($Parent -ne $null) -and ($Parent -ne '''') -and (Test-Path -LiteralPath $Parent)) {' + #13#10 +
    '        $Targets += $Parent' + #13#10 +
    '        $Parents[$Parent] = $true' + #13#10 +
    '        $Found = $true' + #13#10 +
    '    }' + #13#10 +
    '    $Cur = $Parent' + #13#10 +
    '    while (($Cur -ne $null) -and ($Cur -ne '''')) {' + #13#10 +
    '        $Next = [System.IO.Path]::GetDirectoryName($Cur)' + #13#10 +
    '        if (($Next -eq $null) -or ($Next -eq $Cur)) { break }' + #13#10 +
    '        $Cur = $Next' + #13#10 +
    '        if (Test-Path -LiteralPath $Cur) {' + #13#10 +
    '            $Targets += $Cur' + #13#10 +
    '            if (-not $Found) { $Parents[$Cur] = $true; $Found = $true }' + #13#10 +
    '        }' + #13#10 +
    '    }' + #13#10 +
    '}' + #13#10 +
    'if ($Targets.Count -eq 0) { exit 1 }' + #13#10 +
    '$BadPrimary = 0' + #13#10 +
    '$BadAncestor = 0' + #13#10 +
    'foreach ($Target in $Targets) {' + #13#10 +
    '    $Item = Get-Item -LiteralPath $Target -Force' + #13#10 +
    '    if ($null -eq $Item) { exit 1 }' + #13#10 +
    '    if ((([int]$Item.Attributes) -band [int][System.IO.FileAttributes]::ReparsePoint) -ne 0) { exit 11 }' + #13#10 +
    '    $Acl = Get-Acl -LiteralPath $Target' + #13#10 +
    '    if ($null -eq $Acl) { exit 1 }' + #13#10 +
    '    $IsPrimary = $Contents.ContainsKey($Target)' + #13#10 +
    '    $Higher = (-not $IsPrimary) -and (-not $Parents.ContainsKey($Target))' + #13#10 +
    '    if ($Higher) { $Mask = $UnsafeReplace } else { $Mask = $UnsafeContents }' + #13#10 +
    '    $Owner = $null' + #13#10 +
    '    try { $Owner = $Acl.GetOwner([System.Security.Principal.SecurityIdentifier]).Value } catch { }' + #13#10 +
    '    if (($Trusted -notcontains $Owner) -and ($Owner -ne $Me)) {' + #13#10 +
    '        if ($IsPrimary) { $BadPrimary++ } else { $BadAncestor++ }' + #13#10 +
    '    }' + #13#10 +
    '    foreach ($Ace in $Acl.Access) {' + #13#10 +
    '        if ($Higher -and ((([int]$Ace.PropagationFlags) -band [int][System.Security.AccessControl.PropagationFlags]::InheritOnly) -ne 0)) { continue }' + #13#10 +
    '        $Sid = $null' + #13#10 +
    '        try { $Sid = $Ace.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { }' + #13#10 +
    '        if (($Ace.AccessControlType -eq [System.Security.AccessControl.AccessControlType]::Allow) -and' + #13#10 +
    '            ((([int]($Ace.FileSystemRights)) -band $Mask) -ne 0) -and' + #13#10 +
    '            ($Trusted -notcontains $Sid) -and ($Sid -ne $Me)) {' + #13#10 +
    '            if ($IsPrimary) { $BadPrimary++ } else { $BadAncestor++ }' + #13#10 +
    '        }' + #13#10 +
    '    }' + #13#10 +
    '}' + #13#10 +
    'if ($BadAncestor -gt 0) { exit 12 }' + #13#10 +
    'if ($BadPrimary -gt 0) { exit 10 }' + #13#10 +
    'exit 0';
  if not SaveStringToFile(ScriptFile, Script, False) then
  begin
    AclCheckInconclusive := True;
    Log('Could not write the ACL check script; assuming the path is not trustworthy.');
    Exit;
  end;
  if CheckParent then
    ParentFlag := '1'
  else
    ParentFlag := '0';
  P := Path;
  if (not IsDriveRootDir(P)) and (Length(P) > 0) and (Copy(P, Length(P), 1) = '\') then
    P := Copy(P, 1, Length(P) - 1);
  Params := '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + ScriptFile + '" "' + P + '" "' + ParentFlag + '"';
  if Exec(ExpandConstant('{sysnative}\WindowsPowerShell\v1.0\powershell.exe'),
          Params, '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
  begin
    if ResultCode = 0 then
    begin
      Result := True;
      Unsafe := False;
      Reparse := False;
      AncestorsUnsafe := False;
    end
    else if ResultCode = 10 then
    begin
      Result := True;
      Unsafe := True;
      Reparse := False;
      AncestorsUnsafe := False;
    end
    else if ResultCode = 11 then
    begin
      Result := True;
      Unsafe := True;
      Reparse := True;
      AncestorsUnsafe := False;
    end
    else if ResultCode = 12 then
    begin
      Result := True;
      Unsafe := False;
      Reparse := False;
      AncestorsUnsafe := True;
    end
    else
    begin
      AclCheckInconclusive := True;
      Log('ACL check on ' + Path + ' returned exit code ' + IntToStr(ResultCode) + '; assuming it is not trustworthy.');
    end;
  end
  else
  begin
    AclCheckInconclusive := True;
    Log('Could not run PowerShell to check the ACL of ' + Path + '; assuming it is not trustworthy.');
  end;
  DeleteFile(ScriptFile);
end;

// Decides whether the previous version's uninstaller may be executed with this
// installer's elevated privileges. It must be an Inno Setup uninstaller
// (unins*.exe) with its companion .dat log, and neither it, its log, its
// folder, nor its ancestors may be modifiable or replaceable by a
// non-administrator.
function UninstallerIsTrusted(ExePath: String; var Trusted: Boolean): Boolean;
var
  Name, DataPath: String;
  Ok, Unsafe, Reparse, AncestorsUnsafe: Boolean;
  DataOk, DataUnsafe, DataReparse, DataAnc: Boolean;
begin
  Result := False;
  Trusted := False;
  if ExePath = '' then
    Exit;
  ExePath := CanonicalizePath(ExePath);
  Name := ExtractFileName(ExePath);
  if not IsInnoUninstallerName(Name) then
  begin
    Log('The registered uninstaller is not an Inno Setup uninstaller: ' + ExePath);
    Exit;
  end;
  if not FileExists(ExePath) then
  begin
    Log('The registered uninstaller does not exist: ' + ExePath);
    Exit;
  end;
  DataPath := ChangeFileExt(ExePath, '.dat');
  if not FileExists(DataPath) then
  begin
    Log('The registered uninstaller log does not exist: ' + DataPath);
    Exit;
  end;
  if not CanVerifyAcl(ExePath) then
  begin
    Log('The registered uninstaller is not on a local NTFS volume: ' + ExePath);
    Exit;
  end;
  Ok := CheckAcl(ExePath, True, Unsafe, Reparse, AncestorsUnsafe);
  if not Ok then
    Exit;
  DataOk := CheckAcl(DataPath, False, DataUnsafe, DataReparse, DataAnc);
  if not DataOk then
    Exit;
  Result := True;
  Trusted := (not Unsafe) and (not Reparse) and (not AncestorsUnsafe) and
             (not DataUnsafe) and (not DataReparse) and (not DataAnc);
end;

// Walks the tree without following reparse points and checks every directory
// (for modification rights) and every shipped code file. Returns True when the
// check completed, storing in Unsafe and Reparse whether the tree contains
// something that must not receive an elevated install.
function ValidateTree(Dir: String; ReparseOnly: Boolean; var Unsafe, Reparse: Boolean): Boolean;
var
  ScriptFile, Script, Params: String;
  ResultCode: Integer;
begin
  Result := False;
  Unsafe := True;
  Reparse := True;
  Dir := CanonicalizePath(Dir);
  if (Dir = '') or (not DirExists(Dir)) then
    Exit;
  ScriptFile := ExpandConstant('{tmp}\geoda-tree-check.ps1');
  Script :=
    'param([string]$Path, [string]$ReparseOnly)' + #13#10 +
    '$ErrorActionPreference = ''Stop''' + #13#10 +
    '$Trusted = @(''S-1-5-18'', ''S-1-5-32-544'', ''S-1-3-0'', ''S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'')' + #13#10 +
    '$Unsafe = [int][System.Security.AccessControl.FileSystemRights]::Write -bor [int][System.Security.AccessControl.FileSystemRights]::Delete -bor [int][System.Security.AccessControl.FileSystemRights]::DeleteSubdirectoriesAndFiles -bor [int][System.Security.AccessControl.FileSystemRights]::ChangePermissions -bor [int][System.Security.AccessControl.FileSystemRights]::TakeOwnership -bor 268435456 -bor 1073741824' + #13#10 +
    '$CodeExt = @(''.exe'', ''.dll'', ''.py'', ''.js'', ''.mjs'', ''.json'', ''.cl'', ''.bat'', ''.cmd'', ''.ps1'', ''.msi'', ''.vbs'', ''.wsf'', ''.hta'', ''.html'', ''.htm'', ''.svg'', ''.wasm'', ''.pyd'', ''.pyc'', ''.pyo'', ''.pyw'')' + #13#10 +
    '$Me = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value' + #13#10 +
    '$Bad = 0' + #13#10 +
    '$Stack = New-Object System.Collections.Stack' + #13#10 +
    '$Stack.Push($Path)' + #13#10 +
    'while ($Stack.Count -gt 0) {' + #13#10 +
    '    $Entry = $Stack.Pop()' + #13#10 +
    '    $Item = Get-Item -LiteralPath $Entry -Force' + #13#10 +
    '    if ($null -eq $Item) { exit 1 }' + #13#10 +
    '    if ((([int]$Item.Attributes) -band [int][System.IO.FileAttributes]::ReparsePoint) -ne 0) { exit 11 }' + #13#10 +
    '    $IsDir = ((([int]$Item.Attributes) -band [int][System.IO.FileAttributes]::Directory) -ne 0)' + #13#10 +
    '    if ($ReparseOnly -ne ''1'') {' + #13#10 +
    '        $Leaf = [System.IO.Path]::GetFileName($Entry)' + #13#10 +
    '        $Skip = (([System.IO.Path]::GetDirectoryName($Entry) -eq $Path) -and ($Leaf -match ''^unins[0-9]+\.(exe|dat|msg)$''))' + #13#10 +
    '        if ((-not $Skip) -and ($IsDir -or ($CodeExt -contains ([System.IO.Path]::GetExtension($Entry).ToLowerInvariant())))) {' + #13#10 +
    '            $Acl = Get-Acl -LiteralPath $Entry' + #13#10 +
    '            if ($null -eq $Acl) { exit 1 }' + #13#10 +
    '            $Owner = $null' + #13#10 +
    '            try { $Owner = $Acl.GetOwner([System.Security.Principal.SecurityIdentifier]).Value } catch { }' + #13#10 +
    '            if (($Trusted -notcontains $Owner) -and ($Owner -ne $Me)) { $Bad++ }' + #13#10 +
    '            foreach ($Ace in $Acl.Access) {' + #13#10 +
    '                $Sid = $null' + #13#10 +
    '                try { $Sid = $Ace.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { }' + #13#10 +
    '                if (($Ace.AccessControlType -eq [System.Security.AccessControl.AccessControlType]::Allow) -and' + #13#10 +
    '                    ((([int]($Ace.FileSystemRights)) -band $Unsafe) -ne 0) -and' + #13#10 +
    '                    ($Trusted -notcontains $Sid) -and ($Sid -ne $Me)) { $Bad++ }' + #13#10 +
    '            }' + #13#10 +
    '        }' + #13#10 +
    '    }' + #13#10 +
    '    if ($IsDir) {' + #13#10 +
    '        foreach ($Child in [System.IO.Directory]::GetFileSystemEntries($Entry)) { $Stack.Push($Child) }' + #13#10 +
    '    }' + #13#10 +
    '}' + #13#10 +
    'if ($Bad -gt 0) { exit 10 }' + #13#10 +
    'exit 0';
  if not SaveStringToFile(ScriptFile, Script, False) then
  begin
    AclCheckInconclusive := True;
    Log('Could not write the tree check script; assuming the tree is not trustworthy.');
    Exit;
  end;
  if ReparseOnly then
    Params := '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + ScriptFile + '" "' + Dir + '" "1"'
  else
    Params := '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + ScriptFile + '" "' + Dir + '" "0"';
  if Exec(ExpandConstant('{sysnative}\WindowsPowerShell\v1.0\powershell.exe'),
          Params, '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
  begin
    if ResultCode = 0 then
    begin
      Result := True;
      Unsafe := False;
      Reparse := False;
    end
    else if ResultCode = 10 then
    begin
      Result := True;
      Unsafe := True;
      Reparse := False;
    end
    else if ResultCode = 11 then
    begin
      Result := True;
      Unsafe := True;
      Reparse := True;
    end
    else
    begin
      AclCheckInconclusive := True;
      Log('Tree check on ' + Dir + ' returned exit code ' + IntToStr(ResultCode) + '; assuming it is not trustworthy.');
    end;
  end
  else
  begin
    AclCheckInconclusive := True;
    Log('Could not run PowerShell to check the tree at ' + Dir + '; assuming it is not trustworthy.');
  end;
  DeleteFile(ScriptFile);
end;

// True when a shipped file has safe ownership and permissions. A missing file
// is not a problem here (it is simply not installed).
function FileIsTrusted(Path: String): Boolean;
var
  Ok, Unsafe, Reparse, AncestorsUnsafe: Boolean;
begin
  Result := True;
  if not FileExists(Path) then
    Exit;
  Ok := CheckAcl(Path, False, Unsafe, Reparse, AncestorsUnsafe);
  Result := Ok and (not Unsafe) and (not Reparse) and (not AncestorsUnsafe);
end;

// True when Path's ancestors are trusted and it is not a reparse point. The
// path itself may be writable: it is about to be deleted.
function ValidateAncestors(Path: String): Boolean;
var
  Ok, Unsafe, Reparse, AncestorsUnsafe: Boolean;
begin
  if not CanVerifyAcl(Path) then
  begin
    Log('The previous installation folder is not on a local NTFS volume: ' + Path);
    Result := False;
    Exit;
  end;
  Ok := CheckAcl(Path, True, Unsafe, Reparse, AncestorsUnsafe);
  Result := Ok and (not Reparse) and (not AncestorsUnsafe);
  if not Result then
    Log('The previous installation folder or one of its ancestors is not safe to remove: ' + Path);
end;

// True when Dir is a safe destination: its parents cannot be replaced, and an
// existing tree contains no unsafe permissions, code files or reparse points.
// A destination that does not exist yet is accepted when its nearest existing
// ancestor is safe; on FAT/exFAT, UNC or a mapped drive it is accepted without
// the check (there is no local NTFS ACL to inspect).
function ValidateDestination(Dir: String): Boolean;
var
  Ok, Unsafe, Reparse, AncestorsUnsafe: Boolean;
begin
  Result := False;
  AclCheckInconclusive := False;
  if Dir = '' then
    Exit;
  // FAT/exFAT, UNC shares and mapped network drives have no local NTFS ACLs.
  // A fresh destination is allowed (Setup used to install to such media); an
  // existing folder cannot be verified and is refused.
  if not CanVerifyAcl(Dir) then
  begin
    if not DirExists(Dir) then
    begin
      Log('Skipping the ACL check for the new destination ' + Dir + ' (not local NTFS or a network path).');
      Result := True;
    end
    else
      Log('Cannot verify the permissions of the existing destination ' + Dir + ' (not local NTFS or a network path).');
    Exit;
  end;
  // A new destination under a trusted system folder inherits that folder's
  // ACL, so a fresh default install must not need PowerShell. Keep the check
  // for existing trees and for new destinations under untrusted ancestors.
  if not DirExists(Dir) then
  begin
    if NearestExistingAncestorIsTrusted(Dir) then
    begin
      Log('Skipping the ACL check for the new destination under a trusted system folder: ' + Dir);
      Result := True;
      Exit;
    end;
  end;
  Ok := CheckAcl(Dir, True, Unsafe, Reparse, AncestorsUnsafe);
  if not Ok then
  begin
    AclCheckInconclusive := True;
    Log('Cannot verify the permissions of the destination: ' + Dir);
    Exit;
  end;
  if Reparse or AncestorsUnsafe then
  begin
    Log('The destination or one of its parent folders can be replaced by another user: ' + Dir);
    Exit;
  end;
  if not DirExists(Dir) then
  begin
    Result := not Unsafe;
    Exit;
  end;
  if not ValidateTree(Dir, False, Unsafe, Reparse) then
    Exit;
  Result := (not Unsafe) and (not Reparse);
  if not Result then
    Log('The destination tree contains unsafe permissions or a reparse point: ' + Dir);
end;

// Returns the previous version's uninstaller path only when it comes from the
// machine-wide registration, that folder was recorded by a fixed installer,
// and the uninstaller and its log pass the check. Returns '' otherwise.
function FindTrustedUninstaller: String;
var
  Candidate: String;
  Ok, Trusted: Boolean;
begin
  Result := '';
  OldUnsafeFolder1 := '';
  OldUnsafeFolder2 := '';
  Candidate := GetMachineUninstallString('GeoDa_is1');
  if Candidate <> '' then
  begin
    Ok := UninstallerIsTrusted(Candidate, Trusted);
    if Ok then
    begin
      if Trusted and IsSecureInstallDir(GetParentDir(Candidate)) then
      begin
        Result := Candidate;
        Exit;
      end;
      if not Trusted then
        OldUnsafeFolder1 := GetParentDir(Candidate);
    end;
  end;
  Candidate := GetMachineUninstallString('GeoDa_is2');
  if Candidate <> '' then
  begin
    Ok := UninstallerIsTrusted(Candidate, Trusted);
    if Ok then
    begin
      if Trusted and IsSecureInstallDir(GetParentDir(Candidate)) then
        Result := Candidate
      else if not Trusted then
        OldUnsafeFolder2 := GetParentDir(Candidate);
    end;
  end;
end;

// True only for the recorded previous GeoDa installation folder, and only
// while it still carries the GeoDa install identity. Never true for a folder
// the user merely chose, even if it contains a portable GeoDa.exe.
function ShouldCleanOldInstall: Boolean;
var
  Dir: String;
begin
  Dir := ExpandConstant('{app}');
  Result := (PreviousInstallDir <> '') and
            (CompareText(NormalizeDir(Dir), NormalizeDir(PreviousInstallDir)) = 0) and
            PreviousInstallCanBeRemoved;
end;

// User-facing reason a destination was rejected, based on why the check
// failed: unverifiable filesystem, unavailable ACL check, or unsafe rights.
function DestinationErrorMessage(Dir: String): String;
begin
  if (not CanVerifyAcl(Dir)) and DirExists(Dir) then
    Result := 'GeoDa cannot verify the permissions of the existing installation folder because it is not on a local NTFS volume (or is a network path). Choose a local NTFS folder.'
  else if AclCheckInconclusive then
    Result := 'GeoDa could not verify the permissions of this folder because the permission check could not run (Windows PowerShell may be blocked on this computer). Setup will not install until the check can run; ask an administrator to allow Windows PowerShell for this installer, then run Setup again.'
  else
    Result := 'GeoDa cannot install into this folder because it, or one of its parent folders, can be modified by other users. Choose a different folder, then run Setup again.';
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Dir: String;
  SameDir: Boolean;
  Ok, Unsafe, Reparse: Boolean;
begin
  Result := '';
  Dir := ExpandConstant('{app}');
  AclCheckInconclusive := False;
  SameDir := (PreviousInstallDir <> '') and
             (CompareText(NormalizeDir(Dir), NormalizeDir(PreviousInstallDir)) = 0);

  if SkipOldUninstaller and (PreviousInstallDir <> '') then
  begin
    // A stale registration: there is nothing to remove.
    if not DirExists(PreviousInstallDir) then
    begin
      Log('The previous installation folder no longer exists: ' + PreviousInstallDir);
      if not ValidateDestination(Dir) then
      begin
        Result := DestinationErrorMessage(Dir);
        Exit;
      end;
    end
    // Never recursively delete a folder unless it is provably GeoDa's own
    // tree: registered uninstaller, its log and GeoDa.exe in that folder, and
    // the folder is not a drive root or a protected system directory.
    else if not PreviousInstallCanBeRemoved then
    begin
      if SameDir then
      begin
        Result := 'GeoDa cannot upgrade this folder because it is not a recognized GeoDa installation or it contains files that GeoDa did not install. Uninstall GeoDa or clean that folder manually, then run Setup again. Setup will not delete it.';
        Exit;
      end;
      if not ValidateDestination(Dir) then
      begin
        Result := DestinationErrorMessage(Dir);
        Exit;
      end;
      Log('Warning: the previous installation folder was left in place because it is not a recognized GeoDa installation or it contains files GeoDa did not install: ' + PreviousInstallDir);
    end
    else if not CanVerifyAcl(PreviousInstallDir) then
    begin
      // No local NTFS ACLs on this volume (FAT/exFAT/UNC/mapped). The recorded
      // path plus the proven GeoDa tree are the available checks; remove it so
      // the next run can upgrade in place too.
      if not SameDir then
      begin
        if not ValidateDestination(Dir) then
        begin
          Result := DestinationErrorMessage(Dir);
          Exit;
        end;
      end;
      if DirExists(PreviousInstallDir) then
      begin
        if not DelTree(PreviousInstallDir, True, True, True) then
        begin
          Result := 'GeoDa could not remove the previous installation folder. Make sure no GeoDa process is running, then run Setup again.';
          Exit;
        end;
        Log('Removed the previous installation folder: ' + PreviousInstallDir);
      end
      else
        Log('The previous installation folder no longer exists: ' + PreviousInstallDir);
      if not SameDir then
      begin
        if not ValidateDestination(Dir) then
        begin
          Result := DestinationErrorMessage(Dir);
          Exit;
        end;
      end;
    end
    else
    begin
      // Re-check immediately before the destructive step.
      if not ValidateAncestors(PreviousInstallDir) then
      begin
        // Do not touch a folder that cannot be verified. Installing to a
        // different, safe folder is still allowed.
        if SameDir then
        begin
          if AclCheckInconclusive then
            Result := 'GeoDa could not verify the previous installation folder because the permission check could not run (Windows PowerShell may be blocked on this computer), so Setup will not remove it. Run Setup again as an administrator, allow the check, or remove that folder manually.'
          else
            Result := 'GeoDa cannot safely remove the previous installation folder because it, or one of its parent folders, can be modified by other users. Run Setup again as an administrator, or remove that folder manually.';
          Exit;
        end;
        if not ValidateDestination(Dir) then
        begin
          Result := DestinationErrorMessage(Dir);
          Exit;
        end;
        Log('Warning: the previous installation folder was left in place because it could not be verified: ' + PreviousInstallDir);
      end
      else
      begin
        // Validate a different destination before the old installation is
        // removed; the post-removal validation below remains as a recheck.
        if not SameDir then
        begin
          if not ValidateDestination(Dir) then
          begin
            Result := DestinationErrorMessage(Dir);
            Exit;
          end;
        end;
        if not DirExists(PreviousInstallDir) then
          Log('The previous installation folder no longer exists: ' + PreviousInstallDir)
        else
        begin
          // Reject a junction or symlink anywhere in the old tree before
          // removing it, so the removal cannot be redirected outside it.
          Ok := ValidateTree(PreviousInstallDir, True, Unsafe, Reparse);
          if (not Ok) or Reparse then
          begin
            if SameDir then
            begin
              if not Ok then
                Result := 'GeoDa could not check the previous installation folder before removing it (the permission check could not run). Run Setup again as an administrator, or remove that folder manually.'
              else
                Result := 'GeoDa cannot safely remove the previous installation folder because it contains a link or junction. Remove that folder manually, then run Setup again.';
              Exit;
            end;
            if not ValidateDestination(Dir) then
            begin
              Result := DestinationErrorMessage(Dir);
              Exit;
            end;
            Log('Warning: the previous installation folder was left in place because it contains a link or junction, or could not be checked: ' + PreviousInstallDir);
          end
          else
          begin
            if not DelTree(PreviousInstallDir, True, True, True) then
            begin
              Result := 'GeoDa could not remove the previous installation folder. Make sure no GeoDa process is running, then run Setup again.';
              Exit;
            end;
            Log('Removed the previous installation folder: ' + PreviousInstallDir);
          end;
        end;
        if not SameDir then
        begin
          if not ValidateDestination(Dir) then
          begin
            Result := DestinationErrorMessage(Dir);
            Exit;
          end;
        end;
      end;
      // When SameDir is true the old tree is gone; Inno recreates the folder
      // with the ACL inherited from its validated parent.
    end;
  end
  else
  begin
    if not ValidateDestination(Dir) then
    begin
      Result := DestinationErrorMessage(Dir);
      Exit;
    end;
  end;

  // Inno ignores the result of [InstallDelete], so remove the previous
  // application files here and check the result. Only the recorded previous
  // GeoDa folder is cleaned; never a folder the user merely chose.
  if ShouldCleanOldInstall then
  begin
    if DirExists(Dir) then
    begin
      if not DelTree(Dir, True, True, True) then
      begin
        Result := 'GeoDa could not remove the files of the previous installation. Make sure no GeoDa process is running, then run Setup again.';
        Exit;
      end;
      Log('Removed the previous installation files from: ' + Dir);
    end;
  end;

  // Run the redistributable from the elevating user's {tmp} (not writable by
  // other local users), not from a destination that may not have passed the
  // local-NTFS ACL check.
  if VCRedistNeedsInstall then
    ExtractTemporaryFile('VC_redist.x64.exe');
end;

function GetUninstallParameters: string;
var
  UninstallParams: string;
  i: Integer;
  HasSilentMode: Boolean;
  HasSuppressMsgBox: Boolean;
begin
  UninstallParams := '';
  HasSilentMode := False;
  HasSuppressMsgBox := False;

  // Check all parameters for silent mode and suppress message box flags
  for i := 1 to ParamCount do
  begin
    if ParamStr(i) = '/VERYSILENT' then
    begin
      UninstallParams := '/VERYSILENT';
      HasSilentMode := True;
    end
    else if ParamStr(i) = '/SILENT' then
    begin
      if not HasSilentMode then
      begin
        UninstallParams := '/SILENT';
        HasSilentMode := True;
      end;
    end
    else if ParamStr(i) = '/SUPPRESSMSGBOXES' then
    begin
      HasSuppressMsgBox := True;
    end;
  end;

  // If no silent mode was found, default to /SILENT for interactive mode
  if not HasSilentMode then
  begin
    UninstallParams := '/SILENT';
  end;

  // Add /SUPPRESSMSGBOXES if it was found
  if HasSuppressMsgBox then
  begin
    UninstallParams := UninstallParams + ' /SUPPRESSMSGBOXES';
  end;

  Result := UninstallParams;
end;

function UninstallExistingGeoDa(ExePath: String): Boolean;
var
  iResultCode: Integer;
  UninstallParams: String;
begin
  Result := False;
  if ExePath = '' then
    Exit;
  UninstallParams := GetUninstallParameters();
  if Exec(ExePath, UninstallParams, '', SW_HIDE, ewWaitUntilTerminated, iResultCode) then
  begin
    Result := True;
    // Wait a moment for uninstall to complete
    Sleep(2000);
  end;
end;

function InitializeSetup: Boolean;
var
  V: Integer;
  UninstallAttempted: Boolean;
  ExePath: String;
  SecureDir: String;
begin
  Result := True; // in case when no previous version is found
  UninstallAttempted := False;
  SkipOldUninstaller := False;
  PreviousInstallDir := GetExistingInstallDir;

  // Decide whether the previous uninstaller may run *before* changing
  // anything. An uninstaller that a standard user could have replaced must
  // never be executed with this installer's privileges.
  ExePath := '';
  if IsGeoDaInstalled then
  begin
    ExePath := FindTrustedUninstaller;
    if ExePath <> '' then
    begin
      // Use the folder of the uninstaller that will actually run, so a
      // GeoDa_is1 registration cannot make us delete the GeoDa_is2 folder.
      PreviousInstallDir := GetParentDir(ExePath);
      PreviousUninstaller := ExePath;
    end
    else
    begin
      SkipOldUninstaller := True;
      // Forget the marker only when the uninstaller was actually evaluated
      // and found unsafe, and only when the marker names the folder that was
      // checked. An inconclusive check (PowerShell blocked, non-NTFS) must
      // leave the marker alone so a later upgrade can still trust it.
      if RegQueryStringValue(HKLM, 'Software\GeoDaCenter\GeoDa', 'SecureAppDir', SecureDir) then
      begin
        if ((OldUnsafeFolder1 <> '') and
            (CompareText(NormalizeDir(SecureDir), NormalizeDir(OldUnsafeFolder1)) = 0)) or
           ((OldUnsafeFolder2 <> '') and
            (CompareText(NormalizeDir(SecureDir), NormalizeDir(OldUnsafeFolder2)) = 0)) then
          RegDeleteValue(HKLM, 'Software\GeoDaCenter\GeoDa', 'SecureAppDir');
      end;
      if PreviousInstallDir = '' then
        Log('Warning: a previous GeoDa registration was found outside the standard installation folder and will be left in place.');
    end;
  end;

  if IsGeoDaInstalled then
  begin
    if ExePath = '' then
    begin
      // No uninstaller can safely run with this installer's privileges.
      Log('The existing GeoDa uninstaller cannot be verified as trustworthy; skipping the automatic uninstall and installing over it.');
      if not WizardSilent() then
        MsgBox('For security, GeoDa will remove the previous installation folder and reinstall it instead of running the old uninstaller.', mbInformation, MB_OK);
    end
    else if WizardSilent() then
    begin
      // In silent mode, automatically uninstall existing version
      UninstallAttempted := True;
      if UninstallExistingGeoDa(ExePath) then
      begin
        // Check if uninstall was successful
        if IsGeoDaInstalled then
        begin
          // In silent mode, continue anyway to avoid blocking
          Log('Warning: Automatic uninstall may not have completed successfully, but continuing with installation in silent mode.');
        end;
      end
      else
      begin
        // In silent mode, continue anyway to avoid blocking
        Log('Warning: Failed to automatically uninstall existing version, but continuing with installation in silent mode.');
      end;
    end
    else
    begin
      // Interactive mode - show message box
      V := MsgBox('An existing version of GeoDa was detected. Would you like to automatically uninstall it before installing the new version?' + #13#10 + #13#10 +
                  'Click Yes to automatically uninstall the existing version.' + #13#10 +
                  'Click No to cancel the installation.', mbInformation, MB_YESNO);
      if V = IDYES then
      begin
        UninstallAttempted := True;
        if UninstallExistingGeoDa(ExePath) then
        begin
          // Check if uninstall was successful
          if IsGeoDaInstalled then
          begin
            V := MsgBox('The automatic uninstall may not have completed successfully. Would you like to continue with the installation anyway?' + #13#10 + #13#10 +
                        'Note: This may cause conflicts with the existing installation.', mbConfirmation, MB_YESNO);
            if V = IDNO then
              Result := False;
          end;
        end
        else
        begin
          V := MsgBox('Failed to automatically uninstall the existing version. Would you like to continue with the installation anyway?' + #13#10 + #13#10 +
                      'Note: This may cause conflicts with the existing installation.', mbConfirmation, MB_YESNO);
          if V = IDNO then
            Result := False;
        end;
      end
      else
        Result := False; //when older version present and user chose not to uninstall
    end;
  end;
end;

// Record the folder only after a successful install of this (fixed) installer,
// and only when the uninstaller, its log and the shipped code it will run pass
// the checks. Future upgrades use it to decide whether the previous uninstaller
// may be executed; a standard user cannot create this HKLM value.
procedure CurStepChanged(CurStep: TSetupStep);
var
  Dir, Uninstaller, GeoDaExe, Solver: String;
  Ok, Trusted: Boolean;
begin
  if CurStep = ssPostInstall then
  begin
    Dir := ExpandConstant('{app}');
    Uninstaller := ExpandConstant('{uninstallexe}');
    GeoDaExe := JoinDir(Dir, 'GeoDa.exe');
    Solver := JoinDir(JoinDir(Dir, 'spreg_engine'), 'solver\solve.py');
    Ok := UninstallerIsTrusted(Uninstaller, Trusted);
    if Ok and Trusted and FileIsTrusted(GeoDaExe) and FileIsTrusted(Solver) then
    begin
      if RegWriteStringValue(HKLM, 'Software\GeoDaCenter\GeoDa',
                             'SecureAppDir', Dir) then
        Log('Recorded secure installation folder: ' + Dir)
      else
        Log('Warning: could not record the secure installation folder; future upgrades will install over this version instead of running its uninstaller.');
    end
    else
      Log('Warning: the installed uninstaller did not pass the permission check; future upgrades will install over this version instead of running its uninstaller.');
  end;
end;

// Do not leave the secure-install marker behind after an uninstall: a later
// legacy install at the same path must not inherit this folder's trust.
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  SecureDir: String;
begin
  if CurUninstallStep = usPostUninstall then
    if RegQueryStringValue(HKLM, 'Software\GeoDaCenter\GeoDa',
                           'SecureAppDir', SecureDir) and
       (CompareText(NormalizeDir(SecureDir),
                    NormalizeDir(ExpandConstant('{app}'))) = 0) then
      RegDeleteValue(HKLM, 'Software\GeoDaCenter\GeoDa', 'SecureAppDir');
end;

var
  Button: TNewButton;
  ComboBox: TNewComboBox;
  CustomPage: TWizardPage;     
  langCode: string;

procedure ComboBoxChange(Sender: TObject);
begin
  case ComboBox.ItemIndex of
    0:
    begin
      langCode := '58';
    end;
    1:
    begin
      langCode := '45';   // chinese
    end;
    2:
    begin
      langCode := '179';  // spanish
    end;
    3:
    begin
      langCode := '159';  // russian
    end;
    4:
    begin
      langCode := '153';  // Portuguese
    end;
    5:
    begin
      langCode := '79';  // French
    end;
  end;
end;

procedure InitializeWizard;
var
  DescLabel: TLabel;
begin
  CustomPage := CreateCustomPage(wpSelectDir, 'Language Selection', 'Please select a language for GeoDa');

  DescLabel := TLabel.Create(WizardForm);
  DescLabel.Parent := CustomPage.Surface;
  DescLabel.Left := 0;
  DescLabel.Top := 0;
  DescLabel.Caption := '';

  ComboBox := TNewComboBox.Create(WizardForm);
  ComboBox.Parent := CustomPage.Surface;
  ComboBox.Left := 0;
  ComboBox.Top := DescLabel.Top + DescLabel.Height + 6;  
  ComboBox.Width := 220;
  ComboBox.Style := csDropDownList;
  ComboBox.Items.Add('English');
  ComboBox.Items.Add('Chinese (Simplified)');
  ComboBox.Items.Add('Spanish');
  ComboBox.Items.Add('Russian');
  ComboBox.Items.Add('Portuguese');
  ComboBox.Items.Add('French');
  ComboBox.ItemIndex := 0;
  ComboBox.OnChange := @ComboBoxChange;
  langCode := '58';
end;

function getLangCode(Param: String): String;
begin
  Result :=  langCode;
end;

[INI]
Filename: "{app}\lang\config.ini"; Section: "Translation"; Key: "Language"; String: {code:getLangCode|{app}}

[Run]
Filename: {tmp}\VC_redist.x64.exe; StatusMsg: Installing Visual C++ Redistributable for Visual Studio 2019 (14.28.29913.0)...; Check: VCRedistNeedsInstall

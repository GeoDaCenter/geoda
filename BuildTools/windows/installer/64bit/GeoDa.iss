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
Source: "..\..\Release\GeoDa.exe"; DestDir: "{app}"; DestName: "GeoDa.exe"; Check: IsX64; Flags: ignoreversion
Source: "..\..\..\CommonDistFiles\GeoDa.ico"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\copyright.txt"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\GPLv3.txt"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\cache.sqlite"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\geoda_prefs.sqlite"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\geoda_prefs.json"; DestDir: "{app}"
Source: "..\..\..\CommonDistFiles\web_plugins\*"; DestDir: "{app}\web_plugins"; Flags: recursesubdirs
Source: "..\..\..\CommonDistFiles\proj\*"; DestDir: "{app}\proj"; Flags: recursesubdirs

Source: "VC_redist.x64.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\temp\OpenCL\sdk\bin\x64\OpenCL.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\temp\wxWidgets\lib\vc_x64_dll\wxmsw314u_vc_custom.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\temp\wxWidgets\lib\vc_x64_dll\wxmsw314u_gl_vc_custom.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\expat.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\freexl.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\gdal302.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\geos.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\geos_c.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\iconv.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\libcrypto-1_1-x64.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\libcurl.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\libmysql.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\libpq.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\libssl-1_1-x64.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\libxml2.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\openjp2.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\proj.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\proj_6_1.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\spatialite.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\sqlite3.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\xerces-c_3_2.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\zlib1.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\gdal\plugins\ogr_OCI.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\gdal\plugins-optional\ogr_PG.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\gdal\plugins-optional\ogr_MSSQLSpatial.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\libraries\bin\gdal\plugins-external\ogr_FileGDB.dll"; DestDir: "{app}"; Flags: ignoreversion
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
  LegacyRepairFailed: Boolean;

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

function GetExistingUninstaller: String;
begin
  Result := GetMachineUninstallString('GeoDa_is1');
  if Result = '' then
    Result := GetMachineUninstallString('GeoDa_is2');
end;

function NormalizeDir(Dir: String): String;
begin
  Result := Dir;
  while (Length(Result) > 3) and (Copy(Result, Length(Result), 1) = '\') do
    Result := Copy(Result, 1, Length(Result) - 1);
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

function GetExistingInstallDir: String;
var
  ExePath: String;
begin
  ExePath := GetExistingUninstaller;
  if ExePath <> '' then
    Result := GetParentDir(ExePath)
  else
    Result := '';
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

// Runs the ACL/owner check for Path in PowerShell. Returns True when the check
// completed, storing in Unsafe whether anything other than SYSTEM,
// Administrators, TrustedInstaller and the current user may write, delete,
// change permissions or take ownership. When CheckParent is True the parent
// folder is checked as well.
function CheckAcl(Path: String; CheckParent: Boolean; var Unsafe: Boolean): Boolean;
var
  ScriptFile, Script, Params, ParentFlag: String;
  ResultCode: Integer;
begin
  Result := False;
  Unsafe := True;
  if (Path = '') or ((not FileExists(Path)) and (not DirExists(Path))) then
    Exit;
  ScriptFile := ExpandConstant('{tmp}\geoda-acl-check.ps1');
  Script :=
    'param([string]$Path, [string]$CheckParent)' + #13#10 +
    '$ErrorActionPreference = ''Stop''' + #13#10 +
    '$Trusted = @(''S-1-5-18'', ''S-1-5-32-544'', ''S-1-3-0'', ''S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464'')' + #13#10 +
    '$Unsafe = [int][System.Security.AccessControl.FileSystemRights]::Write -bor [int][System.Security.AccessControl.FileSystemRights]::Delete -bor [int][System.Security.AccessControl.FileSystemRights]::DeleteSubdirectoriesAndFiles -bor [int][System.Security.AccessControl.FileSystemRights]::ChangePermissions -bor [int][System.Security.AccessControl.FileSystemRights]::TakeOwnership' + #13#10 +
    '$Me = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value' + #13#10 +
    '$Targets = @()' + #13#10 +
    'if (Test-Path -LiteralPath $Path) { $Targets += $Path }' + #13#10 +
    'if ($CheckParent -eq ''1'') {' + #13#10 +
    '    $Parent = [System.IO.Path]::GetDirectoryName($Path)' + #13#10 +
    '    if (($Parent -ne $null) -and ($Parent -ne '''') -and (Test-Path -LiteralPath $Parent)) { $Targets += $Parent }' + #13#10 +
    '}' + #13#10 +
    'if ($Targets.Count -eq 0) { exit 1 }' + #13#10 +
    '$Bad = 0' + #13#10 +
    'foreach ($Target in $Targets) {' + #13#10 +
    '    $Acl = Get-Acl -LiteralPath $Target' + #13#10 +
    '    if ($null -eq $Acl) { exit 1 }' + #13#10 +
    '    $Owner = $null' + #13#10 +
    '    try { $Owner = $Acl.GetOwner([System.Security.Principal.SecurityIdentifier]).Value } catch { }' + #13#10 +
    '    if (($Trusted -notcontains $Owner) -and ($Owner -ne $Me)) { $Bad++ }' + #13#10 +
    '    foreach ($Ace in $Acl.Access) {' + #13#10 +
    '        $Sid = $null' + #13#10 +
    '        try { $Sid = $Ace.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { }' + #13#10 +
    '        if (($Ace.AccessControlType -eq [System.Security.AccessControl.AccessControlType]::Allow) -and' + #13#10 +
    '            ((([int]($Ace.FileSystemRights)) -band $Unsafe) -ne 0) -and' + #13#10 +
    '            ($Trusted -notcontains $Sid)) { $Bad++ }' + #13#10 +
    '    }' + #13#10 +
    '}' + #13#10 +
    'if ($Bad -gt 0) { exit 10 }' + #13#10 +
    'exit 0';
  if not SaveStringToFile(ScriptFile, Script, False) then
  begin
    Log('Could not write the ACL check script; assuming the folder is not trustworthy.');
    Exit;
  end;
  if CheckParent then
    ParentFlag := '1'
  else
    ParentFlag := '0';
  Params := '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + ScriptFile + '" "' + Path + '" "' + ParentFlag + '"';
  if Exec(ExpandConstant('{sysnative}\WindowsPowerShell\v1.0\powershell.exe'),
          Params, '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
  begin
    if ResultCode = 0 then
    begin
      Result := True;
      Unsafe := False;
    end
    else if ResultCode = 10 then
    begin
      Result := True;
      Unsafe := True;
    end
    else
      Log('ACL check on ' + Path + ' returned exit code ' + IntToStr(ResultCode) + '; assuming it is not trustworthy.');
  end
  else
    Log('Could not run PowerShell to check the ACL of ' + Path + '; assuming it is not trustworthy.');
  DeleteFile(ScriptFile);
end;

// Decides whether the previous version's uninstaller may be executed with this
// installer's elevated privileges. It must be an Inno Setup uninstaller
// (unins*.exe), it must exist, and neither it nor its folder may grant write,
// delete, ACL-changing or ownership-changing rights to anything except SYSTEM,
// Administrators, TrustedInstaller or CREATOR OWNER; the owner must be one of
// those or the user running this installer. Returns True when the check
// completed, storing the answer in Trusted. A False return means the check is
// inconclusive; callers must fail safe.
function UninstallerIsTrusted(ExePath: String; var Trusted: Boolean): Boolean;
var
  Name: String;
  Ok, Unsafe: Boolean;
begin
  Result := False;
  Trusted := False;
  if ExePath = '' then
    Exit;
  Name := ExtractFileName(ExePath);
  if (CompareText(Copy(Name, 1, 5), 'unins') <> 0) or
     (CompareText(ExtractFileExt(Name), '.exe') <> 0) then
  begin
    Log('The registered uninstaller is not an Inno Setup uninstaller: ' + ExePath);
    Exit;
  end;
  if not FileExists(ExePath) then
  begin
    Log('The registered uninstaller does not exist: ' + ExePath);
    Exit;
  end;
  Ok := CheckAcl(ExePath, True, Unsafe);
  if Ok then
  begin
    Result := True;
    Trusted := not Unsafe;
  end;
end;

// True when Everyone still has a write grant on Dir.
function EveryoneHasWriteAccess(Dir: String; var Present: Boolean): Boolean;
var
  ScriptFile, Script, Params: String;
  ResultCode: Integer;
begin
  Result := False;
  Present := True;
  if (Dir = '') or (not DirExists(Dir)) then
    Exit;
  ScriptFile := ExpandConstant('{tmp}\geoda-everyone-check.ps1');
  Script :=
    'param([string]$Path)' + #13#10 +
    '$ErrorActionPreference = ''Stop''' + #13#10 +
    '$Acl = Get-Acl -LiteralPath $Path' + #13#10 +
    'if ($null -eq $Acl) { exit 1 }' + #13#10 +
    '$Bad = @($Acl.Access | Where-Object {' + #13#10 +
    '    $Sid = $null' + #13#10 +
    '    try { $Sid = $_.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { }' + #13#10 +
    '    ($Sid -eq ''S-1-1-0'') -and ($_.AccessControlType -eq [System.Security.AccessControl.AccessControlType]::Allow) -and ((([int]($_.FileSystemRights)) -band 278) -ne 0)' + #13#10 +
    '})' + #13#10 +
    'if ($Bad.Count -gt 0) { exit 10 }' + #13#10 +
    'exit 0';
  if not SaveStringToFile(ScriptFile, Script, False) then
    Exit;
  Params := '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + ScriptFile + '" "' + Dir + '"';
  if Exec(ExpandConstant('{sysnative}\WindowsPowerShell\v1.0\powershell.exe'),
          Params, '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
  begin
    if ResultCode = 0 then
    begin
      Result := True;
      Present := False;
    end
    else if ResultCode = 10 then
    begin
      Result := True;
      Present := True;
    end
    else
      Log('Everyone-permission check on ' + Dir + ' returned exit code ' + IntToStr(ResultCode) + '; assuming it could not be checked.');
  end
  else
    Log('Could not run PowerShell to check Everyone permissions on ' + Dir);
  DeleteFile(ScriptFile);
end;

// Removes any Everyone grant from Dir. Returns False only when icacls could
// not be started; the caller verifies the result.
function RemoveEveryoneAce(Dir: String): Boolean;
var
  ResultCode: Integer;
begin
  Result := True;
  if (Dir = '') or (not DirExists(Dir)) then
    Exit;
  if Exec(ExpandConstant('{sysnative}\icacls.exe'),
          '"' + Dir + '" /remove:g *S-1-1-0 /C /Q',
          '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
    Log('Removed legacy Everyone permissions from ' + Dir + ' (icacls exit code ' + IntToStr(ResultCode) + ')')
  else
  begin
    Log('Could not run icacls on ' + Dir);
    Result := False;
  end;
end;

// Repairs the legacy Everyone grant and restores trusted ownership. Returns
// False when a legacy grant could not be removed or the folder still fails the
// ACL/owner check.
function RepairLegacyAcls(Dir: String): Boolean;
var
  Ok, Present, Unsafe: Boolean;
  ResultCode: Integer;
begin
  Result := True;
  if Dir = '' then
    Exit;
  if not DirExists(Dir) then
    Exit;
  Ok := EveryoneHasWriteAccess(Dir, Present);
  if not Ok then
  begin
    Log('Could not determine whether ' + Dir + ' has a legacy Everyone grant.');
    Result := False;
    Exit;
  end;
  if not Present then
    Exit;
  if not RemoveEveryoneAce(Dir) then
  begin
    Result := False;
    Exit;
  end;
  RemoveEveryoneAce(JoinDir(Dir, 'basemap_cache'));
  RemoveEveryoneAce(JoinDir(Dir, 'lang'));
  RemoveEveryoneAce(JoinDir(Dir, 'proj'));
  // The grant let a standard user take ownership; without this they could
  // restore write access to the executables.
  if Exec(ExpandConstant('{sysnative}\icacls.exe'),
          '"' + Dir + '" /setowner *S-1-5-32-544 /T /C /Q',
          '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
    Log('Restored Administrators ownership on ' + Dir + ' (icacls exit code ' + IntToStr(ResultCode) + ')')
  else
  begin
    Log('Could not restore trusted ownership on ' + Dir);
    Result := False;
    Exit;
  end;
  Ok := CheckAcl(Dir, False, Unsafe);
  if (not Ok) or Unsafe then
  begin
    Log('The legacy permissions on ' + Dir + ' could not be repaired.');
    Result := False;
  end;
end;

// Returns the previous version's uninstaller path only when it comes from the
// machine-wide registration, that folder was recorded by a fixed installer,
// and the file/folder ACL and owner pass the check. Returns '' otherwise.
function FindTrustedUninstaller: String;
var
  Candidate: String;
  Ok, Trusted: Boolean;
begin
  Result := '';
  Candidate := GetMachineUninstallString('GeoDa_is1');
  if Candidate <> '' then
  begin
    Ok := UninstallerIsTrusted(Candidate, Trusted);
    if Ok and Trusted and IsSecureInstallDir(GetParentDir(Candidate)) then
    begin
      Result := Candidate;
      Exit;
    end;
  end;
  Candidate := GetMachineUninstallString('GeoDa_is2');
  if Candidate <> '' then
  begin
    Ok := UninstallerIsTrusted(Candidate, Trusted);
    if Ok and Trusted and IsSecureInstallDir(GetParentDir(Candidate)) then
      Result := Candidate;
  end;
end;

procedure DeleteOldUninstallerFiles;
var
  ExePath: String;
begin
  ExePath := PreviousUninstaller;
  if ExePath = '' then
    Exit;
  // Inno appends to an existing uninstall log by default; never reuse a log
  // that a standard user could have edited.
  DeleteFile(ChangeFileExt(ExePath, '.dat'));
  DeleteFile(ChangeFileExt(ExePath, '.msg'));
  DeleteFile(ExePath);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Dir: String;
begin
  Result := '';
  if SkipOldUninstaller then
    DeleteOldUninstallerFiles;
  if LegacyRepairFailed then
  begin
    Result := 'GeoDa could not repair the permissions of the previous installation folder. Run Setup again as an administrator, or remove that folder manually.';
    Exit;
  end;
  Dir := ExpandConstant('{app}');
  if SkipOldUninstaller or
     (CompareText(NormalizeDir(Dir), NormalizeDir(PreviousInstallDir)) <> 0) then
    if not RepairLegacyAcls(Dir) then
      Result := 'GeoDa could not repair the permissions of the installation folder. Choose a different folder, or repair its ownership and remove any Everyone full-control entry, then run Setup again.';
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
begin
  Result := True; // in case when no previous version is found
  UninstallAttempted := False;
  SkipOldUninstaller := False;
  LegacyRepairFailed := False;
  PreviousInstallDir := GetExistingInstallDir;
  PreviousUninstaller := GetExistingUninstaller;

  // Decide whether the previous uninstaller may run *before* changing any ACL:
  // repairing a writable folder first would make a tampered file look safe.
  ExePath := '';
  if IsGeoDaInstalled then
  begin
    ExePath := FindTrustedUninstaller;
    if ExePath = '' then
    begin
      SkipOldUninstaller := True;
      // Persistently forget the marker, so a cancelled run cannot make the
      // next attempt trust this uninstaller.
      RegDeleteValue(HKLM, 'Software\GeoDaCenter\GeoDa', 'SecureAppDir');
    end;
  end;

  // {app} is not available yet in this event function (the wizard has not
  // been created); only the previous installation folder is repaired here.
  // The destination is handled in PrepareToInstall.
  if SkipOldUninstaller or (not IsGeoDaInstalled) then
    LegacyRepairFailed := not RepairLegacyAcls(PreviousInstallDir);

  if IsGeoDaInstalled then
  begin
    if ExePath = '' then
    begin
      // No uninstaller can safely run with this installer's privileges.
      Log('The existing GeoDa uninstaller cannot be verified as trustworthy; skipping the automatic uninstall and installing over it.');
      if not WizardSilent() then
        MsgBox('For security, GeoDa will repair legacy folder permissions and install over the existing version instead of running the old uninstaller.', mbInformation, MB_OK);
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

// Record the folder only after a successful install of this (fixed) installer
// and only if the uninstaller it produced passes the same check. Future
// upgrades use it to decide whether the previous uninstaller may be executed;
// a standard user cannot create this HKLM value.
procedure CurStepChanged(CurStep: TSetupStep);
var
  Dir, Uninstaller: String;
  Ok, Trusted: Boolean;
begin
  if CurStep = ssPostInstall then
  begin
    Dir := ExpandConstant('{app}');
    Uninstaller := ExpandConstant('{uninstallexe}');
    Ok := UninstallerIsTrusted(Uninstaller, Trusted);
    if Ok and Trusted then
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
Filename: {app}\VC_redist.x64.exe; StatusMsg: Installing Visual C++ Redistributable for Visual Studio 2019 (14.28.29913.0)...; Check: VCRedistNeedsInstall

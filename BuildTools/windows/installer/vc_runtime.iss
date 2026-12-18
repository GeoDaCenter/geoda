// The VC runtime registry value may have a leading 'v'. An old installation
// must not suppress the runtime shipped with this build.
function VCRedistNeedsInstall: Boolean;
var
  Key, VersionText: String;
  Installed: Cardinal;
  CurrentVersion, RequiredVersion: Int64;
begin
  Result := True;
  Key := 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\{#RuntimeArch}';
  if not RegQueryDWordValue(HKLM32, Key, 'Installed', Installed) then Exit;
  if Installed <> 1 then Exit;
  if not RegQueryStringValue(HKLM32, Key, 'Version', VersionText) then Exit;
  if Lowercase(Copy(VersionText, 1, 1)) = 'v' then Delete(VersionText, 1, 1);
  if not StrToVersion(VersionText, CurrentVersion) then Exit;
  if not StrToVersion('{#RedistVersion}', RequiredVersion) then Exit;
  Result := ComparePackedVersion(CurrentVersion, RequiredVersion) < 0;
end;

// The runtime installer otherwise prompts even during unattended setup.
function RuntimeParameters(Param: String): String;
begin
  if WizardSilent then
    Result := '/install /quiet /norestart'
  else
    Result := '';
end;

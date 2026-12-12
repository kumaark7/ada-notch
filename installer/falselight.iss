; Modified for FalseLight. See NOTICE for upstream attribution.
; FalseLight installer (Inno Setup 6)
; Build: iscc installer\falselight.iss   (expects dist\FalseLight.exe to exist)
; Version comes from the FALSELIGHT_VERSION environment variable.

#define AppVersion GetEnv("FALSELIGHT_VERSION")
#if AppVersion == ""
  #undef AppVersion
  #error Set FALSELIGHT_VERSION to the Cargo package version.
#endif

#define AppName "FalseLight"
#define AppExe "FalseLight.exe"
#define AppUrl "https://github.com/kumaark7/ada-notch"

[Setup]
; Fixed GUID - never change it, upgrades and uninstall rely on it.
AppId={{5E069D6F-02A2-4B89-AD14-719207C770A7}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=FalseLight contributors
AppPublisherURL={#AppUrl}
AppSupportURL={#AppUrl}
AppUpdatesURL={#AppUrl}/releases
VersionInfoVersion={#AppVersion}
DefaultDirName={localappdata}\Programs\FalseLight
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
UsePreviousGroup=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.18362
OutputDir=..\dist
OutputBaseFilename=FalseLight-Setup-{#AppVersion}
SetupIconFile=..\assets\icon\falselight.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
LicenseFile=..\LICENSE
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
CloseApplications=no
AppMutex=Local\FalseLight.SingleInstance
DisableDirPage=yes
UsePreviousAppDir=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "turkish"; MessagesFile: "compiler:Languages\Turkish.isl"

[Tasks]
Name: "startup"; Description: "Start {#AppName} when I sign in to Windows"; GroupDescription: "Startup:"
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\dist\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion

Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\NOTICE"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"; AppUserModelID: "FalseLight.Notch"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; AppUserModelID: "FalseLight.Notch"; Tasks: desktopicon

[Registry]
; Autostart entry (removed on uninstall)
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "FalseLight"; ValueData: """{app}\{#AppExe}"""; Flags: uninsdeletevalue; Tasks: startup
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: none; ValueName: "FalseLight"; Flags: deletevalue uninsdeletevalue; Tasks: not startup

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent


[Code]
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  ExpectedDir, AppDir, FileName: String;
  Item: TFindRec;
begin
  ExpectedDir := ExpandConstant('{localappdata}\Programs\FalseLight');
  AppDir := ExpandConstant('{app}');
  Result := 'FalseLight requires its own install directory: ' + ExpectedDir;
  if CompareText(AppDir, ExpectedDir) <> 0 then
    Exit;
  if FindFirst(AppDir, Item) then
  begin
    try
      if (Item.Attributes and $400) <> 0 then
        Exit;
    finally
      FindClose(Item);
    end;
  end;
  FileName := AddBackslash(AppDir) + '{#AppExe}';
  if FindFirst(FileName, Item) then
  begin
    try
      if (Item.Attributes and $400) <> 0 then
        Exit;
    finally
      FindClose(Item);
    end;
  end;
  Result := '';
end;

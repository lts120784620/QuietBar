[Setup]
AppId=QuietBar.Desktop
AppName=QuietBar
AppVersion=1.1.0
AppPublisher=QuietBar contributors
AppPublisherURL=https://github.com/lts120784620/QuietBar
DefaultDirName={localappdata}\Programs\QuietBar
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.18362
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\QuietBar.exe
SetupIconFile=QuietBar.ico
WizardStyle=modern
OutputDir=..\dist
OutputBaseFilename=QuietBar-1.1.0-Windows-x64
Compression=lzma2
SolidCompression=yes
[Files]
Source: "..\.build\win\QuietBar.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
[Icons]
Name: "{userprograms}\QuietBar"; Filename: "{app}\QuietBar.exe"
[Run]
Filename: "{app}\QuietBar.exe"; Description: "Launch QuietBar"; Flags: postinstall nowait skipifsilent
[Registry]
Root: HKCU; Subkey: "Software\QuietBar"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: none; ValueName: "QuietBar"; Flags: uninsdeletevalue

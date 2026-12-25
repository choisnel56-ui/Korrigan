[Setup]
AppName=Korrigan
AppVersion=1.1.0
AppPublisher=Régis Choisnel
DefaultDirName={autopf}\Korrigan
DefaultGroupName=Korrigan
PrivilegesRequired=lowest
OutputDir=dist
OutputBaseFilename=Korrigan-Setup-1.1.0
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "fr"; MessagesFile: "compiler:Languages\French.isl"

[Files]
Source: "Korrigan.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Tasks]
Name: "bureau"; Description: "Créer un raccourci sur le Bureau"

[Icons]
Name: "{group}\Korrigan"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ""{app}\Korrigan.ps1"""
Name: "{autodesktop}\Korrigan"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ""{app}\Korrigan.ps1"""; Tasks: bureau
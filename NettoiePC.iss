[Setup]
AppName=NettoiePC
AppVersion=1.0.0
AppPublisher=Régis Choisnel
DefaultDirName={autopf}\NettoiePC
DefaultGroupName=NettoiePC
PrivilegesRequired=lowest
OutputDir=dist
OutputBaseFilename=NettoiePC-Setup-1.0.0
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "fr"; MessagesFile: "compiler:Languages\French.isl"

[Files]
Source: "NettoiePC.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Tasks]
Name: "bureau"; Description: "Créer un raccourci sur le Bureau"

[Icons]
Name: "{group}\NettoiePC"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ""{app}\NettoiePC.ps1"""
Name: "{autodesktop}\NettoiePC"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ""{app}\NettoiePC.ps1"""; Tasks: bureau
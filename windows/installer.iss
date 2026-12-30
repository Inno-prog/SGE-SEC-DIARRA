#define MyAppName "SGE SecDiarra"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "Cabinet SecDiarra"
#define MyAppExeName "sge_secdiarra.exe"
#define MyAppId "A1B2C3D4-E5F6-7890-ABCD-EF1234567890"

[Setup]
AppId={#MyAppId}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
OutputDir=..\build\windows\installer
OutputBaseFilename=SGE_SecDiarra_Setup
Compression=lzma2/ultra64
SolidCompression=yes
PrivilegesRequired=admin
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern
UninstallDisplayIcon={app}\app\sge_secdiarra.exe
MinVersion=10.0.17763

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Dirs]
Name: "{app}\app"
Name: "{app}\backend"
Name: "{app}\database"
Name: "{app}\database\data"
Name: "{app}\logs"

[Files]
; Flutter app
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}\app"; Flags: ignoreversion recursesubdirs createallsubdirs

; Backend source
Source: "..\backend\src\*"; DestDir: "{app}\backend\src"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\backend\prisma\*"; DestDir: "{app}\backend\prisma"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\backend\package.json"; DestDir: "{app}\backend"; Flags: ignoreversion
Source: "..\backend\.env.production"; DestDir: "{app}\backend"; DestName: ".env"; Flags: ignoreversion onlyifdoesntexist

; PostgreSQL portable (downloaded during CI build)
Source: "..\build\windows\database\*"; DestDir: "{app}\database"; Flags: ignoreversion recursesubdirs createallsubdirs

; Scripts
Source: "..\windows\scripts\start-backend.bat"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\windows\scripts\install-services.bat"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\windows\scripts\uninstall-services.bat"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\app\{#MyAppExeName}"; WorkingDir: "{app}\app"
Name: "{group}\Désinstaller {#MyAppName}"; Filename: "{uninstallexe}"
Name: "{commondesktop}\{#MyAppName}"; Filename: "{app}\app\{#MyAppExeName}"; WorkingDir: "{app}\app"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Créer une icône sur le bureau"; GroupDescription: "Icônes supplémentaires"

[Run]
; Install Node.js dependencies
Filename: "cmd.exe"; Parameters: "/c cd ""{app}\backend"" && npm install --production --no-audit --no-fund"; \
  StatusMsg: "Installation des dépendances backend..."; Flags: runhidden waituntilterminated

; Install services (PostgreSQL + backend)
Filename: "{app}\install-services.bat"; \
  StatusMsg: "Configuration des services Windows..."; Flags: runhidden waituntilterminated

; Run Prisma migrations after services are up
Filename: "cmd.exe"; Parameters: "/c cd ""{app}\backend"" && npx prisma migrate deploy"; \
  StatusMsg: "Initialisation de la base de données..."; Flags: runhidden waituntilterminated

; Seed default admin user
Filename: "cmd.exe"; Parameters: "/c cd ""{app}\backend"" && node prisma/seed.js"; \
  StatusMsg: "Création de l'administrateur par défaut..."; Flags: runhidden waituntilterminated

; Launch app
Filename: "{app}\app\{#MyAppExeName}"; Description: "Lancer {#MyAppName}"; \
  Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{app}\uninstall-services.bat"; Flags: runhidden waituntilterminated

[UninstallDelete]
Type: filesandordirs; Name: "{app}\logs"
Type: filesandordirs; Name: "{app}\database\data"

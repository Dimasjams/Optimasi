; Optimasi - skrip installer Inno Setup 6
; Build: build-installer.bat  (atau: ISCC.exe Optimasi.iss)

#define NamaApp     "Optimasi"
#define VersiApp    "1.0.0.0"
#define PenerbitApp "Dimasjams"
#define SitusApp    "https://github.com/Dimasjams/Optimasi"

[Setup]
AppId={{8E4C7A61-2F3D-4B18-9C55-7A0D1E6B4F92}
AppName={#NamaApp}
AppVersion={#VersiApp}
AppVerName={#NamaApp} {#VersiApp}
AppPublisher={#PenerbitApp}
AppPublisherURL={#SitusApp}
AppSupportURL={#SitusApp}/issues
AppUpdatesURL={#SitusApp}/releases
VersionInfoVersion={#VersiApp}
VersionInfoProductVersion={#VersiApp}
VersionInfoCompany={#PenerbitApp}
VersionInfoDescription=Installer {#NamaApp} {#VersiApp}
VersionInfoCopyright=Copyright (c) 2026 {#PenerbitApp}

; Dipasang per-user agar skrip bisa menulis log dan setelan di folder sendiri
; tanpa Administrator. Pengguna tetap bisa memilih pemasangan untuk semua user.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
DefaultDirName={autopf}\{#NamaApp}
DefaultGroupName={#NamaApp}
DisableProgramGroupPage=yes
AllowNoIcons=yes
LicenseFile=..\LICENSE
InfoBeforeFile=installer-sebelum.txt

OutputDir=dist
OutputBaseFilename={#NamaApp}-Setup-v{#VersiApp}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName={#NamaApp} {#VersiApp}
ArchitecturesAllowed=x64compatible
MinVersion=10.0.22000

[Languages]
Name: "id"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Buat ikon di Desktop"; GroupDescription: "Pintasan tambahan:"; Flags: unchecked
Name: "netspeedstart"; Description: "Jalankan NetSpeed setiap Windows mulai"; GroupDescription: "Pintasan tambahan:"; Flags: unchecked

[Files]
Source: "optimasi-menu.bat";              DestDir: "{app}"; Flags: ignoreversion
Source: "..\*.bat";                       DestDir: "{app}"; Flags: ignoreversion
Source: "..\*.ps1";                       DestDir: "{app}"; Flags: ignoreversion
Source: "..\netspeed-setelan.contoh.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md";                   DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE";                     DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#NamaApp}";                   Filename: "{app}\optimasi-menu.bat";    WorkingDir: "{app}"; Comment: "Menu skrip optimasi Windows 11"
Name: "{group}\NetSpeed di taskbar";          Filename: "{app}\netspeed-jalankan.bat"; WorkingDir: "{app}"; Comment: "Penunjuk kecepatan unduh/unggah"
Name: "{group}\Proxy untuk DaVinci Resolve";  Filename: "{app}\proxy-resolve.bat";     WorkingDir: "{app}"; Comment: "Seret folder footage ke jendelanya"
Name: "{group}\Baca README";                  Filename: "{app}\README.md"
Name: "{autodesktop}\{#NamaApp}";             Filename: "{app}\optimasi-menu.bat";    WorkingDir: "{app}"; Tasks: desktopicon
Name: "{userstartup}\NetSpeed";               Filename: "{app}\netspeed-jalankan.bat"; WorkingDir: "{app}"; Tasks: netspeedstart

[Run]
Filename: "{app}\optimasi-menu.bat"; Description: "Buka menu {#NamaApp} sekarang"; Flags: nowait postinstall skipifsilent unchecked
Filename: "{app}\README.md";         Description: "Baca README"; Flags: nowait postinstall skipifsilent shellexec unchecked

[UninstallDelete]
; Dibuat saat skrip dijalankan, bukan oleh installer
Type: files; Name: "{app}\log-perubahan.txt"
Type: files; Name: "{app}\netspeed-setelan.txt"
Type: files; Name: "{app}\netspeed-posisi.txt"
Type: filesandordirs; Name: "{app}\hosts-cadangan"

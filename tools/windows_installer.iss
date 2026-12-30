; مثبّت ويندوز لتطبيق «الشريعة في حياتك» (Inno Setup 6)
#ifndef AppVersion
  #define AppVersion "1.0"
#endif
#ifndef SrcDir
  #define SrcDir "..\build\windows\x64\runner\Release"
#endif

[Setup]
AppId={{6B1C2E7A-5F3D-4C9A-9E1B-3A7D0C5F8E21}
AppName=الشريعة في حياتك
AppVersion={#AppVersion}
AppPublisher=جمال حجاج
DefaultDirName={autopf}\Sharia fi Hayatik
DefaultGroupName=الشريعة في حياتك
DisableProgramGroupPage=yes
OutputDir=..\dist
OutputBaseFilename=sharia-fi-hayatik-windows-setup
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\sharia_fi_hayatik.exe
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog

[Languages]
; ملف العربية غير رسمي في Inno Setup: يُنزَّل في البناء بجانب هذا الملف، وإلا فالإنجليزية
#if FileExists(AddBackslash(SourcePath) + "Arabic.isl")
Name: "arabic"; MessagesFile: "Arabic.isl"
#else
Name: "english"; MessagesFile: "compiler:Default.isl"
#endif

[Tasks]
Name: "desktopicon"; Description: "أيقونة على سطح المكتب"; GroupDescription: "اختصارات:"

[Files]
Source: "{#SrcDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\الشريعة في حياتك"; Filename: "{app}\sharia_fi_hayatik.exe"
Name: "{autodesktop}\الشريعة في حياتك"; Filename: "{app}\sharia_fi_hayatik.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\sharia_fi_hayatik.exe"; Description: "تشغيل التطبيق الآن"; Flags: nowait postinstall skipifsilent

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

; أهم رسائل المثبّت بالعربية ومن اليمين لليسار
[LangOptions]
RightToLeft=yes

[Messages]
SetupAppTitle=تثبيت
SetupWindowTitle=تثبيت - %1
ButtonBack=< &السابق
ButtonNext=&التالي >
ButtonInstall=&تثبيت
ButtonOK=موافق
ButtonCancel=إلغاء
ButtonYes=&نعم
ButtonNo=&لا
ButtonFinish=&إنهاء
ButtonBrowse=&استعراض...
WelcomeLabel1=مرحباً بك في تثبيت [name]
WelcomeLabel2=سيُثبَّت [name/ver] على جهازك.%n%nاضغط «التالي» للمتابعة.
WizardSelectDir=مكان التثبيت
SelectDirDesc=أين يُثبَّت [name]؟
SelectDirLabel3=سيُثبَّت [name] في المجلد التالي.
SelectDirBrowseLabel=اضغط «التالي» للمتابعة، أو «استعراض» لاختيار مجلد آخر.
WizardSelectTasks=خيارات إضافية
SelectTasksDesc=ما الذي يُضاف أيضاً؟
SelectTasksLabel2=اختر ما تريد، ثم اضغط «التالي».
WizardReady=جاهز للتثبيت
ReadyLabel1=التثبيت جاهز لوضع [name] على جهازك.
ReadyLabel2a=اضغط «تثبيت» للبدء.
WizardInstalling=جارٍ التثبيت
InstallingLabel=انتظر قليلاً حتى يُثبَّت [name] على جهازك.
FinishedHeadingLabel=اكتمل تثبيت [name]
FinishedLabelNoIcons=ثُبّت [name] على جهازك.
FinishedLabel=ثُبّت [name] على جهازك، ويُفتح من أيقونته.
ClickFinish=اضغط «إنهاء» لإغلاق التثبيت.
ExitSetupTitle=إلغاء التثبيت
ExitSetupMessage=لم يكتمل التثبيت. هل تريد الخروج؟

[Tasks]
Name: "desktopicon"; Description: "أيقونة على سطح المكتب"; GroupDescription: "اختصارات:"
; أمر المالك (٢ يناير ٢٠٢٧): الأذان على الكمبيوتر — يعمل التطبيق مع بدء ويندوز فيرفع الأذان في وقته
Name: "startup"; Description: "تشغيل التطبيق مع بدء ويندوز ليُرفع الأذان في وقته"; GroupDescription: "الأذان:"

[Files]
Source: "{#SrcDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\الشريعة في حياتك"; Filename: "{app}\sharia_fi_hayatik.exe"
Name: "{autodesktop}\الشريعة في حياتك"; Filename: "{app}\sharia_fi_hayatik.exe"; Tasks: desktopicon
Name: "{userstartup}\الشريعة في حياتك"; Filename: "{app}\sharia_fi_hayatik.exe"; Tasks: startup

[Run]
Filename: "{app}\sharia_fi_hayatik.exe"; Description: "تشغيل التطبيق الآن"; Flags: nowait postinstall skipifsilent

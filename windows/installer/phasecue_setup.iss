; PhaseCue Windows Setup Installer Script (Inno Setup 6+)
; Produces a standalone single-file Windows installer:
;   build\windows\installer\PhaseCue-Setup-<Version>.exe
;
; Build commands:
;   ISCC.exe /DAppVersion=<version> windows\installer\phasecue_setup.iss
;   Optional Authenticode signing (configure SignTool in Inno Setup IDE or CLI):
;     ISCC.exe /DAppVersion=<version> /DSignToolName=signtool /SSignToolName="signtool.exe sign /fd SHA256 /tr http://timestamp.digicert.com /td SHA256 /f $qpath\to\cert.pfx$q $f" windows\installer\phasecue_setup.iss
;
; Features:
;   - Per-user (no admin required) OR All-users (Program Files) install mode dialog
;   - Custom install folder / storage location picker (DisableDirPage=no)
;   - Start Menu folder customization & Desktop Shortcut checkbox task
;   - phasecue:// custom URI protocol handler (scoped cleanly per-user/all-users)
;   - App-local Microsoft VC++ CRT DLL bundling (works on clean Windows 10/11 PCs)
;   - Clean Uninstall entry in Windows Settings -> Installed Apps

#ifndef AppVersion
  #define AppVersion "1.1.0"
#endif

#ifndef ReleaseDir
  #define ReleaseDir "..\..\build\windows\x64\runner\Release"
#endif

#ifndef DefaultVcCrtDir
  #define DefaultVcCrtDir "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Redist\MSVC\14.52.37025\x64\Microsoft.VC145.CRT"
#endif

[Setup]
AppId={{B48C8D2A-7F13-4B21-A9D0-5C8F3D2A19E0}
AppName=PhaseCue
AppVersion={#AppVersion}
AppVerName=PhaseCue {#AppVersion}
AppPublisher=InvisusNova
AppComments=Your Offline Exam Companion - Track, Plan, Prepare, Get Alerted
DefaultDirName={autopf}\PhaseCue
DefaultGroupName=PhaseCue
DisableWelcomePage=no
DisableDirPage=no
DisableProgramGroupPage=no
DisableReadyPage=no
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
AllowNoIcons=yes
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\phasecue.exe
UninstallDisplayName=PhaseCue
OutputDir=..\..\build\windows\installer
OutputBaseFilename=PhaseCue-Setup-{#AppVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
WizardImageFile=branding\wizard_sidebar_light.png
WizardImageBackColor=white
WizardSmallImageFile=branding\wizard_small_light.png
WizardSmallImageBackColor=white
CloseApplications=yes
RestartApplications=yes
#ifdef SignToolName
SignTool={#SignToolName}
SignedUninstaller=yes
#endif

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: checkedonce

[Files]
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
#ifdef VcCrtDir
  #if FileExists(VcCrtDir + "\vcruntime140.dll")
Source: "{#VcCrtDir}\*.dll"; DestDir: "{app}"; Flags: ignoreversion
  #endif
#elif FileExists(DefaultVcCrtDir + "\vcruntime140.dll")
Source: "{#DefaultVcCrtDir}\*.dll"; DestDir: "{app}"; Flags: ignoreversion
#endif

[Registry]
Root: HKA; Subkey: "Software\Classes\phasecue"; ValueType: string; ValueName: ""; ValueData: "URL:PhaseCue Protocol"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\phasecue"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\phasecue\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\phasecue.exe,0"
Root: HKA; Subkey: "Software\Classes\phasecue\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\phasecue.exe"" ""%1"""

[Icons]
Name: "{group}\PhaseCue"; Filename: "{app}\phasecue.exe"; IconFilename: "{app}\phasecue.exe"; AppUserModelID: "com.phasecue.PhaseCue"
Name: "{group}\{cm:UninstallProgram,PhaseCue}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\PhaseCue"; Filename: "{app}\phasecue.exe"; IconFilename: "{app}\phasecue.exe"; AppUserModelID: "com.phasecue.PhaseCue"; Tasks: desktopicon

[Run]
Filename: "{app}\phasecue.exe"; Description: "{cm:LaunchProgram,PhaseCue}"; Flags: nowait postinstall skipifsilent

[Code]
const
  HWND_TOPMOST   = -1;
  HWND_NOTOPMOST = -2;
  SWP_NOSIZE     = $0001;
  SWP_NOMOVE     = $0002;
  SWP_SHOWWINDOW = $0040;

var
  FocusTimerID: Longword;
  FocusAttempts: Integer;

function SetForegroundWindow(hWnd: HWND): BOOL;
  external 'SetForegroundWindow@user32.dll stdcall';
function BringWindowToTop(hWnd: HWND): BOOL;
  external 'BringWindowToTop@user32.dll stdcall';
function ShowWindow(hWnd: HWND; nCmdShow: Integer): BOOL;
  external 'ShowWindow@user32.dll stdcall';
function SetWindowPos(hWnd: HWND; hWndInsertAfter: Longint; X, Y, cx, cy: Integer; uFlags: Longword): BOOL;
  external 'SetWindowPos@user32.dll stdcall';
function GetForegroundWindow(): HWND;
  external 'GetForegroundWindow@user32.dll stdcall';
function GetWindowThreadProcessId(hWnd: HWND; lpdwProcessId: Longword): Longword;
  external 'GetWindowThreadProcessId@user32.dll stdcall';
function GetCurrentThreadId(): Longword;
  external 'GetCurrentThreadId@kernel32.dll stdcall';
function AttachThreadInput(idAttach, idAttachTo: Longword; fAttach: BOOL): BOOL;
  external 'AttachThreadInput@user32.dll stdcall';
function SetTimer(hWnd, nIDEvent, uElapse, lpTimerFunc: Longword): Longword;
  external 'SetTimer@user32.dll stdcall';
function KillTimer(hWnd, nIDEvent: Longword): BOOL;
  external 'KillTimer@user32.dll stdcall';

procedure RaiseWindowToFront(TargetWnd: HWND);
var
  fgWnd: HWND;
  fgThread, curThread: Longword;
begin
  if WizardSilent or (TargetWnd = 0) then
    Exit;
  fgWnd := GetForegroundWindow();
  curThread := GetCurrentThreadId();
  if fgWnd <> 0 then
    fgThread := GetWindowThreadProcessId(fgWnd, 0)
  else
    fgThread := 0;
  if (fgThread <> 0) and (fgThread <> curThread) then
    AttachThreadInput(fgThread, curThread, True);
  ShowWindow(TargetWnd, SW_SHOWNORMAL);
  SetWindowPos(TargetWnd, HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or SWP_SHOWWINDOW);
  SetWindowPos(TargetWnd, HWND_NOTOPMOST, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or SWP_SHOWWINDOW);
  BringWindowToTop(TargetWnd);
  SetForegroundWindow(TargetWnd);
  if (fgThread <> 0) and (fgThread <> curThread) then
    AttachThreadInput(fgThread, curThread, False);
end;

procedure FocusTimerProc(Arg1, Arg2, Arg3, Arg4: Longword);
begin
  Inc(FocusAttempts);
  if (WizardForm <> nil) and WizardForm.Visible then begin
    if FocusTimerID <> 0 then begin
      KillTimer(0, FocusTimerID);
      FocusTimerID := 0;
    end;
    RaiseWindowToFront(WizardForm.Handle);
  end else if FocusAttempts >= 25 then begin
    if FocusTimerID <> 0 then begin
      KillTimer(0, FocusTimerID);
      FocusTimerID := 0;
    end;
  end;
end;

procedure InitializeWizard();
begin
  if not WizardSilent then begin
    FocusAttempts := 0;
    FocusTimerID := SetTimer(0, 0, 80, CreateCallback(@FocusTimerProc));
  end;
end;

procedure DeinitializeSetup();
begin
  if FocusTimerID <> 0 then begin
    KillTimer(0, FocusTimerID);
    FocusTimerID := 0;
  end;
end;

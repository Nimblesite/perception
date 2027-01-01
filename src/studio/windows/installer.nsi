; [DAW-WINDOWS-INSTALL] The Windows installer of Perception Studio, for the user who runs it: no administrator needed.
; makensis -DVERSION=1.2.3 -DAPP=<folder with the app> -DOUT=<setup.exe> installer.nsi
Unicode true
!include MUI2.nsh
!define NAME "Perception Studio"
!define ENTRY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${NAME}"

Name "${NAME}"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\${NAME}"
RequestExecutionLevel user
SetCompressor /SOLID lzma
VIProductVersion "${VERSION}.0"
VIAddVersionKey ProductName "${NAME}"
VIAddVersionKey FileDescription "${NAME} installer"
VIAddVersionKey CompanyName "Nimblesite Pty Ltd"
VIAddVersionKey LegalCopyright "Nimblesite Pty Ltd"
VIAddVersionKey FileVersion "${VERSION}"
VIAddVersionKey ProductVersion "${VERSION}"

!define MUI_ICON "${APP}\Perception Studio.ico"
!define MUI_UNICON "${APP}\Perception Studio.ico"
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_FUNCTION openStudio
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

; A song watcher or saver outlives the window, and Windows neither replaces nor deletes the daw.exe it runs from. The file
; stays held for a moment after the process ends.
!macro stopDaw
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM "daw.exe"'
  Pop $0
  Sleep 1000
!macroend

Function openStudio
  ExecShell "open" "$SMPROGRAMS\${NAME}.lnk"
FunctionEnd

Section
  !insertmacro stopDaw
  SetOutPath "$INSTDIR"
  File /r "${APP}\*"
  ; Minimized: the launcher's console never covers the screen.
  CreateShortcut "$SMPROGRAMS\${NAME}.lnk" "$INSTDIR\launch.cmd" "" "$INSTDIR\Perception Studio.ico" 0 SW_SHOWMINIMIZED
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "${ENTRY}" DisplayName "${NAME}"
  WriteRegStr HKCU "${ENTRY}" DisplayVersion "${VERSION}"
  WriteRegStr HKCU "${ENTRY}" Publisher "Nimblesite Pty Ltd"
  WriteRegStr HKCU "${ENTRY}" DisplayIcon "$INSTDIR\Perception Studio.ico"
  WriteRegStr HKCU "${ENTRY}" UninstallString '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${ENTRY}" NoModify 1
  WriteRegDWORD HKCU "${ENTRY}" NoRepair 1
SectionEnd

; Only what was installed goes: the folder may hold files that are not ours, and the user's songs live elsewhere.
Section Uninstall
  !insertmacro stopDaw
  !include "${LIST}"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${NAME}.lnk"
  DeleteRegKey HKCU "${ENTRY}"
SectionEnd

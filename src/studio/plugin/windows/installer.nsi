; [STUDIO-VST] [RELEASE-INSTALLERS] The Windows installer of Perception Modular: it puts the VST3 in the folder every DAW looks in, which
; only an administrator may write to.
; makensis -DVERSION=1.2.3 -DPLUGIN=<Perception Modular.vst3> -DLIST=<uninstall.nsh> -DICON=<icon.ico> -DOUT=<setup.exe> installer.nsi
Unicode true
!include MUI2.nsh
!include x64.nsh
!define NAME "Perception Modular"
!define BUNDLE "$COMMONFILES64\VST3\${NAME}.vst3"
!define ENTRY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${NAME}"

Name "${NAME}"
OutFile "${OUT}"
InstallDir "$PROGRAMFILES64\${NAME}"
RequestExecutionLevel admin
SetCompressor /SOLID lzma
VIProductVersion "${VERSION}.0"
VIAddVersionKey ProductName "${NAME}"
VIAddVersionKey FileDescription "${NAME} VST3 installer"
VIAddVersionKey CompanyName "Nimblesite Pty Ltd"
VIAddVersionKey LegalCopyright "Nimblesite Pty Ltd"
VIAddVersionKey FileVersion "${VERSION}"
VIAddVersionKey ProductVersion "${VERSION}"

!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_FINISHPAGE_TEXT "Open your DAW and scan for plug-ins: ${NAME} is an instrument."
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section
  SetRegView 64
  SetOutPath "${BUNDLE}"
  ; A DAW that has the plug-in open holds its file. Say so, and never leave half an update that looks whole.
  ClearErrors
  File /r "${PLUGIN}\*"
  IfErrors 0 +3
    SetErrorLevel 2
    Abort "Close every DAW that uses ${NAME}, then run this again."
  SetOutPath "$INSTDIR"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKLM "${ENTRY}" DisplayName "${NAME} (VST3)"
  WriteRegStr HKLM "${ENTRY}" DisplayVersion "${VERSION}"
  WriteRegStr HKLM "${ENTRY}" Publisher "Nimblesite Pty Ltd"
  WriteRegStr HKLM "${ENTRY}" UninstallString '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKLM "${ENTRY}" NoModify 1
  WriteRegDWORD HKLM "${ENTRY}" NoRepair 1
SectionEnd

; Only what was installed goes.
Section Uninstall
  SetRegView 64
  !include "${LIST}"
  RMDir "${BUNDLE}"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKLM "${ENTRY}"
SectionEnd

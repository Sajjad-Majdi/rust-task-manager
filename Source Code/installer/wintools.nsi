; Installer for Rust Task Manager: per-user, no admin, Start menu shortcut, uninstaller.
; OLDEXE / OLDNAME: the 0.1.0 names (Win Tools ...). An upgrade removes that copy; files still in use go at the next restart.
; "Set as default" is NOT done here: it stays a button inside the app that the user clicks.
; Built by tools\release.ps1, which passes: APPID, APPNAME, EXE, CLI, ICON, VERSION, STAGE, OUTFILE.
Unicode true
SetCompressor /SOLID lzma
SetCompressorDictSize 32
RequestExecutionLevel user

!include "MUI2.nsh"

!ifndef VERSION
  !error "VERSION not defined"
!endif

Name "${APPNAME}"
Caption "${APPNAME} ${VERSION} Setup"
BrandingText "${APPNAME} ${VERSION}"
OutFile "${OUTFILE}"
InstallDir "$LOCALAPPDATA\Programs\${APPNAME}"
; an update (silent, from the app itself) goes where the app was installed before
InstallDirRegKey HKCU "Software\${APPID}" "InstallDir"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "${APPNAME}"
VIAddVersionKey "FileDescription" "${APPNAME} installer"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "CompanyName" "Sajjad"
VIAddVersionKey "LegalCopyright" "Sajjad"

!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\${EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Start ${APPNAME}"
; never offer "Reboot now": a file still in use (the old .exe of a running copy) is deleted at the next restart by
; itself. With reboot support the finish page chose "Reboot now" and one click on Finish restarted the PC (a user
; ran the setup a second time by mistake, 2026-12-04).
!define MUI_FINISHPAGE_NOREBOOTSUPPORT

!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

!include "FileFunc.nsh"
; The same version already installed and the setup opened by hand (a double-click by mistake): open the app
; instead of installing again. Silent runs (the app's updater, scripts) always install.
Function .onInit
  IfSilent init_done
  ReadRegStr $R0 HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}" "DisplayVersion"
  StrCmp $R0 "${VERSION}" 0 init_done
  ReadRegStr $R1 HKCU "Software\${APPID}" "InstallDir"
  StrCmp $R1 "" init_done
  IfFileExists "$R1\${EXE}" 0 init_done
  ; the same number but another program file (a build made again): install it
  !ifdef EXESIZE
    ClearErrors
    FileOpen $R2 "$R1\${EXE}" r
    IfErrors init_done
    FileSeek $R2 0 END $R3
    FileClose $R2
    StrCmp $R3 "${EXESIZE}" 0 init_done
  !endif
  Exec '"$R1\${EXE}"'
  Abort
  init_done:
FunctionEnd

; /RUN (given by the app's own updater with /S): start the app again when the files are in place. The short wait
; lets the old window finish closing first, so the new one does not hand over to it.
Function .onInstSuccess
  ${GetParameters} $R0
  ClearErrors
  ${GetOptions} $R0 "/RUN" $R1
  IfErrors run_done
  Sleep 1500
  Exec '"$INSTDIR\${EXE}"'
  run_done:
FunctionEnd

!define UNINST "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}"

Section "${APPNAME}"
  ReadRegStr $R0 HKCU "Software\${APPID}" "InstallDir"
  SetOutPath "$INSTDIR"
  ; an older copy may be open: a running exe cannot be overwritten, but it can be renamed. Move it aside so the new
  ; files always land; the old copies are deleted now if free, else at the next restart.
  Delete "$INSTDIR\${EXE}.old"
  Delete "$INSTDIR\${CLI}.old"
  IfFileExists "$INSTDIR\${EXE}" 0 +2
  Rename "$INSTDIR\${EXE}" "$INSTDIR\${EXE}.old"
  IfFileExists "$INSTDIR\${CLI}" 0 +2
  Rename "$INSTDIR\${CLI}" "$INSTDIR\${CLI}.old"
  SetOverwrite on
  File "${STAGE}\${EXE}"
  File "${STAGE}\${CLI}"
  Delete /REBOOTOK "$INSTDIR\${EXE}.old"
  Delete /REBOOTOK "$INSTDIR\${CLI}.old"
  File "${STAGE}\LICENSES.txt"
  SetOverwrite on
  WriteUninstaller "$INSTDIR\uninstall.exe"

  CreateShortcut "$SMPROGRAMS\${APPNAME}.lnk" "$INSTDIR\${EXE}" "" "$INSTDIR\${EXE}" 0
  WriteRegStr HKCU "Software\${APPID}" "InstallDir" "$INSTDIR"

  WriteRegStr HKCU "${UNINST}" "DisplayName" "${APPNAME}"
  WriteRegStr HKCU "${UNINST}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNINST}" "Publisher" "Sajjad"
  WriteRegStr HKCU "${UNINST}" "DisplayIcon" "$INSTDIR\${EXE}"
  WriteRegStr HKCU "${UNINST}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKCU "${UNINST}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegStr HKCU "${UNINST}" "InstallLocation" "$INSTDIR"
  WriteRegDWORD HKCU "${UNINST}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST}" "NoRepair" 1

!ifdef OLDEXE
  ; 0.1.0 used another exe name and folder: remove that copy (an open window is left alone; in-use files go on restart)
  Delete "$SMPROGRAMS\${OLDNAME}.lnk"
  Delete /REBOOTOK "$INSTDIR\${OLDEXE}"
  StrCmp $R0 "" old_done
  StrCmp $R0 $INSTDIR old_done
  Delete /REBOOTOK "$R0\${OLDEXE}"
  Delete /REBOOTOK "$R0\${CLI}"
  Delete /REBOOTOK "$R0\LICENSES.txt"
  Delete /REBOOTOK "$R0\uninstall.exe"
  RMDir /REBOOTOK "$R0"
  old_done:
!endif
SectionEnd

Section "Uninstall"
  ; ask the open window to quit through its own CLI (no taskkill by name)
  nsExec::Exec '"$INSTDIR\${CLI}" gui quit'
  Sleep 400
  ; "Set as default" wrote a machine-wide key: when it is ours, the app's own helper removes it and the copy in
  ; Program Files (one UAC question; after a No the uninstall goes on and the key stays)
  SetRegView 64
  ReadRegStr $R0 HKLM "SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\taskmgr.exe" "Debugger"
  SetRegView 32
  StrCmp $R0 '"$PROGRAMFILES64\Rust Task Manager\${EXE}"' ours
  StrCmp $R0 '"$INSTDIR\${EXE}"' ours
  StrCmp $R0 '"$INSTDIR\wintask.exe"' ours not_ours
  ours:
  ExecShellWait "runas" "$INSTDIR\${EXE}" "--restore-default" SW_HIDE
  not_ours:
  Delete "$INSTDIR\${EXE}"
  Delete "$INSTDIR\${CLI}"
  Delete "$INSTDIR\${EXE}.old"
  Delete "$INSTDIR\${CLI}.old"
  Delete "$INSTDIR\LICENSES.txt"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${APPNAME}.lnk"
  DeleteRegKey HKCU "Software\${APPID}"
  DeleteRegKey HKCU "${UNINST}"
  ; settings and downloaded AI models in %LOCALAPPDATA%\WinTools are kept (shared by both apps)
SectionEnd

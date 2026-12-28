Unicode true
RequestExecutionLevel user
ManifestDPIAware true
SetCompressor lzma
CRCCheck force
!include "MUI2.nsh"
!include "x64.nsh"
!include "FileFunc.nsh"
!define CLI "Software\Microsoft\Windows\CurrentVersion\Uninstall\XtalRefinePortable31"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\XtalRefineOlex32"
!define PS "$WINDIR\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
!ifdef PATCH
OutFile "../XtalRefine-GPU-3.3.2-Update-x64.exe"
!define KIND Update
!else
OutFile "../XtalRefine-GPU-3.3.2-Setup-x64.exe"
!define KIND Full
!endif
Name "XtalRefine GPU 3.3.2"
BrandingText "XtalRefine   /   Windows x64"
VIProductVersion "3.3.2.0"
VIAddVersionKey "ProductName" "XtalRefine GPU"
VIAddVersionKey "FileDescription" "XtalRefine GPU 3.3.2 ${KIND}"
VIAddVersionKey "FileVersion" "3.3.2"
VIAddVersionKey "LegalCopyright" "XtalRefine contributors | Academic Software License v1.0 / MIT"
Var Params
Var Engine
Var HostDir
Var Result
Var Quiet
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "SimpChinese"
LangString UnFail ${LANG_ENGLISH} "Close Olex2. Remove XtalRefine for Olex2 before removing the engine."
LangString UnFail ${LANG_SIMPCHINESE} "请关闭 Olex2。卸载引擎前，请先卸载 XtalRefine for Olex2 插件。"
Function .onInit
 ${IfNot} ${IsNativeAMD64}
  MessageBox MB_OK "Windows x64 required." /SD IDOK
  Abort
 ${EndIf}
 StrCpy $Quiet 0
 IfSilent 0 +2
 StrCpy $Quiet 1
 SetSilent silent
FunctionEnd
Section
 InitPluginsDir
 SetOutPath "$PLUGINSDIR"
 File "gpu.ps1"
 File "wizard.ps1"
 File "deploy.ps1"
 File "detect.ps1"
 File "discover.ps1"
 File "libraries.ps1"
 File "hardware.ps1"
 File "rebuild.ps1"
 File "prefix.bin"
 File "suffix.bin"
 File "README.md"
 File "SHA256SUMS"
 File "XtrProbe.exe"
 WriteUninstaller "$PLUGINSDIR\Uninstall.exe"
 SetOutPath "$PLUGINSDIR\bridge"
 File "bridge\*.ps1"
 File "bridge\load_olex2.py"
 File "bridge\LICENSE.txt"
 SetOutPath "$PLUGINSDIR\bridge\olex2"
 File "bridge\olex2\*.py"
 SetOutPath "$PLUGINSDIR"
 !ifndef PATCH
 SetCompress off
 File "../engine.zip"
 !endif
 ${GetParameters} $Params
 ${GetOptions} $Params "/ENGINE=" $Engine
 ${GetOptions} $Params "/OLEX=" $HostDir
 StrCpy $Result 1
 ClearErrors
 ExecWait '"${PS}" -STA -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "$PLUGINSDIR\wizard.ps1" -Kind ${KIND} -Quiet $Quiet -Root "$Engine" -Olex "$HostDir"' $Result
 IfErrors 0 +2
 MessageBox MB_ICONSTOP "Windows PowerShell could not start." /SD IDOK
 SetErrorLevel $Result
SectionEnd
!macro Clean
 Delete "$INSTDIR\manage.ps1"
 Delete "$INSTDIR\install_olex2.ps1"
 Delete "$INSTDIR\load_olex2.py"
 Delete "$INSTDIR\LICENSE.txt"
 !include "clean.nsh"
 RMDir "$INSTDIR\olex2\__pycache__"
 RMDir "$INSTDIR\olex2"
 RMDir "$INSTDIR"
!macroend
Section "Uninstall"
 SetRegView 64
 SetOutPath "$TEMP"
 ReadRegStr $0 HKCU "${KEY}" "InstallLocation"
 ReadRegStr $HostDir HKCU "${KEY}" "Olex2"
 ReadRegStr $1 HKCU "${CLI}" "InstallLocation"
 ${If} $0 == $INSTDIR
 ${AndIf} $HostDir != ""
  nsExec::ExecToLog /TIMEOUT=60000 '"${PS}" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$INSTDIR\manage.ps1" -Olex "$HostDir" -Remove'
  Pop $Result
  ${If} $Result != 0
   Goto bad
  ${EndIf}
  Delete "$INSTDIR\Uninstall.exe"
  !insertmacro Clean
  DeleteRegKey HKCU "${KEY}"
 ${ElseIf} $1 == $INSTDIR
  ${If} $0 == "$INSTDIR\OlexBridge32"
   Goto bad
  ${EndIf}
  !include "remove.nsh"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\XtalRefine GPU 3.3.2\XtalRefine CLI.lnk"
  RMDir "$SMPROGRAMS\XtalRefine GPU 3.3.2"
  DeleteRegKey HKCU "${CLI}"
 ${Else}
  Goto bad
 ${EndIf}
 SetErrorLevel 0
 Goto done
 bad:
 MessageBox MB_OK|MB_ICONSTOP "$(UnFail)" /SD IDOK
 SetErrorLevel 1
 Abort
 done:
SectionEnd

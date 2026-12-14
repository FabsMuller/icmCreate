; =============================================================================
; icmCreate - Windows 64-bit Installer (NSIS 3 / MUI2)
; Builds on Linux or Windows with: makensis packaging/windows/icmCreate.nsi
; =============================================================================

Unicode True
SetCompressor /SOLID lzma
ManifestDPIAware true

!define APP_NAME        "icmCreate"
!define APP_VERSION     "1.0.0"
!define APP_PUBLISHER   "FabsMuller"
!define APP_URL         "https://github.com/FabsMuller/icmCreate"
!define APP_UNINST_KEY  "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APP_NAME}"

Name "${APP_NAME} ${APP_VERSION}"
OutFile "../../dist/${APP_NAME}-${APP_VERSION}-win64-setup.exe"
InstallDir "$PROGRAMFILES64\${APP_NAME}"
InstallDirRegKey HKLM "${APP_UNINST_KEY}" "InstallLocation"
RequestExecutionLevel admin

; Version metadata embedded in the setup executable
VIProductVersion "${APP_VERSION}.0"
VIAddVersionKey "ProductName"     "${APP_NAME}"
VIAddVersionKey "CompanyName"     "${APP_PUBLISHER}"
VIAddVersionKey "FileDescription" "${APP_NAME} - ICM Workspace Generator Setup (64-bit)"
VIAddVersionKey "FileVersion"     "${APP_VERSION}.0"
VIAddVersionKey "ProductVersion"  "${APP_VERSION}"
VIAddVersionKey "LegalCopyright"  "Open Source (MIT-based)"

!include "MUI2.nsh"
!include "x64.nsh"
!include "FileFunc.nsh"

; -----------------------------------------------------------------------------
; Modern UI Configuration
; -----------------------------------------------------------------------------
!define MUI_ABORTWARNING
!define MUI_LANGDLL_ALLLANGUAGES
!define MUI_LANGDLL_REGISTRY_ROOT "HKLM"
!define MUI_LANGDLL_REGISTRY_KEY  "${APP_UNINST_KEY}"
!define MUI_LANGDLL_REGISTRY_VALUENAME "InstallerLanguage"

; Installer pages
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "../../LICENSE"
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

; Uninstaller pages
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_UNPAGE_FINISH

; Supported languages
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "PortugueseBR"

; -----------------------------------------------------------------------------
; Localized Strings
; -----------------------------------------------------------------------------
LangString MSG_NOT_64BIT ${LANG_ENGLISH} \
  "${APP_NAME} requires 64-bit Windows (x64). Installation will now exit."
LangString MSG_NOT_64BIT ${LANG_PORTUGUESEBR} \
  "${APP_NAME} requer Windows 64 bits (x64). A instalacao sera encerrada."

LangString SEC_EN_NAME ${LANG_ENGLISH}      "icmCreate (English Edition)"
LangString SEC_EN_NAME ${LANG_PORTUGUESEBR} "icmCreate (Edicao em Ingles)"
LangString SEC_EN_DESC ${LANG_ENGLISH} \
  "Installs icmCreateEN.exe (English UI and English ICM workspace templates)."
LangString SEC_EN_DESC ${LANG_PORTUGUESEBR} \
  "Instala o icmCreateEN.exe (interface e templates de workspace ICM em ingles)."

LangString SEC_PT_NAME ${LANG_ENGLISH}      "icmCreate (Portuguese Edition)"
LangString SEC_PT_NAME ${LANG_PORTUGUESEBR} "icmCreate (Edicao em Portugues)"
LangString SEC_PT_DESC ${LANG_ENGLISH} \
  "Installs icmCreatePt.exe (Portuguese UI and Portuguese ICM workspace templates)."
LangString SEC_PT_DESC ${LANG_PORTUGUESEBR} \
  "Instala o icmCreatePt.exe (interface e templates de workspace ICM em portugues)."

LangString SEC_STARTMENU_NAME ${LANG_ENGLISH}      "Start Menu Shortcuts"
LangString SEC_STARTMENU_NAME ${LANG_PORTUGUESEBR} "Atalhos no Menu Iniciar"
LangString SEC_STARTMENU_DESC ${LANG_ENGLISH} \
  "Creates Start Menu shortcuts for the installed editions and uninstaller."
LangString SEC_STARTMENU_DESC ${LANG_PORTUGUESEBR} \
  "Cria atalhos no Menu Iniciar para as edicoes instaladas e o desinstalador."

LangString SEC_DESKTOP_NAME ${LANG_ENGLISH}      "Desktop Shortcuts"
LangString SEC_DESKTOP_NAME ${LANG_PORTUGUESEBR} "Atalhos na Area de Trabalho"
LangString SEC_DESKTOP_DESC ${LANG_ENGLISH} \
  "Creates Desktop shortcuts for quick access."
LangString SEC_DESKTOP_DESC ${LANG_PORTUGUESEBR} \
  "Cria atalhos na Area de Trabalho para acesso rapido."

LangString SHORTCUT_UNINSTALL ${LANG_ENGLISH}      "Uninstall ${APP_NAME}"
LangString SHORTCUT_UNINSTALL ${LANG_PORTUGUESEBR} "Desinstalar ${APP_NAME}"

; -----------------------------------------------------------------------------
; Initialization
; -----------------------------------------------------------------------------
Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_OK|MB_ICONSTOP "$(MSG_NOT_64BIT)"
    Abort
  ${EndIf}
  SetRegView 64
  !insertmacro MUI_LANGDLL_DISPLAY
FunctionEnd

Function un.onInit
  SetRegView 64
  !insertmacro MUI_UNGETLANGUAGE
FunctionEnd

; -----------------------------------------------------------------------------
; Installation Sections
; -----------------------------------------------------------------------------
Section "-CoreDocs" SecCore
  SetOutPath "$INSTDIR"
  File "../../LICENSE"
  File "../../README.md"
SectionEnd

Section "$(SEC_EN_NAME)" SecEN
  SetOutPath "$INSTDIR"
  File "../../bin/icmCreateEN.exe"
SectionEnd

Section "$(SEC_PT_NAME)" SecPT
  SetOutPath "$INSTDIR"
  File "../../bin/icmCreatePt.exe"
SectionEnd

Section "$(SEC_STARTMENU_NAME)" SecStartMenu
  SetShellVarContext all
  CreateDirectory "$SMPROGRAMS\${APP_NAME}"
  IfFileExists "$INSTDIR\icmCreateEN.exe" 0 +2
    CreateShortcut "$SMPROGRAMS\${APP_NAME}\icmCreate (EN).lnk" "$INSTDIR\icmCreateEN.exe"
  IfFileExists "$INSTDIR\icmCreatePt.exe" 0 +2
    CreateShortcut "$SMPROGRAMS\${APP_NAME}\icmCreate (PT).lnk" "$INSTDIR\icmCreatePt.exe"
  CreateShortcut "$SMPROGRAMS\${APP_NAME}\$(SHORTCUT_UNINSTALL).lnk" "$INSTDIR\Uninstall.exe"
SectionEnd

Section /o "$(SEC_DESKTOP_NAME)" SecDesktop
  SetShellVarContext all
  IfFileExists "$INSTDIR\icmCreateEN.exe" 0 +2
    CreateShortcut "$DESKTOP\icmCreate (EN).lnk" "$INSTDIR\icmCreateEN.exe"
  IfFileExists "$INSTDIR\icmCreatePt.exe" 0 +2
    CreateShortcut "$DESKTOP\icmCreate (PT).lnk" "$INSTDIR\icmCreatePt.exe"
SectionEnd

Section "-WriteUninstallerAndRegistry" SecPost
  WriteUninstaller "$INSTDIR\Uninstall.exe"

  ; Compute installed size in KB for Add/Remove Programs
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  IntFmt $0 "0x%08X" $0

  WriteRegStr   HKLM "${APP_UNINST_KEY}" "DisplayName"          "${APP_NAME} ${APP_VERSION} (64-bit)"
  WriteRegStr   HKLM "${APP_UNINST_KEY}" "DisplayVersion"       "${APP_VERSION}"
  WriteRegStr   HKLM "${APP_UNINST_KEY}" "Publisher"            "${APP_PUBLISHER}"
  WriteRegStr   HKLM "${APP_UNINST_KEY}" "URLInfoAbout"         "${APP_URL}"
  WriteRegStr   HKLM "${APP_UNINST_KEY}" "InstallLocation"      "$INSTDIR"
  WriteRegStr   HKLM "${APP_UNINST_KEY}" "UninstallString"      '"$INSTDIR\Uninstall.exe"'
  WriteRegStr   HKLM "${APP_UNINST_KEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
  WriteRegDWORD HKLM "${APP_UNINST_KEY}" "NoModify"             1
  WriteRegDWORD HKLM "${APP_UNINST_KEY}" "NoRepair"             1
  WriteRegDWORD HKLM "${APP_UNINST_KEY}" "EstimatedSize"        "$0"
SectionEnd

; Assign descriptions to components
!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecEN}        $(SEC_EN_DESC)
  !insertmacro MUI_DESCRIPTION_TEXT ${SecPT}        $(SEC_PT_DESC)
  !insertmacro MUI_DESCRIPTION_TEXT ${SecStartMenu} $(SEC_STARTMENU_DESC)
  !insertmacro MUI_DESCRIPTION_TEXT ${SecDesktop}   $(SEC_DESKTOP_DESC)
!insertmacro MUI_FUNCTION_DESCRIPTION_END

; -----------------------------------------------------------------------------
; Uninstaller Section
; -----------------------------------------------------------------------------
Section "Uninstall"
  SetShellVarContext all

  ; Remove Start Menu shortcuts
  Delete "$SMPROGRAMS\${APP_NAME}\icmCreate (EN).lnk"
  Delete "$SMPROGRAMS\${APP_NAME}\icmCreate (PT).lnk"
  Delete "$SMPROGRAMS\${APP_NAME}\Uninstall ${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\${APP_NAME}\Desinstalar ${APP_NAME}.lnk"
  RMDir  "$SMPROGRAMS\${APP_NAME}"

  ; Remove Desktop shortcuts
  Delete "$DESKTOP\icmCreate (EN).lnk"
  Delete "$DESKTOP\icmCreate (PT).lnk"

  ; Remove installed files safely (never RMDir /r $INSTDIR)
  Delete "$INSTDIR\icmCreateEN.exe"
  Delete "$INSTDIR\icmCreatePt.exe"
  Delete "$INSTDIR\README.md"
  Delete "$INSTDIR\LICENSE"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir  "$INSTDIR"

  ; Remove registry entry
  DeleteRegKey HKLM "${APP_UNINST_KEY}"
SectionEnd

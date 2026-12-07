!macro customInit
  ReadRegStr $0 HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\vector_pose" "UninstallString"
  StrCmp $0 "" legacyDone
    MessageBox MB_OK|MB_ICONEXCLAMATION "Uninstall the previous Vector Pose from Windows Settings, then run this installer again. Your saved prefab files stay in their original locations." /SD IDOK
    SetErrorLevel 2
    Quit
  legacyDone:
!macroend

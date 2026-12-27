# Closes Start and the gamepad keyboard. Windows 11 opens them when a pad presses Guide or a face button on the
# desktop, and while they are open no other program gets anything from any pad. Windows starts them again itself.
Get-Process StartMenuExperienceHost, SearchHost, TextInputHost, GameBar -ErrorAction Ignore | Stop-Process -Force -ErrorAction Ignore
Start-Sleep 2

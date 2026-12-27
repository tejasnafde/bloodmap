# Tests the tray from outside, with a fake pad: windows, processes, virtual pads and the registry. It writes to
# the real "Start with Windows" value and restores nothing, so it is for a throwaway machine such as CI.
$ErrorActionPreference = 'Stop'
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class Win {
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindowW(string c, string t);
  [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr w, uint m, IntPtr a, IntPtr b);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr w);
}
'@
$exe = (Resolve-Path out\bloodmap.exe).Path
$fake = (Resolve-Path out\fakepad.exe).Path
$folder = "$PWD\tray profiles"
$script:failed = 0
function Check($name, $ok) { if ($ok) { "ok    $name" } else { "FAIL  $name"; $script:failed = 1 } }
function Wait-For($test, $seconds = 10) {
  $end = (Get-Date).AddSeconds($seconds)
  while ((Get-Date) -lt $end) { if (& $test) { return $true }; Start-Sleep -Milliseconds 200 }
  $false
}
function Find-Tray { [Win]::FindWindowW('STATIC', 'bloodmap tray') }
function Send($message, $w = 0) { [Win]::PostMessageW((Find-Tray), $message, [IntPtr]$w, [IntPtr]0) | Out-Null }
function Choose($id) { Send 0x111 $id }
function Count-Copies { @(Get-Process bloodmap -ErrorAction Ignore).Count }
function Count-Pads { @(Get-PnpDevice -PresentOnly -ErrorAction Ignore | Where-Object InstanceId -like 'USB\VID_045E&PID_028E\*').Count }
function Consoles-Of($id) { @(Get-CimInstance Win32_Process -Filter "ParentProcessId=$id" | Where-Object Name -in 'conhost.exe', 'OpenConsole.exe').Count }
function Save-Screen($file) {
  try {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
    $image = [Drawing.Bitmap]::new($b.Width, $b.Height)
    [Drawing.Graphics]::FromImage($image).CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size)
    $image.Save("$PWD\$file")
  } catch { "note  no screenshot: $_" }
}
function Measure-Tray($name) {
  $p = Get-Process bloodmap; $before = $p.TotalProcessorTime.TotalMilliseconds
  Start-Sleep 20
  $p.Refresh(); $used = $p.TotalProcessorTime.TotalMilliseconds - $before
  'tray, {0}: private {1:N2} MB, working set {2:N2} MB, threads {3}, processor {4:N1} ms in 20 s' -f $name, ($p.PrivateMemorySize64 / 1MB), ($p.WorkingSet64 / 1MB), $p.Threads.Count, $used
}
"Windows build $([Environment]::OSVersion.Version)"

& "$PSScriptRoot\close-gamepad-ui.ps1"

# Like a double click: through the shell, without arguments.
Start-Process $exe
Check 'a double click starts the tray' (Wait-For { (Find-Tray) -ne 0 })
Start-Sleep 2
$tray = Get-Process bloodmap
Check 'one process' ((Count-Copies) -eq 1)
Check 'it has no console and no visible window' ((Consoles-Of $tray.Id) -eq 0 -and $tray.MainWindowHandle -eq 0 -and -not [Win]::IsWindowVisible((Find-Tray)))
Start-Process $exe
Start-Sleep 3
Check 'a second start leaves the first one alone' ((Count-Copies) -eq 1 -and (Get-Process bloodmap).Id -eq $tray.Id)
& $exe stop
Check 'bloodmap stop ends the tray' ($tray.WaitForExit(5000))

# From a terminal: returns at once, and the tray runs on.
& $exe tray --profiles 'tray profiles'
Check 'started from a terminal' ($LASTEXITCODE -eq 0 -and (Wait-For { (Find-Tray) -ne 0 }))
$tray = Get-Process bloodmap
Measure-Tray 'no pad'

# Learning from the menu: the folder has no profile for this pad yet.
$pad = Start-Process $fake -ArgumentList 'teach' -PassThru -NoNewWindow
Start-Sleep 3
Check 'a pad without a profile is left alone' ((Count-Pads) -eq 0)
Choose 100
Check 'learning opens a second process' (Wait-For { (Count-Copies) -eq 2 })
Start-Sleep 1
$learn = Get-Process bloodmap | Where-Object Id -ne $tray.Id
if ($learn) { "consoles of the learn window: $(Consoles-Of $learn.Id)" }
Save-Screen 'tray-learn.png'
Check 'the learned profile is saved' (Wait-For { Test-Path "$folder\054C-05C4.profile" } 60)
Save-Screen 'tray-learned.png'
$pad.WaitForExit()
Check 'the learn window waits for Enter' ((Count-Copies) -eq 2)
if ($learn) { $learn.Kill() }
& "$PSScriptRoot\close-gamepad-ui.ps1"

$pad = Start-Process $fake -ArgumentList 'hold', '90' -PassThru -NoNewWindow
Check 'the learned pad becomes a virtual Xbox pad' (Wait-For { (Count-Pads) -eq 1 })
Measure-Tray 'idle pad'
Choose 1
Check 'Pause removes it' (Wait-For { (Count-Pads) -eq 0 })
Choose 1
Check 'Resume brings it back' (Wait-For { (Count-Pads) -eq 1 })
# These are the messages Windows sends. The computer does not really sleep.
Send 0x218 4
Start-Sleep 1
Send 0x218 18
Send 0x218 7
Start-Sleep 3
Check 'it works after a sleep message and a wake message' ((Wait-For { (Count-Pads) -eq 1 }) -and -not $tray.HasExited)

$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$read = { (Get-ItemProperty $key -ErrorAction Ignore).bloodmap }
Choose 3
Check 'Start with Windows writes the value' (Wait-For { (& $read) -eq "`"$exe`" tray --profiles `"$folder`"" })
"value: $(& $read)"
Choose 3
Check 'and removes it' (Wait-For { $null -eq (& $read) })

[Win]::SetCursorPos(500, 500) | Out-Null
Send 0x8002
Start-Sleep 2
Save-Screen 'tray-menu.png'
# Closing while the menu is open must not be lost.
Send 0x10
Check 'it quits, also with its menu open' ($tray.WaitForExit(5000))
Check 'no virtual pad is left' (Wait-For { (Count-Pads) -eq 0 })
if (-not $pad.HasExited) { $pad.Kill() }
Get-Process bloodmap -ErrorAction Ignore | Stop-Process -Force
exit $script:failed

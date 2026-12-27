# Tests the commands for scripts and agents, with the driver and a fake pad. Every command gets a time limit, so
# one that waits for a person fails here.
param([switch]$GamesSeePads)
$ErrorActionPreference = 'Stop'
$script:failed = 0
function Check($name, $ok) { if ($ok) { "ok    $name" } else { "FAIL  $name"; $script:failed = 1 } }
# Runs bloodmap and sets $code, $text and $events.
function Run([int]$limit, [string[]]$words) {
  $p = Start-Process out\bloodmap.exe -ArgumentList $words -PassThru -NoNewWindow -RedirectStandardOutput out.txt -RedirectStandardError err.txt
  $null = $p.Handle
  $script:code = -1
  if ($p.WaitForExit($limit * 1000)) { $p.WaitForExit(); $script:code = $p.ExitCode } else { $p.Kill(); "FAIL  bloodmap $words did not end in $limit s"; $script:failed = 1 }
  $script:text = @(Get-Content out.txt)
  if ($words -contains '--json') { $script:events = @($text | ForEach-Object { $_ | ConvertFrom-Json }) }
  Get-Content err.txt | ForEach-Object { "      $_" }
}
$ready = if ($GamesSeePads) { 0 } else { 7 }

Run 20 'doctor', '--json'
Check "doctor without a pad ends with $code" ($code -eq $(if ($GamesSeePads) { 3 } else { 7 }) -and $events[-1].event -eq 'verdict' -and $events[-1].exit -eq $code)
$text
Check 'doctor knows the driver version' ($events | Where-Object { $_.event -eq 'driver' -and $_.ok -and $_.version })
Run 10 'run', '--json', '--for', '1'
Check 'run --for ends by itself' ($code -eq 0 -and $events[-1].reason -eq 'time')
Run 10 'show', '--json'
Check 'show without a pad is exit code 3' ($code -eq 3)

$pad = Start-Process out\fakepad.exe -ArgumentList 'teach' -PassThru -NoNewWindow
Start-Sleep 3
Run 60 'learn', '--profiles', 'learned', '--record', 'learn.rec'
$text
Check 'learn' ($code -eq 0)
$pad.WaitForExit()
& "$PSScriptRoot\close-gamepad-ui.ps1"
Run 10 'learn', '--from', 'learn.rec', '--profiles', 'again'
Check 'learn --from its recording' ($code -eq 0)
$lines = { param($file) Get-Content $file | Where-Object { $_ -match '^(a|b|x|y|lb|rb|lt|rt|back|start|ls|rs|guide|dpad_\w+|(left|right)_[xy]) = ' } | Sort-Object }
Check 'the learned profile maps every control as expected' (-not (Compare-Object (& $lines 'apps\fakepad\profiles\054C-05C4.profile') (& $lines 'learned\054C-05C4.profile')))
Check 'the recording teaches the same profile' (-not (Compare-Object (Get-Content learned\054C-05C4.profile) (Get-Content again\054C-05C4.profile)))
Run 10 'replay', 'learn.rec', '--json', '--profiles', 'learned'
$pressed = @($events | Where-Object event -eq 'report' | ForEach-Object { $_.xbox.buttons } | Sort-Object -Unique)
Check "replay presses all 15 buttons: $pressed" ($code -eq 0 -and $pressed.Count -eq 15)
Run 60 'replay', 'learn.rec', '--to-driver', '--json', '--profiles', 'learned'
$text | Where-Object { $_ -match '"seen":false' } | Select-Object -First $(if ($GamesSeePads) { 20 } else { 1 })
Check "replay --to-driver ends with $code" ($code -eq $ready)

& "$PSScriptRoot\close-gamepad-ui.ps1"
$pad = Start-Process out\fakepad.exe -ArgumentList 'play', '25' -PassThru -NoNewWindow
Start-Sleep 3
Run 20 'doctor', '--json', '--profiles', 'learned'
$text
Check "doctor with a pad ends with $code" ($code -eq $ready -and ($events | Where-Object { $_.event -eq 'device' -and $_.opens -and $_.first_report -and $_.controls.fields.Count -gt 10 }))
Run 10 'list', '--json', '--profiles', 'learned'
Check 'list --json' ($code -eq 0 -and $events[0].id -eq '054C:05C4' -and $events[0].profile)
Run 10 'show', '--json', '--for', '2', '--profiles', 'learned'
Check 'show --json' ($code -eq 0 -and @($events | Where-Object event -eq 'report').Count -gt 20)
Run 15 'run', '--json', '--for', '4', '--profiles', 'learned'
$text | Select-Object -First 4
Check 'run --json tells what it found, read and sent' ($code -eq 0 -and ($events.event -contains 'found') -and ($events.event -contains 'report') -and (-not $GamesSeePads -or $events.event -contains 'sent'))
Run 10 'record', 'play.rec', '--for', '2'
Check 'record' ($code -eq 0 -and (Get-Content play.rec)[-1] -match '^end \d+$')
$pad.WaitForExit()
Start-Sleep 2

$pad = Start-Process out\fakepad.exe -ArgumentList 'hold', '20' -PassThru -NoNewWindow
Start-Sleep 3
Run 15 'run', '--json', '--until-idle', '3', '--profiles', 'learned'
Check 'run --until-idle ends when nothing moves' ($code -eq 0 -and $events[-1].reason -eq 'idle')
$first = Start-Process out\bloodmap.exe -ArgumentList 'run', '--for', '6' -PassThru -NoNewWindow -RedirectStandardOutput first.txt
Start-Sleep 2
Run 5 'run', '--for', '1'
Check 'a second bloodmap is exit code 5' ($code -eq 5)
$first.WaitForExit()
$pad.WaitForExit()
exit $script:failed

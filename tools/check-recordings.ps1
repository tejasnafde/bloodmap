# Replays every recording in recordings\ and compares what games would get with the .expected file next to it.
# -Update writes the .expected files. Look at the difference before you commit them.
param([string]$Exe = 'out\bloodmap.exe', [switch]$Update)
$folder = Join-Path (Split-Path $PSScriptRoot) 'recordings'
$failed = 0
$files = @(Get-ChildItem $folder -Filter *.rec -ErrorAction Ignore)
if (-not $files) { 'note  there are no recordings yet' }
foreach ($file in $files) {
  $got = @(& $Exe replay $file.FullName --profiles $folder)
  if ($LASTEXITCODE) { "FAIL  $($file.Name) cannot be replayed"; $failed = 1; continue }
  $expected = [IO.Path]::ChangeExtension($file.FullName, 'expected')
  if ($Update) { [IO.File]::WriteAllText($expected, ($got -join "`n") + "`n"); "wrote $expected"; continue }
  if (-not (Test-Path $expected)) { "FAIL  $($file.Name) has no .expected file"; $failed = 1; continue }
  $difference = Compare-Object @(Get-Content $expected) $got -SyncWindow 0
  if ($difference) { "FAIL  $($file.Name)"; $difference | Select-Object -First 20 | Format-Table | Out-String; $failed = 1 }
  else { "ok    $($file.Name): $($got.Count) states" }
}
exit $failed

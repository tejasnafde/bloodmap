# Builds bloodmap.exe and puts the manifest in it, which keeps a double click from opening a console window.
param([string]$Out = 'out\bloodmap.exe')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
New-Item -ItemType Directory -Force (Split-Path ([IO.Path]::GetFullPath($Out, $PWD.Path))) | Out-Null
blood build bloodmap.main -o $Out
if ($LASTEXITCODE) { throw 'The build failed' }
$mt = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\mt.exe" | Sort-Object FullName | Select-Object -Last 1
if (-not $mt) { throw 'mt.exe was not found. It is part of the Windows SDK.' }
& $mt.FullName -nologo -manifest "$root\apps\bloodmap\bloodmap.manifest" "-outputresource:$Out;#1"
if ($LASTEXITCODE) { throw 'The manifest could not be added' }

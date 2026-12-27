#!/bin/zsh
# Copies bloodmap.exe to a Windows computer over SSH, runs one bloodmap command there and prints its output.
# Exits with bloodmap's own exit code, or 124 when the time limit ended it.
#
#   scripts/dock.sh doctor --json
#   scripts/dock.sh --exe out/bloodmap.exe --limit 40 run --json --for 20
#   scripts/dock.sh --get pad.rec record pad.rec --for 60
#
#   --exe FILE     the program to copy. Without it, the newest build that passed CI on main (needs gh)
#   --keep         use the program that is already there
#   --limit N      seconds until the command is ended (60)
#   --get FILE     afterwards, copy this file from the remote folder to the current one
#   --put FILE     first, copy this file to the remote folder
#
# BLOODMAP_HOST is the SSH host (dock). BLOODMAP_HOME is the Windows profile whose pads and profiles are used
# (C:\Users\tejas). The program goes to Desktop\bloodmap\test there, next to the owner's own copy and never over it.
set -eu
host=${BLOODMAP_HOST:-dock}
home=${BLOODMAP_HOME:-'C:\Users\tejas'}
folder="$home\\Desktop\\bloodmap\\test"
exe="" limit=60 get="" put="" keep=""
while (( $# )); do
  case $1 in
    --exe) exe=$2; shift 2 ;;
    --limit) limit=$2; shift 2 ;;
    --get) get=$2; shift 2 ;;
    --put) put=$2; shift 2 ;;
    --keep) keep=1; shift ;;
    --) shift; break ;;
    *) break ;;
  esac
done
(( $# )) || { sed -n '2,19p' $0 | sed 's/^# \{0,1\}//'; exit 2 }
[[ $limit == <1-3600> ]] || { print -u2 "--limit must be 1 to 3600"; exit 2 }

# One PowerShell script, sent as base64 so that no shell on the way changes it.
remote() {
  local code=$(print -rn -- "\$ProgressPreference='SilentlyContinue'; $1" | iconv -t UTF-16LE | base64 | tr -d '\n')
  gtimeout $2 ssh -o BatchMode=yes -o ConnectTimeout=10 $host "powershell -NoProfile -NonInteractive -EncodedCommand $code"
}
# A PowerShell string: only ' has a meaning in it.
quote() { print -rn -- "'${1//\'/''}'" }
# scp wants forward slashes.
there="$host:${folder//\\//}"

work=$(mktemp -d)
trap 'rm -rf $work' EXIT
remote "New-Item -ItemType Directory -Force $(quote $folder) | Out-Null" 30
if [[ -z $keep ]]; then
  if [[ -z $exe ]]; then
    id=$(gh run list --workflow CI --branch main --status success --limit 1 --json databaseId --jq '.[0].databaseId')
    print -u2 "using the build of CI run $id"
    gh run download $id --name bloodmap-windows --dir $work
    exe=$work/bloodmap.exe
  fi
  gtimeout 60 scp -q -o BatchMode=yes $exe "$there/bloodmap.exe"
fi
[[ -z $put ]] || gtimeout 60 scp -q -o BatchMode=yes $put "$there/${put:t}"

# Windows programs get one command line, so each word is quoted for it.
words=()
for word in "$@"; do words+=("\"${word//\"/\\\"}\""); done
code=0
remote "
Set-Location $(quote $folder)
\$env:APPDATA = $(quote "$home\\AppData\\Roaming")
\$i = [Diagnostics.ProcessStartInfo]::new((Join-Path (Get-Location) 'bloodmap.exe'), $(quote "${(j: :)words}"))
\$i.UseShellExecute = \$false
\$i.WorkingDirectory = (Get-Location).Path
\$p = [Diagnostics.Process]::Start(\$i)
if (-not \$p.WaitForExit($limit * 1000)) { \$p.Kill(); [Console]::Error.WriteLine('ended after $limit seconds'); exit 124 }
exit \$p.ExitCode" $((limit + 30)) || code=$?
[[ -z $get ]] || gtimeout 60 scp -q -o BatchMode=yes "$there/$get" ./${get:t}
exit $code

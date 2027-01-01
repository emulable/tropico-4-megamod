#!/bin/bash
# Runs test scripts in a SEPARATE COPY of the game, on a Windows desktop that is never shown, with a settings folder of its own:
# safe while somebody plays the real one. Nothing of the real game's folder or of %APPDATA% is read or written.
#   bash tools/beside.sh <folder> <minutes> <script> [<script> ...]
# <folder> holds t4copy (the game without ui4k-dev), t4home (AppData\Roaming\Tropico 4, AppData\Local, Documents) and
# hidden.ps1. Windows gives a program the settings folder that USERPROFILE names, which is all it takes.
R="$(cd "$1" && pwd)"; MIN="$2"; shift 2
DEV="$(cd "$(dirname "$0")/.." && pwd)"; T="$R/t4copy"; D="$T/ui4k-dev"
for f in "$DEV"/mod/*.lua; do n="$(basename "$f")"; find "$T" -path "$D" -prune -o -name "$n" -print | while read -r c; do cmp -s "$f" "$c" || cp "$f" "$c"; done; done
mkdir -p "$D/settings-backup"; cp -r "$DEV"/{harness,test-scripts,tools,mod,run-test.ps1,params.lua} "$D/"
export USERPROFILE="$(cygpath -w "$R/t4home")"; export APPDATA="$USERPROFILE\\AppData\\Roaming" LOCALAPPDATA="$USERPROFILE\\AppData\\Local"
export T4_OWN_HOME=1 T4_QUIET=1 T4_MUTE=1 T4_QUIET_SIZE="${T4_QUIET_SIZE:-1920x1080}"
# (the copy of the exe has another name for the lock that lets only one game run: "Tropico4Mutez")
BASH_EXE="$(cygpath -w "$(command -v bash)")"
O="$R/beside-$(echo "$1" | tr -c 'a-zA-Z0-9\n' _).txt"
export BATCH_TIMEOUT="${BATCH_TIMEOUT:-$((${MIN%.*} * 60 - 25))}" BATCH_WIDTH="${BATCH_WIDTH:-400}" BATCH_SHOW="${BATCH_SHOW:-TEST\|CRASH\|TIMEOUT\|FAILED\|attempt to\|rror\|quit\|running\|started\|quiet}"
powershell -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$R/hidden.ps1")" -Command "\"$BASH_EXE\" tools/batch.sh $*" -Dir "$(cygpath -w "$D")" -Out "$(cygpath -w "$O")" -Minutes "$MIN"
cat "$O"

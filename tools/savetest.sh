#!/bin/bash
# Runs test scripts that LOAD A SAVE, guarding the player's profile: the profile files are copied aside first and put back
# afterwards if the run changed them, and the save folder is listed before and after (a script must not save).
#   bash tools/savetest.sh <script> [<script> ...]
# The test window stays off-screen and does not keep the keyboard (run-test.ps1, quiet mode); T4_QUIET=0 shows it.
export T4_QUIET="${T4_QUIET:-1}"
cd "$(dirname "$0")/.."
P="$APPDATA/Tropico 4"; U="$P/users"
B="settings-backup/profile-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$B"
cp -p "$P/users.lua" "$B/users.lua"
for d in "$U"/*/; do n="$(basename "$d")"; mkdir -p "$B/$n"; for f in "$d"*; do [ -f "$f" ] && cp -p "$f" "$B/$n/"; done; done
( cd "$U" && find . -type f -printf '%P\t%s\t%TY-%Tm-%Td %TH:%TM:%TS\n' | sort ) > "$B/files-before.txt"
bash tools/batch.sh "$@"
for d in "$B"/*/; do n="$(basename "$d")"; for f in "$d"*; do [ -f "$f" ] || continue; g="$U/$n/$(basename "$f")"; cmp -s "$f" "$g" || { cp -p "$f" "$g"; echo "profile file $n/$(basename "$f") was changed by the test run: put back"; }; done; done
cmp -s "$B/users.lua" "$P/users.lua" || { cp -p "$B/users.lua" "$P/users.lua"; echo "users.lua was changed by the test run: put back"; }
( cd "$U" && find . -type f -printf '%P\t%s\t%TY-%Tm-%Td %TH:%TM:%TS\n' | sort ) > "$B/files-after.txt"
if diff "$B/files-before.txt" "$B/files-after.txt" >/dev/null; then echo "profile and save folder: unchanged"; else echo "PROFILE OR SAVE FOLDER DIFFERS:"; diff "$B/files-before.txt" "$B/files-after.txt"; fi

#!/bin/bash
# Runs a list of test scripts one after another (the game cannot run twice), keeping the lines that matter.
# The settings file is copied aside first and put back at the end, because the "options" script saves options.
#   bash tools/batch.sh <script> [<script> ...]
cd "$(dirname "$0")/.."
# nothing at all happens while a game is running or launches are off (not even the copying of the settings file)
if [ -f NO-LAUNCHES ]; then echo "NO-LAUNCHES is there: nothing is started."; exit 1; fi
# (T4_OWN_HOME counts only with a settings folder that is not the player's; run-test.ps1 looks the same way)
case "$APPDATA" in *t4home*) own="$T4_OWN_HOME";; *) own=0;; esac
if [ "$own" != 1 ] && tasklist //FI "IMAGENAME eq Tropico4.exe" //NH 2>/dev/null | grep -qi tropico4; then echo "Tropico 4 is already running: nothing is started."; exit 1; fi
S="$APPDATA/Tropico 4/DeveloperStorage.lua"
B="settings-backup/user-as-left-$(date +%Y%m%d-%H%M%S).DeveloperStorage.lua"
cp "$S" "$B" && echo "settings copied to $B"
# the campaign script passes the avatar screens, where the game draws the profile's portrait picture afresh:
# each profile's image.jpg is copied aside too and put back at the end
U="$APPDATA/Tropico 4/users"; PB="$PWD/${B%.DeveloperStorage.lua}.portraits"
for d in "$U"/*/; do [ -f "${d}image.jpg" ] && mkdir -p "$PB/$(basename "$d")" && cp -p "${d}image.jpg" "$PB/$(basename "$d")/image.jpg"; done
# put back at the end, also when the batch is cut off
back() {
  cp "$B" "$S" && cmp -s "$B" "$S" && echo "settings put back"
  for d in "$PB"/*/; do [ -f "${d}image.jpg" ] || continue; t="$U/$(basename "$d")/image.jpg"; cmp -s "${d}image.jpg" "$t" || { cp -p "${d}image.jpg" "$t" && echo "portrait put back: $(basename "$d")"; }; done
}
trap back EXIT
trap 'exit 1' INT TERM
for w in "$@"; do
  echo "=== $w"
  # "<script>:nogfx" runs that script without the graphics levels mod (suffixes can be stacked: script:noshim:nocursor); BATCH_SHOW replaces the list of lines kept
  extra=""; while :; do case "$w" in *:bare) extra="$extra -Bare"; w="${w%:bare}";; *:nogfx) extra="$extra -NoGfx"; w="${w%:nogfx}";; *:norules) extra="$extra -NoRules"; w="${w%:norules}";; *:nostart) extra="$extra -NoStart"; w="${w%:nostart}";; *:noroads) extra="$extra -NoRoads"; w="${w%:noroads}";; *:notraffic) extra="$extra -NoTraffic"; w="${w%:notraffic}";; *:nocursor) extra="$extra -NoCursor"; w="${w%:nocursor}";; *:nopeople) extra="$extra -NoPeople"; w="${w%:nopeople}";; *:nocitizens) extra="$extra -NoCitizens"; w="${w%:nocitizens}";; *:crash) extra="$extra -CrashMarker"; w="${w%:crash}";; *:noshim) extra="$extra -NoShim"; w="${w%:noshim}";; *) break;; esac; done
  powershell -NoProfile -ExecutionPolicy Bypass -File tools/test-script.ps1 -Name "$w" -TimeoutSec ${BATCH_TIMEOUT:-240} $extra 2>&1 | grep -v "BinkOpen\|ReloadLua\|click results" | cut -c1-${BATCH_WIDTH:-230} |
    grep -i "${BATCH_SHOW:-quit\|TEST: after\|TEST: chosen\|TEST: list\|UI space\|rror\|attempt\|stack\|CRASH\|TIMEOUT\|killed\|still running\|click_id: no}"
done
ls "$APPDATA/Tropico 4/" | grep -i "_cl" && echo "WARNING: crash marker present"
echo "=== done"

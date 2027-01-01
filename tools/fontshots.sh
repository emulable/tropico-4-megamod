#!/bin/bash
# bash tools/fontshots.sh <test folder> <out folder> <lang:Name:font file[,bold file[,heading file]]:percent[/heading percent][:ascent:descent]> ...
# One run of test-scripts/font-<lang>.lua for each font, in the test copy; pictures go to <out folder>/<lang>-<Name>/.
S="$1"; OUT="$2"; shift 2; D="$(cd "$(dirname "$0")/.." && pwd)"; cd "$D"
C="$S/t4copy"
for spec in "$@"; do
  IFS=: read -r L N FILES PC A B <<< "$spec"
  IFS=, read -r R Bd H <<< "$FILES"
  IFS=/ read -r PC PC2 <<< "$PC"
  rm -f "$C"/Fonts/Zz*.ttf
  python -I arabic/fontfix.py "$R" "$C/Fonts/Zz$N.ttf" "Zz$N" Regular $A $B >/dev/null || continue
  [ -n "$Bd" ] && python -I arabic/fontfix.py "$Bd" "$C/Fonts/Zz$N-Bold.ttf" "Zz$N" Bold $A $B >/dev/null
  FAM="Zz$N"
  if [ -n "$H" ]; then python -I arabic/fontfix.py "$H" "$C/Fonts/Zz${N}H.ttf" "Zz${N}H" Regular >/dev/null; FAM="Zz$N+Zz${N}H"; fi
  case $L in
    zh) python -I chinese/build_test.py "$C/Fonts" "$PC" "Zz$N" >/dev/null; bash chinese/put.sh "$S" on >/dev/null;;
    ru) python -I russian/build_test.py "$PC" "Zz$N" >/dev/null; bash russian/put.sh "$S" on >/dev/null;;
    ar) python -I arabic/build.py "$FAM" "$PC" $PC2 >/dev/null; bash arabic/put.sh "$S" on >/dev/null;;
  esac
  BATCH_TIMEOUT=200 bash tools/beside.sh "$S" 4 font-$L 2>&1 | grep -i "shown\|TIMEOUT\|CRASH\|attempt to" | head -5
  mkdir -p "$OUT/$L-$N" && cp "$C"/ui4k-dev/shots/scripts/font-$L/*.png "$OUT/$L-$N/" && echo "$L $N: $(ls "$OUT/$L-$N" | wc -l) pictures"
done
rm -f "$C"/Fonts/Zz*.ttf
for l in chinese russian arabic; do bash $l/put.sh "$S" off >/dev/null; done

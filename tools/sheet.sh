#!/bin/bash
# Contact sheet of screenshots, for looking at many at once:
#   bash tools/sheet.sh <out.png> <columns> <cell width> <file> [<file> ...]     (files as Git Bash paths)
o=$1; c=$2; w=$3; shift 3; l=""
for f in "$@"; do l="$l$(cygpath -w "$f")|"; done
powershell -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$(dirname "$0")/sheet.ps1")" -Out "$(cygpath -w "$o")" -Cols $c -Cell $w -Files "$l"

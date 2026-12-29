#!/bin/bash
# bash tools/putcopy.sh <scratch folder>: the mod's files as they stand go into every script folder of the TEST COPY (never the real game)
T="$1/t4copy"; [ -d "$T/ui4k-dev" ] || { echo "no test copy"; exit 1; }
H="$(cd "$(dirname "$0")/.." && pwd)"
find "$T" -path "$T/ui4k-dev" -prune -o -name ui4k.lua -print | while read -r f; do cp "$H"/mod/*.lua "$(dirname "$f")/"; done
echo "in $(find "$T" -path "$T/ui4k-dev" -prune -o -name ui4k.lua -print | wc -l) folders"

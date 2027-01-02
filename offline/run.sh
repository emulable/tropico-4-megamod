#!/bin/bash
# Everything that can be checked without starting the game: syntax and names of all files, and the tests in this folder.
cd "$(dirname "$0")/.." || exit 1
python -I - <<'PY'
s=open("mod/ui4k.lua",encoding="utf-8").read().replace("\r\n","\n")
i=s.index("local TOLD_APART = {"); j=s.index("\n"+"-"*99,i)
open("offline/charts-part.lua","w",newline="\n").write("-- cut out of mod/ui4k.lua by offline/run.sh, do not edit\ng_UI4K = {}\nlocal G = g_UI4K\n"+s[i:j]+"\nwrap_line_colors()\nlocal once = GetColor\nwrap_line_colors()\nsame(\"wrapped once\", GetColor, once)\n")
PY
python -I - <<'PY'
s=open("mod/ui4k.lua",encoding="utf-8").read().replace("\r\n","\n")
i=s.index("do\n\tlocal DIR = \"AppData/megamod/Translations/\""); j=s.index("\nlocal dev = ",i)
open("offline/words-part.lua","w",encoding="utf-8",newline="\n").write("-- cut out of mod/ui4k.lua by offline/run.sh, do not edit\n"+s[i:j])
PY
bad=0
python -I lang-src/build.py --check || bad=1
built=$(mktemp) && python -I citizens-src/assemble.py "$(cygpath -w "$built")" > /dev/null && cmp -s "$built" mod/t4citizens.lua ||
	{ echo "mod/t4citizens.lua is not what citizens-src builds"; bad=1; }
rm -f "$built"
python -I shader-src/build.py --check || bad=1
python -I tools/make_night_shaders.py --check || bad=1
"$SYSTEMROOT/SysWOW64/WindowsPowerShell/v1.0/powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w offline/shaders.ps1)" | grep -v "warning X" || true
[ "${PIPESTATUS[0]}" = 0 ] || bad=1
python -I offline/true-or.py || bad=1
python -I offline/fonts.py | grep "WRONG\|FAILED\|checks right"; [ "${PIPESTATUS[0]}" = 0 ] || bad=1
run() { local out; out=$(python -I tools/minilua.py run offline/$1.lua); local r=$?; echo "$out" | grep "WRONG\|FAILED\|checks right"; return $r; }
all_names() {	# (side by side with the tests, it is the slowest)
	local bad=0
	names=$(python -I tools/minilua.py check mod/*.lua test-scripts/*.lua test-scripts/lib/*.lua harness/*.lua); [ -n "$names" ] || { echo "the check of the names did not run"; bad=1; }	# (it needs the game two folders up)
	echo "$names" | grep -v "syntax right\|OUT OF REACH? \(IsBox\|IsPoint\|UIL\|box\|point\|select\|terminal\|tonumber\|tostring\|type\)," && bad=1
	return $bad
}
all_names & jobs="$!"; for t in lang rules window charts people thoughts tongues tongues-rest glow rain paint paint-caught load options offered borderless firststart lamps lightmap walk walksoft cursor nights nights-weeks touch profile; do run $t & jobs="$jobs $!"; done	# (side by side)
run words & jobs="$jobs $!"; run people-words & jobs="$jobs $!"; python -I people-src/build.py --check || bad=1	# (the texts of the People in Need page)
for j in $jobs; do wait $j || bad=1; done
[ $bad = 0 ] && echo "all right" || echo "SOMETHING IS WRONG"

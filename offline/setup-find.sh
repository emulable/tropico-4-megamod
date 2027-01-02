#!/bin/bash
# How Setup finds the game and what it does when something is in the way: on made-up game folders in <scratch folder>, with a made-up
# %APPDATA%. The real game is only looked at (-Status). Usage: bash offline/setup-find.sh <scratch folder>
D="$(cd "$(dirname "$0")/.." && pwd)"; F="$1/setupfind"; [ -d "$1" ] || { echo "no scratch folder"; exit 1; }
[ -d "$F" ] && { icacls "$(cygpath -w "$F")" //reset //T //C //Q >/dev/null 2>&1; attrib -R "$(cygpath -w "$F")\\*" //S >/dev/null 2>&1; rm -rf "${F:?}"; }
mkdir -p "$F/Downloads/pkg/mod" "$F/Downloads/pkg/scripts" "$F/appdata"
cp "$D"/release-src/*.cmd "$D/release-src/README.txt" "$F/Downloads/pkg/"; cp "$D/release-src/setup.ps1" "$D/patch-exe.ps1" "$D/release-src/paint.ps1" "$D/release-src/night-shaders.ps1" "$D/patch-dll/faultrep.dll" "$F/Downloads/pkg/scripts/"; cp "$D"/mod/*.lua "$F/Downloads/pkg/mod/"
export APPDATA="$(cygpath -w "$F/appdata")"; O="$D/backup/Tropico4.exe.original"
game() { mkdir -p "$1/Packs/boot/persist" "$1/dlc"; cp "$O" "$1/Tropico4.exe"; head -c 1000 /dev/zero > "$1/Packs/boot/persist/Game.hpk"; head -c 200000 /dev/zero > "$1/dlc/Update1.hpk"; }
run() { local s="$1"; shift; powershell -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$s")" "$@" 2>&1 | tr -d '\r'; echo "code ${PIPESTATUS[0]}"; }
has() { if grep -qF -- "$2" <<<"$3"; then echo "  ok    $1"; else echo "  WRONG $1; expected: $2"; sed 's/^/          /' <<<"$3" | tail -14; fi; }
P="$F/Downloads/pkg/scripts/setup.ps1"; w() { cygpath -w "$1"; }
stub() { mkdir -p "$F/$1"; cp -r "$F/Downloads/pkg" "$F/$1/"; python -I - "$(w "$F/$1/pkg/scripts/setup.ps1")" "$2" "$3" <<'PY'
import sys,re
p,pick,games=sys.argv[1:4]; s=open(p,encoding="ascii",newline="").read()
i=s.index("function Ask-Game"); s=s[:i]+"function Pick-Exe { return %s }\r\n"%pick+s[i:]
i=s.index("function Choose-Game"); s=s[:i]+"function Find-Games { return ,@(%s) }\r\n"%games+s[i:]
open(p,"w",encoding="ascii",newline="").write(s)
PY
}
t1() { local G="$F/a/Tropico 4"; game "$G"
 has "the folder itself" "Tropico 4" "$(run "$P" -Game "$(w "$G")" -Status)"
 has "Tropico4.exe itself is taken too" "code 0" "$(run "$P" -Game "$(w "$G")\\Tropico4.exe" -Status)"
 has "the folder above is taken too" "code 0" "$(run "$P" -Game "$(w "$F/a")" -Status)"
 has "a folder without the game" "There is no Tropico4.exe in" "$(run "$P" -Game "$(w "$F/appdata")" -Status)"
 has "a drive that is not there" "There is no Tropico4.exe in" "$(run "$P" -Game 'Q:\Nothing\Here' -Status)"; }
t2() { local G="$F/b/Tropico 4"; game "$G"; cp -r "$F/Downloads/pkg/." "$G/"
 local r; r="$(run "$G/scripts/setup.ps1" -Apply)"; has "files put right beside Tropico4.exe: installs" "code 0" "$r"; has "   into that game" "copies written" "$r"
 [ -f "$G/megamod/scripts/setup.ps1" ] && echo "  ok       and its own folder is made" || echo "  WRONG    its own folder is missing"
 mkdir -p "$G/Fonts"; echo x > "$G/Fonts/own-one.ttf"; echo x > "$G/Fonts/else.ttf"
 r="$(run "$G/megamod/scripts/setup.ps1" -Uninstall)"; has "   uninstall from there" "code 0" "$r"
 [ "$(ls "$G/Fonts")" = "else.ttf" ] && echo "  ok       the copies of fonts are gone, a font of somebody else's stays" || echo "  WRONG    Fonts holds: $(ls "$G/Fonts")"
 cmp -s "$O" "$G/Tropico4.exe" && echo "  ok       the program is the original again" || echo "  WRONG    the program differs"; }
t3() { local r; r="$(run "$P" -Status)"	# (a PC with two installed games, GOG and Steam, is asked which)
 if grep -qF "More than one Tropico 4" <<<"$r"; then has "from Downloads, two installed games: both named, -Game asked for" "Name the one you mean" "$r"; else has "from Downloads, the installed game is found by itself" "code 0" "$r"; fi
 grep -i "folder" <<<"$r" | head -2 | sed 's/^/          /'; }
t4() { local G="$F/d/Tropico 4"; game "$G"
 stub s1 "'$(w "$G")\\Tropico4.exe'" ""; has "nothing found: the file window, then the menu" "Nothing was changed." "$(printf 'Q\n' | run "$F/s1/pkg/scripts/setup.ps1")"
 stub s2 "''" ""; has "window closed: typing a wrong, then a right path" "Nothing was changed." "$(printf 'C:\\nowhere\n%s\nQ\n' "$(w "$G")" | run "$F/s2/pkg/scripts/setup.ps1")"
 :; }
t4b() { local G="$F/g/Tropico 4"; game "$G"
 stub s3 '$null' ""; has "no window on this Windows" "The window could not be opened." "$(printf '\n' | run "$F/s3/pkg/scripts/setup.ps1")"
 has "nothing found and no questions allowed" "Name its folder" "$(run "$F/s3/pkg/scripts/setup.ps1" -Apply)"
 :; }
t4c() { local G="$F/h/Tropico 4"; game "$G"
 stub s4 "'$(w "$G")\\Tropico4.exe'" "'C:\\one','C:\\two'"; has "two found, and it is another one (0)" "Type a number to switch" "$(printf '0\nQ\n' | run "$F/s4/pkg/scripts/setup.ps1")"
 has "G in the menu: another folder" "Nothing was changed." "$(printf '0\nG\nQ\n' | run "$F/s4/pkg/scripts/setup.ps1")"; }
t5() { local G="$F/e/Tropico 4" r; game "$G"; local me; me="$(whoami | tr -d '\r')"; icacls "$(w "$G")" //deny "$USERNAME:(OI)(CI)(WD,AD)" >/dev/null
 r="$(run "$P" -Game "$(w "$G")" -Apply)"; has "a folder Windows guards: said, with what to do" "Run as administrator" "$r"; has "   nothing changed" "Nothing was changed" "$r"
 r="$(printf 'A\nN\n' | run "$P" -Game "$(w "$G")")"; has "   the menu offers administrator rights; N" "Controlled folder access" "$r"
 icacls "$(w "$G")" //remove:d "$USERNAME" >/dev/null; [ -d "$G/megamod" ] && echo "  WRONG    something was written" || echo "  ok       nothing was written"; }
t6() { local G="$F/f/Tropico 4" r; game "$G"; attrib +R "$(w "$G")\\Tropico4.exe"; r="$(run "$P" -Game "$(w "$G")" -Apply)"; has "a read-only Tropico4.exe" "marked read-only" "$r"
 has "   the other parts alone still go in" "code 0" "$(run "$P" -Game "$(w "$G")" -Apply -Parts ui,rules)"; attrib -R "$(w "$G")\\Tropico4.exe"
 :; }
t6b() { local G="$F/j/Tropico 4"; game "$G"
 powershell -NoProfile -Command "\$f=[IO.File]::Open('$(w "$G")\\Tropico4.exe','Open','Read','Read'); Set-Content '$(w "$F")\\held.txt' x; Start-Sleep 9; \$f.Dispose()" & local h=$!
 for i in 1 2 3 4 5 6 7 8 9 10; do [ -f "$F/held.txt" ] && break; sleep 0.5; done; has "Tropico4.exe held by another program" "cannot be changed right now" "$(run "$P" -Game "$(w "$G")" -Apply)"; wait $h
 has "   and once it is free" "code 0" "$(run "$P" -Game "$(w "$G")" -Apply)"; }
t8() { local G="$F/i/it's a ’game’/Tropico 4" r; game "$G"; cat > "$F/t8.ps1" <<'PS'
param([string] $Me, [string] $gameDir)
$t = $null; $e = $null; $a = [Management.Automation.Language.Parser]::ParseFile($Me, [ref] $t, [ref] $e)
$f = $a.Find({ param($x) $x -is [Management.Automation.Language.FunctionDefinitionAst] -and $x.Name -eq "Get-AdminCall" }, $true).Extent.Text.Replace('$PSCommandPath', '$Me')
Invoke-Expression $f
function L([string] $english) { return $english }; $script:Tongue = "en"     # (the words Get-AdminCall takes from Setup)
$action = "apply"; $want = @{ ui = $true; rules = $true; cursor = $false }; $PartList = @("ui", "cursor", "rules" | ForEach-Object { [pscustomobject]@{ Key = $_ } })
$call = (Get-AdminCall) -replace "; Write-Host ''; \[void\] \(Read-Host [^)]*\)", "; exit `$LASTEXITCODE"
$p = Start-Process powershell.exe -ArgumentList $call -WindowStyle Hidden -Wait -PassThru
"code " + $p.ExitCode
PS
 r="$(powershell -NoProfile -ExecutionPolicy Bypass -File "$(w "$F/t8.ps1")" "$(w "$P")" "$(w "$G")" 2>&1 | tr -d '\r')"
 has "the call for administrator rights runs (here without them)" "code 0" "$r"
 local n; n="$(ls "$G/game/core" 2>/dev/null | tr '\n' ' ')"; [ "$n" = "t4_lang.lua t4_rtl.lua t4fonts.lua t4rules.lua t4touch.lua t4walk.lua ui4k.lua " ] && echo "  ok       and installs just the parts that were chosen" || echo "  WRONG    installed: $n"; }
t9() { local G="$F/k/Tropico 4" r; game "$G"; mkdir -p "$G/Materials" "$G/textures"; echo other > "$G/Materials/Structures.mtlbin"; echo other > "$G/textures/f858e51b9931f0d7aeba1bcdc82af292.dds"
 r="$(run "$P" -Game "$(w "$G")" -Language en -Apply)"; has "another mod's material files: the install goes through" "code 0" "$r"; has "   part 11 is left out, and the files are named" "Setup leaves them alone: Materials\\Structures.mtlbin, textures\\f858" "$(tr -d '\n' <<<"$r" | tr -s ' ')"
 has "   asked for by name: not added, and no failure" "NOT ADDED: another mod's files" "$(run "$P" -Game "$(w "$G")" -Language en -Apply -Parts ui,paint)"
 has "   uninstall" "code 0" "$(run "$P" -Game "$(w "$G")" -Language en -Uninstall)"
 [ "$(cat "$G/Materials/Structures.mtlbin" "$G/textures/f858e51b9931f0d7aeba1bcdc82af292.dds" | tr -d '\r\n')" = "otherother" ] && [ "$(ls "$G/Materials" "$G/textures" | grep -c .)" = 4 ] && echo "  ok       the other mod's files are as they were" || echo "  WRONG    the other mod's files were touched"; }
t10() { local G="$F/l/Tropico 4" r; game "$G"
 r="$(run "$P" -Game "$(w "$G")" -Language en -Apply)"; has "part 10 brings faultrep.dll as a spare" "memory    spare" "$r"; has "   and the list says so" "12  [spare]" "$r"
 r="$(run "$P" -Game "$(w "$G")" -Language en -Apply -Parts ui,exe -NoSpare)"; has "part 10 without the spare" "12  [off  ]" "$r"; [ -f "$G/faultrep.dll" ] && echo "  WRONG    faultrep.dll is still there" || echo "  ok       faultrep.dll is gone"
 r="$(run "$P" -Game "$(w "$G")" -Language en -Apply)"; has "   remembered at the next run" "12  [off  ]" "$r"; [ -f "$G/faultrep.dll" ] && echo "  WRONG    faultrep.dll came back" || echo "  ok       and no faultrep.dll"
 has "   12 in the menu brings it back" "memory    spare" "$(printf '12\nA\n' | run "$P" -Game "$(w "$G")" -Language en)"
 has "   both parts named: the file with its spare" "12  [spare]" "$(run "$P" -Game "$(w "$G")" -Language en -Apply -Parts ui,exe,memory)"
 r="$(printf '10\n12\nA\n' | run "$P" -Game "$(w "$G")" -Language en)"; has "   10 off and 12 on in the menu: part 12 alone" "memory    on (faultrep.dll added" "$r"; cmp -s "$O" "$G/Tropico4.exe" && echo "  ok       and the program is the original" || echo "  WRONG    the program differs"; }
t11() { local G="$F/m/Tropico 4" r; game "$G"; mkdir -p "$G/Voodoo/game/core"; echo old > "$G/Voodoo/game/core/ui4k.lua"
 has "a copy of ours in a DLC folder that is not counted now" "code 0" "$(run "$P" -Game "$(w "$G")" -Language en -Apply -Parts ui)"
 cmp -s "$D/mod/ui4k.lua" "$G/Voodoo/game/core/ui4k.lua" && echo "  ok       is brought up to date" || echo "  WRONG    the old copy is left"
 [ "$(ls "$G/Voodoo/game/core")" = "ui4k.lua" ] && echo "  ok       and nothing else is added there" || echo "  WRONG    that folder holds: $(ls "$G/Voodoo/game/core")"; }
t7() { mkdir -p "$F/drive/Games/Tropico 4" "$F/drive/SteamLibrary/steamapps/common/Tropico 4" "$F/drive/Games/Tropico 5"; powershell -NoProfile -Command "
 \$t=\$null;\$e=\$null;\$a=[Management.Automation.Language.Parser]::ParseFile('$(w "$P")',[ref]\$t,[ref]\$e); foreach(\$n in 'Get-UsualFolders','Get-GameDir','Is-GameDir'){ Invoke-Expression (\$a.Find({param(\$x) \$x -is [Management.Automation.Language.FunctionDefinitionAst] -and \$x.Name -eq \$n},\$true).Extent.Text) }
 \$l=Get-UsualFolders @('$(w "$F/drive")'); if(\$l.Count -eq 3){'  ok    the usual folders of a drive are looked through'}else{'  WRONG usual folders: '+(\$l -join ', ')}
 if((Get-GameDir '$(w "$F/drive/Games/Tropico 5")') -eq ''){'  ok       a Tropico without Tropico4.exe is not taken'}else{'  WRONG Tropico 5 taken'}" | tr -d '\r'; }
for t in t1 t2 t3 t4 t4b t4c t5 t6 t6b t7 t8 t9 t10 t11; do $t > "$F/$t.txt" 2>&1 & done; wait; cat "$F"/t[0-9]*.txt; grep -q WRONG "$F"/t[0-9]*.txt && echo "SOMETHING IS WRONG" || echo "all right"

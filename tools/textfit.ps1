# Do the menu translations fit their places? Measures lang-src\*.txt with the game's own fonts. Not a picture of the game:
# the sizes were matched against screenshots (a "16" of the game is 18.4 dots of the 1080-line interface).
#   powershell -File tools\textfit.ps1 -Fonts <folder with "gnuolane rg.ttf" and "NanumGothic.ttf" out of the game's packs>
param([Parameter(Mandatory = $true)][string] $Fonts, [string] $Only = "")
Add-Type -AssemblyName System.Drawing
$here = Split-Path $PSScriptRoot -Parent
foreach ($f in "gnuolane rg.ttf", "NanumGothic.ttf") { if (-not (Test-Path -LiteralPath (Join-Path $Fonts $f))) { "No such font: " + (Join-Path $Fonts $f); exit 2 } }
$pc = New-Object System.Drawing.Text.PrivateFontCollection
$pc.AddFontFile((Join-Path $Fonts "gnuolane rg.ttf")); $pc.AddFontFile((Join-Path $Fonts "NanumGothic.ttf"))
$latin = $pc.Families | Where-Object { $_.Name -like "Gnuolane*" }; $korean = $pc.Families | Where-Object { $_.Name -like "Nanum*" }
$g = [System.Drawing.Graphics]::FromImage((New-Object System.Drawing.Bitmap 10, 10)); $g.TextRenderingHint = "AntiAlias"
$fmt = New-Object System.Drawing.StringFormat ([System.Drawing.StringFormat]::GenericTypographic)
$fmt.FormatFlags = $fmt.FormatFlags -bor [System.Drawing.StringFormatFlags]::MeasureTrailingSpaces
$made = @{}
function Width-Of([string] $text, [string] $lang, [int] $size, [bool] $bold) {
    $wide = @("Koreana", "Japanese", "Russian") -contains $lang     # (Russian and Japanese: only roughly, their own fonts are not here)
    if ($wide) { $size = @{ 16 = 13; 18 = 14; 20 = 16; 25 = 20 }[$size] }
    $key = "$wide $bold"
    if (-not $made[$key]) { $made[$key] = New-Object System.Drawing.Font $(if ($wide) { $korean } else { $latin }), 100, $(if ($bold) { "Bold" } else { "Regular" }), ([System.Drawing.GraphicsUnit]::Pixel) }
    return $g.MeasureString($text, $made[$key], 1000000, $fmt).Width * $size * 1.15 / 100
}
function Lines-Of([string] $text, [string] $lang, [int] $size, [int] $room) {
    $words = if ($lang -eq "Japanese") { $text.ToCharArray() | ForEach-Object { [string] $_ } } else { $text -split " " }
    $gap = if ($lang -eq "Japanese") { "" } else { " " }
    $n = 1; $line = ""
    foreach ($w in $words) {
        $try = if ($line) { $line + $gap + $w } else { $w }
        if ((Width-Of $try $lang $size $false) -gt $room -and $line) { $n++; $line = $w } else { $line = $try }
    }
    return $n
}
$rules = [IO.File]::ReadAllText((Join-Path $here "mod\t4rules.lua")); $rules = $rules.Substring(0, $rules.IndexOf("-- [words begin]"))
$english = [IO.File]::ReadAllLines((Join-Path $here "lang-src\English.txt"))
$groups = 0..10; $options = @("UI Size", "Cursor Size", "Cursor Shadow"); $levels = @("Original", "Extreme", "Maximum", "On", "Off", "Max", "Recommended")
$bad = 0
foreach ($file in Get-ChildItem (Join-Path $here "lang-src") -Filter *.txt) {
    $lang = $file.BaseName; if ($Only -and $lang -ne $Only) { continue }
    $own = [IO.File]::ReadAllLines($file.FullName); $widest = @{}
    for ($i = 0; $i -lt $english.Count; $i++) {
        $e = $english[$i]; $t = $own[$i]; $tests = @(); $q = '"' + $e + '"'
        if ($groups -contains $i) { $tests += ,@("group", $(if ($i -eq 10) { "$t (39)" } else { $t }), 20, $false, 162) }
        elseif ($options -contains $e) { $tests += ,@("option label", $t, 20, $true, 150) }
        elseif ($e -eq "Reload to apply") { $tests += ,@("note", $t, 16, $false, 160) }
        elseif ($e -eq "IN USE" -or $e -eq "USE THIS") { $tests += ,@("button", $t, 18, $true, 133) }
        elseif ($e -eq "First Person") {     # the pause menu in capitals, the foot of a person's window, the title of the small menu
            $tests += ,@("pause menu", $t.ToUpper(), 25, $true, 303); $tests += ,@("link", $t, 20, $false, 270); $tests += ,@("menu title", $t, 20, $true, 360)
        }
        elseif ($e -eq "Exit" -or $e -eq "No Interruptions") { $tests += ,@("small menu", $t.ToUpper(), 25, $true, 360) }
        elseif ($e.StartsWith("Turns off the HUD") -or $e -eq "Autosaves your game." -or $e -eq "Save your game first.") { $n = Lines-Of $t $lang 18 360; if ($n -gt 5) { $bad++; "$lang`: $n lines in the small menu: $t" } }
        elseif ($e.StartsWith("W A S D")) { $tests += ,@("corner", $t, 18, $false, 900) }
        elseif ($e -eq "Undo" -or $e -eq "Mod Options" -or $e -eq "Menu" -or $e -eq "Now playing:") { }
        elseif ($e.StartsWith("Click a song")) { $n = Lines-Of $t $lang 16 700; if ($n -gt 3) { $bad++; "$lang`: song help takes $n lines, 3 fit: $t" } }
        elseif ($rules -match ('group = "graphics", name = ' + [regex]::Escape($q))) { $tests += ,@("name on Visuals", $t, 18, $true, 230) }
        elseif ($rules -match ('group = "weather", name = ' + [regex]::Escape($q))) { $tests += ,@("name in its second column", $t, 18, $true, 224) }
        elseif ($rules.Contains("name = $q")) { $tests += ,@("name", $t, 18, $true, 495) }
        elseif ($rules.Contains(", $q }") -or $levels -contains $e) { }
        else {
            $preset = $rules -match [regex]::Escape("text = $q,") + "\s*\r?\n\s*set|" + [regex]::Escape("text = $q },")
            $n = Lines-Of $t $lang 16 $(if ($preset) { 530 } else { 500 })
            # Game Rules, People and Politics, Economy and Building have tight rows: one line for each text, but for the options marked two_lines
            $one = $rules -match ('group = "(rules|economy|building)", name = "[^"]+", text = ' + [regex]::Escape($q) + '(?!, two_lines)')
            # the Visuals page is narrow: two lines at its foot, 432 wide at the least (time and weather are on it too)
            if ($rules -match ('group = "(graphics|weather)", name = "[^"]+", text = ' + [regex]::Escape($q)) -or $e.StartsWith("Low right now") -or $e.StartsWith("Full screen only.") -or $e.StartsWith("Changes show")) {
                $f = Lines-Of $t $lang 16 432; if ($f -gt 2) { $bad++; "$lang`: $f lines at the foot of Graphics, 2 fit: $t" }
            }
            $fit = if ($one) { 1 } else { 2 }
            if ($one) { $w = Width-Of $t $lang 16 $false; if ($w -gt $widest["one line of 500"]) { $widest["one line of 500"] = [int] $w } }
            if ($n -gt $fit) { $bad++; "$lang`: $n lines, $fit fit ($([int] (Width-Of $t $lang 16 $false)) wide): $t" }
        }
        if ($rules.Contains(", $q }") -and $groups -notcontains $i) { $tests += ,@("choice", $t, 18, $false, 138) }
        if ($levels -contains $e) { $tests += ,@("level", $t, 18, $false, 118) }
        foreach ($c in $tests) {
            $w = Width-Of $c[1] $lang $c[2] $c[3]
            if ($w -gt $widest[$c[0]]) { $widest[$c[0]] = [int] $w }
            if ($w -gt $c[4]) { $bad++; "$lang`: $($c[0]) $([int] $w) of $($c[4]): $t" }
        }
    }
    "$lang widest: " + (($widest.Keys | Sort-Object | ForEach-Object { "$_ $($widest[$_])" }) -join ", ")
}
if ($bad) { "$bad too long" } else { "everything fits" }

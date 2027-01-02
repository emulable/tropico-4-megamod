# Tropico 4 Megamod - setup.
#
# Installs the mod, switches its parts on or off, or takes everything out again.
# It is plain text: read it before you run it if you like. It goes online only when asked to look for an update
# (-CheckUpdate: the mod's own releases on GitHub). It changes nothing outside
# the Tropico 4 folder, except that taking a part out also deletes what that part made for itself in
# %APPDATA%\Tropico 4: the spare copy of the game's saved shaders (ShaderCache\*.hpk.keep, start-up part) and
# the enlarged cursor pictures (the folder "megamod", cursor part). Your own music, in the folder
# "megamod\Music" there, is only ever added to: it is yours, and it stays. So do the mods in "Add-ons" beside it.
#
#   double-click "Tropico 4 Megamod Setup.cmd"            a small menu
#   setup.ps1 -Status                        only show what is installed
#   setup.ps1 -Apply                         install every part, no questions
#   setup.ps1 -Apply -Parts ui,graphics      install exactly these parts and take the others out
#                                            (ui cursor graphics startup roads traffic people citizens rules exe paint)
#   setup.ps1 -Apply -Parts exe -NoSpare     part 10 without the spare faultrep.dll beside it (remembered; naming
#                                            both, -Parts exe,memory, brings the spare back)
#   setup.ps1 -Uninstall                     take everything out again, no questions
#   setup.ps1 -CheckUpdate                   look for a newer release, download it and install it ("Update Tropico 4
#                                            Megamod.cmd"; the game may be running: it is saved, closed and started again)
#   setup.ps1 -Update                        install, keeping the choice of parts that is there (what an update runs)
#   setup.ps1 -Music                         open the folder for your own music and make the songs in it ready
#                                            for the game ("Add Your Own Music.cmd"; with -Apply: no questions)
#   -Game "D:\Games\Tropico 4"               the game folder, if it is not found by itself
#   -Language de                             the language of Setup's own texts: en fr de it es pl ko ja ru zh ar.
#                                            Without it, Windows' display language; English if there is no text for that.
#                                            The texts are in scripts\lang, one file a language, line for line.
#
# How it finds the game: the folder it lies in (or the ones above that), then what GOG, Steam and Windows' own list of
# installed programs say, then the usual game folders on every drive. If there is no game in any of them it opens a
# window in which you point at Tropico4.exe; you can also type the path.
#
# What it does, in short:
#   * copies the mod's script files (mod\*.lua) into the game folder: game\core, Packs\boot\persist\Game\Game\core
#     and <DLC>\game\core for every DLC pack that is installed. The game reads loose script files from there.
#     No .hpk archive and no original game file is opened for writing.
#   * part "exe" only: has patch-exe.ps1 change nineteen small places in Tropico4.exe, after a checked backup copy
#     (megamod\backup\Tropico4.exe.original). Switching the part off puts the original bytes back.
#   * part "paint" only: has paint.ps1 read the apartment textures and material tables from your game and write
#     nine new files into Materials and textures in the game folder. Switching the part off deletes them.
#   * a file it would overwrite or delete that is not identical to its own copy is first kept in
#     megamod\backup\replaced-<date>-<time>\.
#   * writes megamod\what-was-changed.txt in the game folder: every file added, every folder made, the state of
#     the exe, and how to put it all back by hand.
param(
    [string] $Game = "",
    [switch] $Apply,
    [string] $Parts = "",
    [switch] $Uninstall,
    [switch] $NoSpare,
    [switch] $Music,
    [switch] $CheckUpdate,
    [switch] $Update,
    [string] $From = "",        # -CheckUpdate: take this zip as the newest release (for tests)
    [switch] $Status,
    [string] $Language = "",
    [string] $UserData = ""     # set by Setup itself when it starts again as administrator: the player's own %APPDATA%
)
$ErrorActionPreference = "Stop"
if ($ExecutionContext.SessionState.LanguageMode -ne "FullLanguage") {
    Write-Host ""
    Write-Host " This computer only allows PowerShell scripts a few harmless commands, and Setup needs more than those."
    Write-Host " Nothing was changed. You can install by hand: see ""Installing by hand"" in README.txt."
    exit 1
}
# ---- Setup's own words ----
# lang\English.txt holds the texts as they stand in this script, one a line; every other file there has the same lines
# in its language. A missing file, a file with another number of lines or a line that does not fit: English.
$Languages = [ordered]@{ en = "English"; fr = "French"; de = "German"; it = "Italian"; es = "Spanish"; pl = "Polish"; ko = "Koreana"; ja = "Japanese"; ru = "Russian"; zh = "Chinese"; ar = "Arabic" }
function Read-Words([string] $code) {
    $words = @{}
    try {
        $dir = Join-Path $PSScriptRoot "lang"
        $en = [IO.File]::ReadAllLines((Join-Path $dir "English.txt"), [Text.Encoding]::UTF8)
        $own = [IO.File]::ReadAllLines((Join-Path $dir ($Languages[$code] + ".txt")), [Text.Encoding]::UTF8)
        if ($en.Count -eq $own.Count) { for ($i = 0; $i -lt $en.Count; $i++) { if ($own[$i].Trim() -ne "") { $words[$en[$i]] = $own[$i] } } }
    } catch { $words = @{} }
    return $words
}
function Which-Language([string] $asked) {
    $a = $asked.Trim()
    foreach ($k in $Languages.Keys) { if ($a -eq $k -or $a -eq $Languages[$k]) { return $k } }
    try { $own = (Get-UICulture).TwoLetterISOLanguageName } catch { $own = "en" }
    if ($Languages.Contains($own)) { return $own }
    return "en"
}
$script:Tongue = Which-Language $Language
$script:Failed = 0     # parts that could not be done (the exit code says so, in any language)
$script:FileWords = if ($script:Tongue -eq "en") { @{} } else { Read-Words $script:Tongue }     # for text files
# Windows' console windows draw Arabic with the letters apart and the lines backwards. So in Arabic the screen stays
# English; the record of changes is written in Arabic, and the menu is explained on a sheet that Notepad shows.
$script:Words = if ($script:Tongue -eq "ar") { @{} } else { $script:FileWords }                        # for the screen
# a line of Arabic in a text file starts from the right
function Right-To-Left([string] $line) { if ($line -match "[\u0600-\u06FF]") { return ([string] [char] 0x200F) + $line }; return $line }
# the text in the player's language, with {0}, {1}, ... filled in
function L([string] $english) {
    $t = $script:Words[$english]
    if (-not $t) { $t = $english }
    if ($args.Count -eq 0) { return $t }
    try { return ($t -f $args) } catch { return ($english -f $args) }
}
# A whole paragraph on the screen, broken to the width of the window. Chinese and Japanese break between any two
# characters (but not before a closing mark); everything else at spaces.
function Say-P([string] $text, [string] $indent = " ") {
    $width = 100
    try { $width = [Math]::Max(60, [Math]::Min(108, [Console]::WindowWidth - 2)) } catch { }
    $cjk = "\u2E80-\u303F\u3040-\u30FF\u3400-\u9FFF\uFF00-\uFF60"
    $close = "\u3001\u3002\u300D\u300F\uFF09\uFF0C\uFF0E\uFF1A\uFF1B\uFF1F\uFF01"
    $line = ""; $long = 0
    foreach ($m in [regex]::Matches($text, "[$cjk][$close]*|[^\s$cjk]+[$close]*|\s+")) {
        $w = $m.Value
        $n = 0
        foreach ($c in $w.ToCharArray()) { $n += if ([int] $c -ge 0x2E80) { 2 } else { 1 } }
        if ($w.Trim() -eq "") { if ($line -ne "") { $line += " "; $long++ }; continue }
        if ($long + $n -gt $width - $indent.Length -and $line -ne "") { Write-Host ($indent + $line.TrimEnd()); $line = ""; $long = 0 }
        $line += $w; $long += $n
    }
    if ($line -ne "") { Write-Host ($indent + $line.TrimEnd()) }
}

if ($UserData -ne "" -and (Test-Path -LiteralPath $UserData -PathType Container)) { $env:APPDATA = $UserData }
$Version = "7"
$HomeName = "megamod"                      # the mod's own folder inside the game folder
$Root = Split-Path $PSScriptRoot -Parent            # the megamod folder this script belongs to
$Patcher = Join-Path $PSScriptRoot "patch-exe.ps1"
$Painter = Join-Path $PSScriptRoot "paint.ps1"
$Shader = Join-Path $PSScriptRoot "night-shaders.ps1"
$Interactive = -not ($Apply -or $Uninstall -or $Status -or $Update)

$PartList = @(
    [pscustomobject]@{ Key = "ui";       File = "ui4k.lua";      Text = (L "Bigger interface on high-resolution screens (adds Options > Visuals > UI Size)"); Plain = "Bigger interface on high-resolution screens (adds Options > Visuals > UI Size)" },
    [pscustomobject]@{ Key = "cursor";   File = "t4cursor.lua";  Text = (L "Bigger mouse cursor, with a shadow (adds Options > General > Cursor Size, Cursor Shadow)"); Plain = "Bigger mouse cursor, with a shadow (adds Options > General > Cursor Size, Cursor Shadow)" },
    [pscustomobject]@{ Key = "graphics"; File = "t4gfx.lua";     Text = (L "Graphics: high detail from the first start, longer view distance, sharper shadows, softer and rarer lightning"); Plain = "Graphics: high detail from the first start, longer view distance, sharper shadows, softer and rarer lightning" },
    [pscustomobject]@{ Key = "startup";  File = "t4start.lua";  Also = "_t4keep.lua"; Text = (L "Start-up: no clicking through the logos, less stutter, starts at your screen's resolution"); Plain = "Start-up: no clicking through the logos, less stutter, starts at your screen's resolution" },
    [pscustomobject]@{ Key = "roads";    File = "t4roads.lua";   Text = (L "Roads: fewer 'terrain is unsuitable' refusals"); Plain = "Roads: fewer 'terrain is unsuitable' refusals" },
    [pscustomobject]@{ Key = "traffic";  File = "t4traffic.lua"; Text = (L "Traffic: cars keep junctions clear, fewer jams"); Plain = "Traffic: cars keep junctions clear, fewer jams" },
    [pscustomobject]@{ Key = "people";   File = "t4people.lua";  Text = (L "Almanac: a People in Need page that counts who is without a home, work, food, care, safety"); Plain = "Almanac: a People in Need page that counts who is without a home, work, food, care, safety" },
    [pscustomobject]@{ Key = "citizens"; File = "t4citizens.lua"; Also = "t4citizens_lang.lua"; Text = (L "Citizens: far more thoughts, fitted to each person, and more Caribbean names for new arrivals"); Plain = "Citizens: far more thoughts, fitted to each person, and more Caribbean names for new arrivals" },
    [pscustomobject]@{ Key = "rules";    File = "t4rules.lua";  Also = @("t4walk.lua", "t4touch.lua", "t4fonts.lua", "t4_lang.lua", "t4_rtl.lua"); Text = (L "Pause menu: the game's cheats on one page, Mod Options (presets, rules, graphics, music, fixes), First Person"); Plain = "Pause menu: the game's cheats on one page, Mod Options (presets, rules, graphics, music, fixes), First Person" },
    [pscustomobject]@{ Key = "exe";      File = "Tropico4.exe";  Text = (L "Game program fix: large text without crashes, borderless full screen, roads across painted no-go areas"); Plain = "Game program fix: large text without crashes, borderless full screen, roads across painted no-go areas" },
    [pscustomobject]@{ Key = "paint";    File = "paint.ps1";    Text = (L "Painted apartments: each building gets its own wall color (made from your game's own files)"); Plain = "Painted apartments: each building gets its own wall color (made from your game's own files)" },
    [pscustomobject]@{ Key = "memory";   File = "faultrep.dll"; Text = (L "The game program fix of part 10 without changing Tropico4.exe: one added file, faultrep.dll (GOG and Steam)"); Plain = "The game program fix of part 10 without changing Tropico4.exe: one added file, faultrep.dll (GOG and Steam)" }
)
$LuaParts = @($PartList | Where-Object { $_.Key -ne "exe" -and $_.Key -ne "paint" -and $_.Key -ne "memory" })
$Dll = Join-Path $PSScriptRoot "faultrep.dll"
# The builds faultrep.dll knows, by the time stamp in the program's header (it checks every byte it changes as well).
$DllBuilds = @{ 1433259298 = "GOG 1.06"; 1369838862 = "Steam" }
function Files-Of($part) { return @($part.File) + @($part.Also | Where-Object { $_ }) }     # a part is one script file, or a few
# The script folders of the DLC packs: the pack's own name, except Modern Times (Expansion.hpk), whose folder is "ex".
$AllTrees = @("ex", "Update1", "Megalopolis", "PirateHaven", "Vigilante", "Voodoo", "Propaganda", "EastPoint", "NuclearTakedown")
# The Tropico4.exe builds of GOG this mod knows: as installed, and with the exe part on.
$KnownExe = @{
    "9F033B9D0D66F590CBA67D5141C1F45C1507BCE03409C7E56A793FD517A3732A" = "the GOG version"
    "CE2EAA6565363F0F53E82C421DA386FC901DE67561986048EE87FBD189C616C1" = "the GOG version with this mod's exe part"
    "4534A5B1F188B23D069339E183EEC9A4DC3FA3D2CF73C238DBF644C04ECEA98D" = "the GOG version with an earlier exe part of this mod"
    "90A560896FE46A3EE001620A5CF92814005C20E609D640D1DDD809A664527694" = "the GOG version with an earlier exe part of this mod"
    "C26862766BFB478F7B8EC9B450AA904001C9AEF257993C721ECD8421263A402E" = "the GOG version with an earlier exe part of this mod"
    "3CFC109B78A023BB5C28A0AD7F5E2D2A1D8FA3B19DA01B59D6F339405961FB81" = "the GOG version with an earlier exe part of this mod"
}

function Say([string] $text = "") { Write-Host $text }
function Stop-Setup([string] $text) { Say ""; Say $text; exit 1 }
function Ask([string] $question) { $r = Read-Host $question; if ($null -eq $r) { return "" }; return ([string] $r).Trim() }
function Hash-Of([string] $path) { return (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }
function Is-GameDir([string] $dir) {
    return ($dir -ne "" -and (Test-Path -LiteralPath $dir -PathType Container) -and (Test-Path -LiteralPath (Join-Path $dir "Tropico4.exe") -PathType Leaf))
}

# ---- the player's own music ----
# The game plays .ogg and .wav. Windows can read more kinds and write .wav: that is what is used here, nothing else.
$MusicDir = Join-Path $env:APPDATA ("Tropico 4\" + $HomeName + "\Music")
$MusicOther = @(".mp3", ".m4a", ".aac", ".wma", ".flac", ".aif", ".aiff", ".opus", ".mp4")
function Start-Converter {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    [void] [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
    [void] [Windows.Storage.StorageFolder, Windows.Storage, ContentType = WindowsRuntime]
    [void] [Windows.Media.Transcoding.MediaTranscoder, Windows.Media.Transcoding, ContentType = WindowsRuntime]
    [void] [Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media.MediaProperties, ContentType = WindowsRuntime]
}
function Wait-For($operation, $type) {    # waits for one of Windows' own background jobs and hands back its result
    $all = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq "AsTask" -and $_.GetParameters().Count -eq 1 }
    if ($type) { $m = ($all | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1).MakeGenericMethod($type) }
    else { $m = ($all | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncActionWithProgress`1' } | Select-Object -First 1).MakeGenericMethod([double]) }
    $task = $m.Invoke($null, @($operation))
    [void] $task.Wait(600000)
    if (-not $task.IsCompleted) { throw "it took longer than ten minutes" }
    if ($type) { return $task.Result }
}
function Convert-Song([string] $from, [string] $to) {
    $part = $to + ".part.wav"
    $source = Wait-For ([Windows.Storage.StorageFile]::GetFileFromPathAsync($from)) ([Windows.Storage.StorageFile])
    $folder = Wait-For ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync((Split-Path $to -Parent))) ([Windows.Storage.StorageFolder])
    $target = Wait-For ($folder.CreateFileAsync((Split-Path $part -Leaf), [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])
    try {
        $kind = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateWav([Windows.Media.MediaProperties.AudioEncodingQuality]::High)
        $kind.Audio = [Windows.Media.MediaProperties.AudioEncodingProperties]::CreatePcm(44100, 2, 16)
        $job = Wait-For ((New-Object Windows.Media.Transcoding.MediaTranscoder).PrepareFileTranscodeAsync($source, $target, $kind)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
        if (-not $job.CanTranscode) { throw ("Windows cannot read it (" + $job.FailureReason + ")") }
        Wait-For ($job.TranscodeAsync()) $null
        if ((Get-Item -LiteralPath $part).Length -lt 1000) { throw "nothing came out" }
        Move-Item -LiteralPath $part -Destination $to -Force
    }
    finally { if (Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue } }
}
function Import-Music([bool] $ask) {
    New-Item -ItemType Directory -Force -Path $MusicDir | Out-Null
    Say-P (L "Your own music goes into this folder: {0}" $MusicDir)
    if ($ask) {
        Say-P (L "It opens now. Copy the songs into it that you want to hear in the game, then come back to this window.")
        Say-P (L ".ogg and .wav are ready as they are. From other kinds (.mp3 .m4a .wma .flac) a .wav copy is made here, by Windows itself; it takes about 10 MB of disk space for each minute of music.")
        Start-Process explorer.exe -ArgumentList ('"' + $MusicDir + '"')
        Say ""
        [void] (Ask (" " + (L "When the songs are in the folder, press Enter")))
        Say ""
    }
    $ready = 0; $new = 0; $bad = 0; $started = $false
    foreach ($f in @(Get-ChildItem -LiteralPath $MusicDir -File | Sort-Object Name)) {
        $ext = $f.Extension.ToLower()
        $why = ""
        if ($ext -eq ".ogg" -or $ext -eq ".wav") { $ready++; continue }    # (.wav with 24 bits or in floating point plays too)
        if ($MusicOther -notcontains $ext) { continue }
        $to = Join-Path $MusicDir ($f.BaseName + ".wav")
        # made in an earlier run, or there as .ogg already: that one was counted by itself
        if ((Test-Path -LiteralPath $to) -or (Test-Path -LiteralPath (Join-Path $MusicDir ($f.BaseName + ".ogg")))) { continue }
        Say ("   " + $f.Name + " ...")
        try {
            if (-not $started) { Start-Converter; $started = $true }
            Convert-Song $f.FullName $to
            $new++
        }
        catch {
            $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }
            Say ("      " + (L "not converted: {0}" $e.Message.Trim())); $bad++
        }
    }
    Say ""
    Say-P (L "Songs ready for the game: {0} (made just now: {1})" ($ready + $new) $new)
    if ($bad -gt 0) {
        Say-P (L "Not converted: {0}. A free program such as Audacity or fre:ac can save them as .ogg; put the .ogg in the folder." $bad)
        Say-P (L "Songs bought with copy protection cannot be converted.")
    }
    if ($ready + $new -gt 0) { Say-P (L "In the game: Escape > Mod Options > Music. They play along with the game's songs, or alone.") }
    Say-P (L "To take a song out again, delete it from the folder, and its .wav copy too if one was made.")
}

# ---- where is the game? ----
# What a person may name as the game: its folder, Tropico4.exe itself, or the folder one above. "" if there is no game there.
function Get-GameDir([string] $path) {
    $p = $path.Trim().Trim('"', "'").Trim()
    if ($p -eq "") { return "" }
    try {
        $p = [Environment]::ExpandEnvironmentVariables($p)
        if ((Split-Path $p -Leaf) -eq "Tropico4.exe" -and (Test-Path -LiteralPath $p -PathType Leaf)) { $p = Split-Path $p -Parent }
        foreach ($d in $p, (Join-Path $p "Tropico 4")) {
            if (Is-GameDir $d) {
                $full = (Resolve-Path -LiteralPath $d).ProviderPath
                if ($full.Length -gt 3) { $full = $full.TrimEnd('\') }
                return $full
            }
        }
    }
    catch { }       # (a path Windows cannot make sense of, a drive that is not there)
    return ""
}

# the folder Setup lies in and the ones above it: unzipped into the game folder, or its contents put right beside Tropico4.exe
function Find-Above {
    $d = $Root
    for ($i = 0; $i -lt 4 -and $d; $i++) {
        if (Is-GameDir $d) { return (Get-GameDir $d) }
        $d = Split-Path $d -Parent
    }
    return ""
}

# The usual places on a drive. $roots: "C:\", "D:\", ...
function Get-UsualFolders($roots) {
    $list = @()
    foreach ($r in $roots) {
        foreach ($d in "", "Games", "Spiele", "Juegos", "GOG Games", "GOG", "Games\GOG", "Games\Steam\steamapps\common", "Steam\steamapps\common", "SteamLibrary\steamapps\common",
            "Games\SteamLibrary\steamapps\common", "GOG Galaxy\Games", "Program Files\GOG Galaxy\Games", "Program Files (x86)\GOG Galaxy\Games", "Program Files\Steam\steamapps\common",
            "Program Files (x86)\Steam\steamapps\common", "Program Files\Kalypso", "Program Files (x86)\Kalypso", "Program Files\Kalypso Media", "Program Files (x86)\Kalypso Media",
            "Program Files", "Program Files (x86)") {
            $base = if ($d -eq "") { $r } else { Join-Path $r $d }
            if (Test-Path -LiteralPath $base -PathType Container) {
                foreach ($f in @(Get-ChildItem -LiteralPath $base -Directory -Filter "*Tropico*" -ErrorAction SilentlyContinue)) { $list += $f.FullName }
            }
        }
    }
    return ,$list
}

function Find-Games {
    $found = New-Object System.Collections.ArrayList
    function Add-Candidate([string] $dir) {
        $full = Get-GameDir $dir
        if ($full -ne "" -and $found -notcontains $full) { [void] $found.Add($full) }
    }
    # 1. GOG: every game GOG installed has a registry entry with its folder
    foreach ($base in "HKLM:\SOFTWARE\WOW6432Node\GOG.com\Games", "HKLM:\SOFTWARE\GOG.com\Games") {
        if (Test-Path -LiteralPath $base) {
            foreach ($key in Get-ChildItem -LiteralPath $base -ErrorAction SilentlyContinue) {
                try { Add-Candidate ([string] (Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction Stop).path) } catch { }
            }
        }
    }
    # 2. Steam: each library folder is listed in libraryfolders.vdf
    $steam = @()
    foreach ($pair in @(@("HKCU:\Software\Valve\Steam", "SteamPath"), @("HKLM:\SOFTWARE\WOW6432Node\Valve\Steam", "InstallPath"), @("HKLM:\SOFTWARE\Valve\Steam", "InstallPath"))) {
        try { $steam += [string] (Get-ItemProperty -LiteralPath $pair[0] -ErrorAction Stop).($pair[1]) } catch { }
    }
    $libs = @()
    foreach ($s in $steam) {
        if (-not $s) { continue }
        $s = $s -replace '/', '\'
        $libs += $s
        foreach ($vdf in (Join-Path $s "steamapps\libraryfolders.vdf"), (Join-Path $s "config\libraryfolders.vdf")) {
            if (Test-Path -LiteralPath $vdf) {
                foreach ($line in Get-Content -LiteralPath $vdf -ErrorAction SilentlyContinue) {
                    if ($line -match '^\s*"(?:path|\d+)"\s+"([^"]+)"') { $libs += ($Matches[1] -replace '\\\\', '\') }
                }
            }
        }
    }
    foreach ($lib in $libs) { Add-Candidate ($lib.TrimEnd('\') + "\steamapps\common\Tropico 4") }
    # 3. Windows' list of installed programs (the disc version and other shops are in it too)
    foreach ($base in "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall", "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall",
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall") {
        foreach ($e in @(Get-ItemProperty -Path ($base + "\*") -ErrorAction SilentlyContinue)) {
            if ([string] $e.DisplayName -like "*Tropico 4*" -and $e.InstallLocation) { Add-Candidate ([string] $e.InstallLocation) }
        }
    }
    # 4. the usual game folders on every drive that is built in
    if ($found.Count -eq 0) {
        $roots = @([IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq "Fixed" -and $_.IsReady } | ForEach-Object { $_.RootDirectory.FullName })
        foreach ($d in (Get-UsualFolders $roots)) { Add-Candidate $d }
    }
    return ,@($found)
}

# Windows' own "open a file" window. "" when it was closed, $null when this Windows cannot show one.
function Pick-Exe {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $w = New-Object System.Windows.Forms.OpenFileDialog
        $w.Title = (L "Where is Tropico 4? Open its folder and pick Tropico4.exe")
        $w.Filter = "Tropico 4|Tropico4.exe"
        $w.CheckFileExists = $true
        $front = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true; ShowInTaskbar = $false }     # (or the window may open behind this one)
        try { if ($w.ShowDialog($front) -eq [System.Windows.Forms.DialogResult]::OK) { return $w.FileName } } finally { $front.Dispose(); $w.Dispose() }
        return ""
    }
    catch { return $null }
}

function Ask-Game {
    Say-P (L "Show me where the game is. In the window that opens now, go to your Tropico 4 folder and pick Tropico4.exe.")
    Say-P (L "(Steam: right-click the game in your library, Manage, Browse local files. GOG Galaxy: the game's settings button, Manage installation, Show folder.)")
    $picked = Pick-Exe
    if ($picked) { $g = Get-GameDir $picked; if ($g -ne "") { return $g } }
    if ($null -eq $picked) { Say-P (L "The window could not be opened.") }
    Say ""
    Say-P (L "You can also type or paste the path of the folder that holds Tropico4.exe, or drag the folder into this window, and press Enter. An empty line quits.")
    while ($true) {
        $a = Ask (" " + (L "Tropico 4 folder"))
        if ($a -eq "") { Say-P (L "Nothing was changed."); exit 0 }
        $g = Get-GameDir $a
        if ($g -ne "") { return $g }
        Say-P (L "There is no Tropico4.exe in: {0}" $a) "  "
    }
}

function Choose-Game {
    if ($Game -ne "") {
        $g = Get-GameDir $Game
        if ($g -eq "") { Stop-Setup (L "There is no Tropico4.exe in: {0}" $Game) }
        return $g
    }
    $own = Find-Above
    if ($own -ne "") { return $own }
    $games = Find-Games
    if ($games.Count -eq 1) { return $games[0] }
    if (-not $Interactive) {
        if ($games.Count -eq 0) { Stop-Setup (L "Tropico 4 was not found. Name its folder with -Game.") }
        Stop-Setup ((L "More than one Tropico 4 was found. Name the one you mean with -Game:") + "`r`n  " + ($games -join "`r`n  "))
    }
    if ($games.Count -gt 1) {
        Say-P (L "More than one Tropico 4 was found:")
        for ($i = 0; $i -lt $games.Count; $i++) { Say ("  " + ($i + 1) + "  " + $games[$i]) }
        Say ("  0  " + (L "another one"))
        while ($true) {
            $a = Ask (" " + (L "Which one? Type its number (an empty line quits)"))
            if ($a -eq "") { Say-P (L "Nothing was changed."); exit 0 }
            if ($a -eq "0") { return (Ask-Game) }
            if ($a -match '^\d{1,3}$' -and [int] $a -ge 1 -and [int] $a -le $games.Count) { return $games[[int] $a - 1] }
        }
    }
    Say-P (L "Tropico 4 was not found by itself.")
    return (Ask-Game)
}

# ---- the places the script files go to (paths inside the game folder) ----
function Get-Places([string] $gameDir) {
    $places = @("game\core")
    $notes = @()
    $persist = Join-Path $gameDir "Packs\boot\persist"
    if ((Test-Path -LiteralPath (Join-Path $persist "Game.hpk")) -or (Test-Path -LiteralPath (Join-Path $persist "Game"))) {
        # (With Game.hpk alone this makes a loose folder that holds nothing but the mod's files. Measured on GOG with the game's
        #  own loose folder moved away: the engine adds the folder to what is in the pack, and the game starts as always.)
        $places += "Packs\boot\persist\Game\Game\core"
    }
    else {
        $notes += (L "Packs\boot\persist holds no script pack here, so the start-up copies are left out. This game is laid out differently from the tested one.")
    }
    $trees = @()
    foreach ($dir in (Join-Path $gameDir "dlc"), (Join-Path $env:APPDATA "Tropico 4\dlc")) {
        if (Test-Path -LiteralPath $dir) {
            # the three small DLCs (a few hundred bytes each) hold no scripts
            foreach ($pack in @(Get-ChildItem -LiteralPath $dir -Filter "*.hpk" -File | Where-Object { $_.Length -ge 100000 })) {
                $tree = $pack.BaseName
                if ($tree -eq "Expansion") { $tree = "ex" }
                if ($tree -notmatch '^[A-Za-z0-9_\-]+$') { continue }    # a folder name, nothing else
                if ($trees -notcontains $tree) { $trees += $tree }
            }
        }
    }
    if ($trees.Count -eq 0) {
        $trees = $AllTrees
        $notes += (L "No DLC pack was found in the dlc folder, so every DLC folder the game knows gets a copy.")
    }
    foreach ($t in $trees) { $places += ($t + "\game\core") }
    return [pscustomobject]@{ Places = $places; Trees = $trees; Notes = $notes }
}

# every place a copy may lie in: the places of this install, every known DLC folder, and whatever an earlier run made
function Get-AllPlaces($layout, $state) {
    $all = @($layout.Places) + "Packs\boot\persist\Game\Game\core"
    foreach ($t in $AllTrees) { $all += ($t + "\game\core") }
    # from the state file only what looks like one of this setup's own places
    foreach ($p in @($state.places)) { if ($p -and ([string] $p) -match '^[A-Za-z0-9_\-]+\\game\\core$') { $all += [string] $p } }
    return @($all | Select-Object -Unique)
}

# ---- what this setup remembers between runs (megamod\setup-state.json in the game folder) ----
function Read-State([string] $home4) {
    $state = [pscustomobject]@{ version = ""; places = @(); folders = @(); first = ""; paint = @(); shaders = @(); dll = ""; nospare = $false }
    $file = Join-Path $home4 "setup-state.json"
    if (Test-Path -LiteralPath $file) {
        try {
            $j = Get-Content -LiteralPath $file -Raw | ConvertFrom-Json
            $state.version = [string] $j.version
            $state.places = @($j.places | Where-Object { $_ })
            $state.folders = @($j.folders | Where-Object { $_ -and ([string] $_) -match '^([A-Za-z0-9_\-]+(\\game)?(\\core)?|Packs\\boot\\persist\\Game(\\Game(\\core)?)?)$' })
            $state.first = [string] $j.first
            $state.dll = [string] $j.dll
            $state.nospare = ($j.nospare -eq $true)     # part 10 without the spare faultrep.dll: the player's choice
            $state.shaders = @($j.shaders | Where-Object { $_ -and ([string] $_) -match '^Shaders\\HR\\[A-Za-z0-9_]+\.fx\|[0-9A-F]{64}$' })
            $state.paint = @($j.paint | Where-Object { $_ -and ([string] $_) -match '^(Materials|textures)\\(LightMasks\\)?[A-Za-z0-9_.]+\|[0-9A-F]{64}$' })
        } catch { }
    }
    return $state
}

function Exe-State([string] $exe, [string] $backupDir) {
    $out = @(& $Patcher -Status -Exe $exe -BackupDir $backupDir 2>&1 | ForEach-Object { [string] $_ })
    $state = "unknown"
    if ($out.Count -gt 0 -and $out[0] -match '^Tropico4\.exe is: (original|patched|older patch|partly patched|unknown)') { $state = $Matches[1] }
    $problems = @($out | Where-Object { $_ -match '^\s+problem: ' } | ForEach-Object { ($_ -replace '^\s+problem: ', '') })
    return [pscustomobject]@{ State = $state; Lines = $out; Problems = $problems }
}

# "GOG 1.06", "Steam" or "": is this a Tropico4.exe that faultrep.dll knows
function Dll-Build([string] $exe) {
    try {
        $f = [IO.File]::Open($exe, "Open", "Read", "ReadWrite")
        try {
            $r = New-Object IO.BinaryReader $f
            $f.Position = 0x3C; $f.Position = $r.ReadInt32() + 8
            $stamp = [int] $r.ReadUInt32()
        }
        finally { $f.Close() }
        if ($DllBuilds.ContainsKey($stamp)) { return $DllBuilds[$stamp] }
    } catch { }
    return ""
}

# on (ours) / part (an earlier one of ours) / off (none, or another program's) / n/a
function Memory-State([string] $gameDir, $state) {
    if ((Dll-Build (Join-Path $gameDir "Tropico4.exe")) -eq "") { return "n/a" }
    $there = Join-Path $gameDir "faultrep.dll"
    if (-not (Test-Path -LiteralPath $there)) { return "off" }
    $h = Hash-Of $there
    if ($h -eq (Hash-Of $Dll)) { return "on" }
    if ($h -eq $state.dll) { return "part" }
    return "off"
}

function Set-Memory([string] $gameDir, [string] $home4, $state, [bool] $on) {
    $there = Join-Path $gameDir "faultrep.dll"
    if ($on) {
        if ((Dll-Build (Join-Path $gameDir "Tropico4.exe")) -eq "") { $script:Failed++; return ("memory    " + (L "NOT ADDED: faultrep.dll does not know this Tropico4.exe.")) }
        [void] (Put-File $gameDir $home4 $Dll $there)     # (another program's file of that name is kept aside first)
        $state.dll = Hash-Of $there
        return ("memory    " + (L "on (faultrep.dll added; Tropico4.exe stays as it is)"))
    }
    # only a file Setup put there is taken out again
    if (Test-Path -LiteralPath $there) {
        $h = Hash-Of $there
        if ($h -eq (Hash-Of $Dll) -or $h -eq $state.dll) {
            Remove-Item -LiteralPath $there -Force
            Remove-Item -LiteralPath (Join-Path $gameDir "exe-patch.log") -Force -ErrorAction SilentlyContinue
        }
    }
    $state.dll = ""
    return ("memory    " + (L "off"))
}

# on / off / part (some copies missing or different) for each script part, from the files that are really there
function Part-State([string] $gameDir, $layout, $allPlaces, [string] $file, [string] $master) {
    $have = 0; $good = 0
    foreach ($p in $allPlaces) { if (Test-Path -LiteralPath (Join-Path (Join-Path $gameDir $p) $file)) { $have++ } }
    if ($have -eq 0) { return "off" }
    $want = Hash-Of $master
    foreach ($p in $layout.Places) {
        $f = Join-Path (Join-Path $gameDir $p) $file
        if ((Test-Path -LiteralPath $f) -and (Hash-Of $f) -eq $want) { $good++ }
    }
    if ($good -eq $layout.Places.Count) { return "on" }
    return "part"
}

# ---- painted apartments: files made from the game's own ----
# what was written, as path -> SHA-256
function Get-Painted($state) {
    $h = @{}
    foreach ($line in @($state.paint)) { $p = ([string] $line).Split('|'); if ($p.Count -eq 2) { $h[$p[0]] = $p[1] } }
    return $h
}
# does the game's loose material table name this part's masks? (written by this setup or an earlier one, or copied by hand)
function Paint-Mark([string] $gameDir) {
    $f = Join-Path $gameDir "Materials\Structures.mtlbin.strings"
    return ((Test-Path -LiteralPath $f) -and [IO.File]::ReadAllText($f).Contains("textures/74340000000000000000000000000001.dds"))
}
# are there files of this part in the game, written by this setup or copied by hand?
function Has-Paint([string] $gameDir, $state) {
    if ((Get-Painted $state).Count -gt 0) { return $true }
    return (Paint-Mark $gameDir)
}
# Another mod's files where this part's would go. Those are never overwritten and never deleted. A file is this part's own
# if it is the one Setup wrote (its hash is remembered), if it is one of the two masks (nobody else has files of that
# name), or if the material table beside it names the masks: an earlier paint, also one copied by hand or one whose
# record is lost. A wall picture that Setup wrote and that somebody replaced afterwards is the other mod's.
$PaintSheets = @("textures\f858e51b9931f0d7aeba1bcdc82af292.dds", "textures\75fca086d20d7f5a9eccc55548c9e9e5.dds")
function Paint-Others([string] $gameDir, $state) {
    $made = Get-Painted $state
    $mark = Paint-Mark $gameDir
    $others = @()
    foreach ($rel in @(& $Painter -Game $gameDir -List)) {
        $f = Join-Path $gameDir $rel
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { continue }
        if ($rel -like "textures\7434*" -or $rel -like "textures\LightMasks\t4*") { continue }
        if ($made[$rel] -eq (Hash-Of $f)) { continue }
        if ($mark -and -not ($made.ContainsKey($rel) -and $PaintSheets -contains $rel)) { continue }
        $others += $rel
    }
    return $others
}
function Paint-State([string] $gameDir, $state) {
    $files = @(& $Painter -Game $gameDir -List)
    $have = @($files | Where-Object { Test-Path -LiteralPath (Join-Path $gameDir $_) })
    if ($have.Count -eq 0) { return "off" }
    if (@(Paint-Others $gameDir $state).Count -gt 0) { return "n/a" }
    if (-not (Has-Paint $gameDir $state)) { return "off" }
    $made = Get-Painted $state
    foreach ($rel in $files) {
        $f = Join-Path $gameDir $rel
        if (-not (Test-Path -LiteralPath $f) -or $made[$rel] -ne (Hash-Of $f)) { return "part" }
    }
    return "on"
}
function Set-Paint([string] $gameDir, [string] $home4, $state, [bool] $on) {
    $others = @(Paint-Others $gameDir $state)
    if ($on) {
        # (not a failure of the run: the other parts go in, and the menu says why this one is left out)
        if ($others.Count -gt 0) { return ("paint     " + (L "NOT ADDED: another mod's files are in the way, and Setup leaves them alone: {0}" ($others -join ", "))) }
        $temp = Join-Path $home4 "painting"
        try {
            $files = @(& $Painter -Game $gameDir -Out $temp)
            $lines = @()
            foreach ($rel in $files) {
                [void] [IO.Directory]::CreateDirectory((Split-Path (Join-Path $gameDir $rel) -Parent))
                [void] (Put-File $gameDir $home4 (Join-Path $temp $rel) (Join-Path $gameDir $rel))
                $lines += ($rel + "|" + (Hash-Of (Join-Path $gameDir $rel)))
            }
            $state.paint = @($lines)
            return ("paint     " + (L "on (files made from this game's own: {0})" $files.Count))
        }
        catch { $script:Failed++; return ("paint     " + (L "NOT CHANGED: {0}" $_.Exception.GetBaseException().Message)) }
        finally { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
    }
    if (-not (Has-Paint $gameDir $state)) { return ("paint     " + (L "off")) }
    $made = Get-Painted $state
    $n = 0
    foreach ($rel in @(& $Painter -Game $gameDir -List)) {
        $f = Join-Path $gameDir $rel
        if (-not (Test-Path -LiteralPath $f)) { continue }
        if ($others -contains $rel) { continue }     # another mod's file: it stays
        if ($made[$rel] -ne (Hash-Of $f)) { Keep-Aside $gameDir $home4 $f }
        Remove-Item -LiteralPath $f -Force
        $n++
    }
    foreach ($d in "Materials", "textures\LightMasks", "textures") {
        $full = Join-Path $gameDir $d
        if ((Test-Path -LiteralPath $full -PathType Container) -and -not (Get-ChildItem -LiteralPath $full -Force | Select-Object -First 1)) { Remove-Item -LiteralPath $full }
    }
    $state.paint = @()
    return ("paint     " + (L "off (files removed: {0})" $n))
}

# ---- night shaders: five of the game's shaders with a few lines changed, made from the player's own (graphics part).
# The fifth draws the menus: it reads the UI brightness and contrast (mod\t4gfx.lua) ----
# The game reads loose shaders only when it has no ready-made ones, so Packs\ShaderCache.hpk is renamed (and back). The
# shaders it has built for itself (%APPDATA%) are thrown away whenever these change; it builds them again.
$ShaderMark = "Tropico 4 Megamod"
function Get-Shaded($state) {
    $h = @{}
    foreach ($line in @($state.shaders)) { $p = ([string] $line).Split('|'); if ($p.Count -eq 2) { $h[$p[0]] = $p[1] } }
    return $h
}
function Forget-ShaderCache {
    Remove-Item (Join-Path $env:APPDATA "Tropico 4\ShaderCache\shaders.*.hpk"), (Join-Path $env:APPDATA "Tropico 4\ShaderCache\shaders.*.hpk.keep") -Force -ErrorAction SilentlyContinue
}
function Set-Shaders([string] $gameDir, [string] $home4, $state, [bool] $on) {
    $cache = Join-Path $gameDir "Packs\ShaderCache.hpk"
    $aside = $cache + ".aside"
    $made = Get-Shaded $state
    $temp = Join-Path $home4 "shading"
    try {
        $rels = @(& $Shader -Game $gameDir -List)
        # another mod's shaders (without this mod's mark in them) are never overwritten and never deleted
        $others = @($rels | Where-Object { $f = Join-Path $gameDir $_; (Test-Path -LiteralPath $f) -and -not [IO.File]::ReadAllText($f).Contains($ShaderMark) })
        if ($on) {
            # (not a failure of the run: the other parts go in)
            if ($others.Count -gt 0) { return ("night     " + (L "NOT ADDED: another mod's files are in the way, and Setup leaves them alone: {0}" ($others -join ", "))) }
            $files = @(& $Shader -Game $gameDir -Out $temp)     # (all of them, or none: it stops if the game's are not known)
            [void] [IO.Directory]::CreateDirectory((Join-Path $gameDir "Shaders\HR"))
            $lines = @()
            $changed = $false
            foreach ($rel in $files) {
                $src = Join-Path $temp $rel
                $dst = Join-Path $gameDir $rel
                $lines += ($rel + "|" + (Hash-Of $src))
                if (Test-Path -LiteralPath $dst) {
                    if ((Hash-Of $dst) -eq (Hash-Of $src)) { continue }
                    if ($made[$rel] -eq (Hash-Of $dst)) { Remove-Item -LiteralPath $dst -Force }     # (an earlier one of this mod's)
                }
                [void] (Put-File $gameDir $home4 $src $dst)
                $changed = $true
            }
            if (Test-Path -LiteralPath $cache) {
                # (both there: a repair of the game brought its ready-made shaders back. The newer ones are the ones to keep.)
                if (Test-Path -LiteralPath $aside) {
                    if ((Hash-Of $aside) -eq (Hash-Of $cache)) { Remove-Item -LiteralPath $aside -Force }
                    else { Move-Item -LiteralPath $aside -Destination ($aside + ".old") -Force }
                }
                Move-Item -LiteralPath $cache -Destination $aside
                $changed = $true
            }
            if ($changed) { Forget-ShaderCache }
            $state.shaders = @($lines)
            return ("night     " + (L "on (shaders made from this game's own: {0})" $files.Count))
        }
        $n = 0
        foreach ($rel in $rels) {
            $f = Join-Path $gameDir $rel
            if (-not (Test-Path -LiteralPath $f) -or $others -contains $rel) { continue }
            if ($made[$rel] -ne (Hash-Of $f)) { Keep-Aside $gameDir $home4 $f }
            Remove-Item -LiteralPath $f -Force
            $n++
        }
        foreach ($d in "Shaders\HR", "Shaders") {
            $full = Join-Path $gameDir $d
            if ((Test-Path -LiteralPath $full -PathType Container) -and -not (Get-ChildItem -LiteralPath $full -Force | Select-Object -First 1)) { Remove-Item -LiteralPath $full }
        }
        if ($others.Count -eq 0) {
            # (back whenever it is still set aside, also when the shader files were deleted by hand and the note of them is lost)
            $back = (Test-Path -LiteralPath $aside) -and -not (Test-Path -LiteralPath $cache)
            if ($back) { Move-Item -LiteralPath $aside -Destination $cache }
            if ($back -or $n -gt 0 -or $made.Count -gt 0) { Forget-ShaderCache }
        }
        $state.shaders = @()
        return ("night     " + (L "off (files removed: {0})" $n))
    }
    # (not counted as a failed run: a game whose shaders are not the known ones goes without this, and has everything else)
    catch { return ("night     " + (L "NOT CHANGED: {0}" $_.Exception.GetBaseException().Message)) }
    finally { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
}

# ---- updates ----
$Releases = "https://api.github.com/repos/emulable/tropico-4-megamod/releases/latest"
function Game-Processes([string] $gameDir) {
    $exe = Join-Path $gameDir "Tropico4.exe"
    return @(Get-Process -Name Tropico4 -ErrorAction SilentlyContinue | Where-Object { -not $_.HasExited -and (-not $_.Path -or $_.Path -eq $exe) })
}
# Asks the running game (the mod's t4rules.lua watches for the file) to save the city and close. Returns the save's
# name, "-" if no city was being played, "" if it did not happen.
function Close-Game([string] $gameDir) {
    $dir = Join-Path $env:APPDATA "Tropico 4\megamod"
    [void] [IO.Directory]::CreateDirectory($dir)
    $ready = Join-Path $dir "update-ready.txt"
    Remove-Item -LiteralPath $ready -Force -ErrorAction SilentlyContinue
    [IO.File]::WriteAllText((Join-Path $dir "update-request.txt"), "save and close")
    Say-P (L "Saving your city and closing the game. If nothing happens, click the game's window once.")
    $until = (Get-Date).AddMinutes(5)
    while (-not (Test-Path -LiteralPath $ready) -and (Get-Date) -lt $until -and @(Game-Processes $gameDir).Count -gt 0) { Start-Sleep -Milliseconds 500 }
    Remove-Item -LiteralPath (Join-Path $dir "update-request.txt") -Force -ErrorAction SilentlyContinue
    if (-not (Test-Path -LiteralPath $ready)) { return "" }
    $save = ([IO.File]::ReadAllText($ready)).Trim()
    Remove-Item -LiteralPath $ready -Force
    if ($save -eq "failed") { return "" }
    $until = (Get-Date).AddSeconds(60)
    while (@(Game-Processes $gameDir).Count -gt 0 -and (Get-Date) -lt $until) { Start-Sleep -Milliseconds 500 }
    # the city is saved: a game that hangs on its way out may be ended
    foreach ($p in @(Game-Processes $gameDir)) { Stop-Process -Id $p.Id -Force; $p.WaitForExit(10000) | Out-Null }
    return $save
}
function Start-Game([string] $gameDir, [string] $save) {
    if ($save -ne "" -and $save -ne "-") { [IO.File]::WriteAllText((Join-Path $env:APPDATA "Tropico 4\megamod\update-resume.txt"), $save) }
    Say-P (L "Starting the game again.")
    if ($gameDir -like "*\steamapps\*") { Start-Process "steam://rungameid/57690" }
    else { Start-Process -FilePath (Join-Path $gameDir "Tropico4.exe") -WorkingDirectory $gameDir }
}
function Update-Mod([string] $gameDir, $state) {
    $have = 0; [void] [int]::TryParse($state.version, [ref] $have)
    $work = Join-Path ([IO.Path]::GetTempPath()) ("t4mm-update-" + [Guid]::NewGuid().ToString("N"))
    [void] [IO.Directory]::CreateDirectory($work)
    try {
        $zip = Join-Path $work "release.zip"
        # A player's own address, if the mod's page ever goes: megamod\update-address.txt holds one https line, either
        # a zip of this mod or a list of releases shaped like GitHub's. No file: the mod's own page.
        $address = $Releases
        $own = Join-Path (Join-Path $gameDir $HomeName) "update-address.txt"
        if (Test-Path -LiteralPath $own) {
            $line = ([string] (Get-Content -LiteralPath $own -TotalCount 1)).Trim()
            if ($line -ne "") { $address = $line }
        }
        if ($From -eq "" -and $address -ne $Releases) {
            if ($address -notlike "https://*") { throw ("not an https address: " + $address) }
            Say-P (L "This update comes from an address set in update-address.txt: {0}" $address)
            if ((Ask (" " + (L "What comes from there is a program that will run on this computer. Go on? (Y / N)"))).ToUpper() -ne "Y") { Say-P (L "Nothing was changed."); return }
        }
        if ($From -ne "") { Copy-Item -LiteralPath $From -Destination $zip }
        elseif ($address -like "*.zip") {
            $ProgressPreference = "SilentlyContinue"
            Invoke-WebRequest -Uri $address -OutFile $zip -UseBasicParsing -Headers @{ "User-Agent" = "t4mm-setup" }
        }
        else {
            Say-P (L "Looking for a newer version on GitHub...")
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $rel = Invoke-RestMethod -Uri $address -UseBasicParsing -Headers @{ "User-Agent" = "t4mm-setup" }
            $newest = 0; [void] [int]::TryParse(([string] $rel.tag_name).TrimStart("v"), [ref] $newest)
            if ($newest -le $have) { Say-P (L "You have the newest version ({0}). Nothing was changed." $have); return }
            $asset = @($rel.assets | Where-Object { $_.name -eq ("Tropico-4-Megamod-v" + $newest + ".zip") })[0]
            if (-not $asset -or $asset.browser_download_url -notlike "https://*" -or ($address -eq $Releases -and $asset.browser_download_url -notlike "https://github.com/emulable/tropico-4-megamod/releases/download/*")) { throw ("no download in release " + $rel.tag_name) }
            Say-P (L "Version {0} is out (you have {1}). Downloading it..." $newest $have)
            $ProgressPreference = "SilentlyContinue"
            Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -UseBasicParsing -Headers @{ "User-Agent" = "t4mm-setup" }
            if ($asset.digest -like "sha256:*" -and (Hash-Of $zip) -ne $asset.digest.Substring(7)) { throw "the download does not match the release (checksum)" }
        }
        Expand-Archive -LiteralPath $zip -DestinationPath $work
        $setup = @(Get-ChildItem -LiteralPath $work -Recurse -Filter setup.ps1 | Where-Object { $_.Directory.Name -eq "scripts" })[0]
        if (-not $setup) { throw "the download holds no setup" }
        $theirs = 0
        $m = [regex]::Match([IO.File]::ReadAllText($setup.FullName), '(?m)^\$Version = "(\d+)"')
        if ($m.Success) { $theirs = [int] $m.Groups[1].Value }
        if ($theirs -le $have) { Say-P (L "You have the newest version ({0}). Nothing was changed." $have); return }
        $running = @(Game-Processes $gameDir).Count -gt 0
        $save = ""
        if ($running) {
            if ((Ask (" " + (L "The game is running. Save your city, close the game, update and start it again? (Y / N)"))).ToUpper() -ne "Y") { Say-P (L "Nothing was changed."); return }
            $save = Close-Game $gameDir
            if ($save -eq "") { Say-P (L "The game did not save and close, so nothing was changed. Save your game, quit it, and run this again."); return }
        }
        # the version that is there now is kept, in megamod\previous
        $home4 = Join-Path $gameDir $HomeName
        $previous = Join-Path $home4 "previous"
        Remove-Item -LiteralPath $previous -Recurse -Force -ErrorAction SilentlyContinue
        [void] [IO.Directory]::CreateDirectory($previous)
        Get-ChildItem -LiteralPath $home4 | Where-Object { @("backup", "previous") -notcontains $_.Name } | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $previous -Recurse -Force }
        & (Join-Path $PSHOME "powershell.exe") -NoProfile -ExecutionPolicy Bypass -File $setup.FullName -Update -Game $gameDir -Language $script:Tongue | Out-Host
        if ($LASTEXITCODE -ne 0) { Say-P (L "The update did not go through cleanly. See the lines above.") }
        if ($running) { Start-Game $gameDir $save }
    }
    catch { Say-P (L "The update did not work: {0}" $_.Exception.GetBaseException().Message) }
    finally { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
}

# ---- the folders under their first name ----
# Up to v5 the mod's two folders, in the game folder and in %APPDATA%\Tropico 4, were called "4K UI Scaling". What is
# in one moves to the new name, with the backup of the program and the player's music and fonts. A file that is there
# under both names keeps the new one. An old folder goes only when everything in it has arrived.
function Move-OldFolder([string] $parent) {
    $old = Join-Path $parent "4K UI Scaling"
    $new = Join-Path $parent $HomeName
    if (-not (Test-Path -LiteralPath $old -PathType Container)) { return }
    try {
        if (-not (Test-Path -LiteralPath $new)) {
            try { [IO.Directory]::Move($old, $new); return } catch { }     # (something has it open: copy instead)
        }
        $from = (Resolve-Path -LiteralPath $old).ProviderPath.TrimEnd('\')
        foreach ($f in @(Get-ChildItem -LiteralPath $old -Recurse -File -Force -ErrorAction Stop)) {
            $to = Join-Path $new $f.FullName.Substring($from.Length + 1)
            if (-not (Test-Path -LiteralPath $to)) {
                [void] [IO.Directory]::CreateDirectory((Split-Path $to -Parent))
                Copy-Item -LiteralPath $f.FullName -Destination $to -ErrorAction Stop
            }
        }
        Remove-Item -LiteralPath $old -Recurse -Force -ErrorAction SilentlyContinue
    }
    catch { Say-P (L "The update did not work: {0}" $_.Exception.GetBaseException().Message); exit 1 }
}

# ---- changes ----
$script:Replaced = ""       # folder for files kept aside in this run, made when first needed
$script:Kept = @()
$script:KeptHash = @{}      # what is kept already in this run: an older version of the mod lies in a dozen places, and one copy is enough
function Keep-Aside([string] $gameDir, [string] $home4, [string] $path) {
    if ($script:Replaced -eq "") {
        $script:Replaced = Join-Path (Join-Path $home4 "backup") ("replaced-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
    }
    $rel = $path.Substring($gameDir.Length).TrimStart('\')
    $hash = Hash-Of $path
    if ($script:KeptHash.ContainsKey($hash)) {
        $note = "  " + $rel + "   is the same file as   " + $script:KeptHash[$hash]
        Add-Content -LiteralPath (Join-Path $script:Replaced "the-same-in-other-places.txt") -Value $note -Encoding UTF8
        return
    }
    $dst = Join-Path $script:Replaced $rel
    New-Item -ItemType Directory -Force -Path (Split-Path $dst -Parent) | Out-Null
    Copy-Item -LiteralPath $path -Destination $dst -Force
    if ((Hash-Of $dst) -ne $hash) { throw ("could not keep a copy of " + $path) }
    $script:KeptHash[$hash] = $rel
    $script:Kept += $rel
}

function Make-Folder([string] $gameDir, [string] $rel, $made) {
    # makes game-relative folder $rel and notes every level that did not exist before
    $parts = $rel -split '\\'
    $cur = ""
    foreach ($p in $parts) {
        $cur = if ($cur -eq "") { $p } else { $cur + "\" + $p }
        $full = Join-Path $gameDir $cur
        if (-not (Test-Path -LiteralPath $full)) {
            New-Item -ItemType Directory -Path $full | Out-Null
            if ($made -notcontains $cur) { [void] $made.Add($cur) }
        }
    }
}

function Put-File([string] $gameDir, [string] $home4, [string] $src, [string] $dst) {
    if (Test-Path -LiteralPath $dst) {
        if ((Hash-Of $dst) -eq (Hash-Of $src)) { return $false }
        Keep-Aside $gameDir $home4 $dst
    }
    Copy-Item -LiteralPath $src -Destination $dst -Force
    if ((Hash-Of $dst) -ne (Hash-Of $src)) { throw ("the copy of " + $src + " in " + $dst + " does not match") }
    return $true
}

function Remove-EmptyFolders([string] $gameDir, $allPlaces) {
    # only folders that the script files go to, their parents inside the game folder, and only when empty
    $cands = @()
    foreach ($p in $allPlaces) {
        $cands += $p
        $cands += (Split-Path $p -Parent)
        if ($p -match '^[^\\]+\\game\\core$' -and $p -ne "game\core") { $cands += ($p -split '\\')[0] }
        if ($p -like "Packs\*") { $cands += "Packs\boot\persist\Game" }
    }
    foreach ($c in @($cands | Select-Object -Unique | Sort-Object { $_.Length } -Descending)) {
        $full = Join-Path $gameDir $c
        if ((Test-Path -LiteralPath $full -PathType Container) -and -not (Get-ChildItem -LiteralPath $full -Force | Select-Object -First 1)) {
            Remove-Item -LiteralPath $full
        }
    }
}

function Write-Record([string] $gameDir, [string] $home4, $layout, $allPlaces, $state, [string] $action) {
    $exe = Join-Path $gameDir "Tropico4.exe"
    $backupDir = Join-Path $home4 "backup"
    $es = Exe-State $exe $backupDir
    $files = @()
    foreach ($p in $allPlaces) {
        foreach ($part in $LuaParts) {
            foreach ($file in (Files-Of $part)) { if (Test-Path -LiteralPath (Join-Path (Join-Path $gameDir $p) $file)) { $files += ($p + "\" + $file) } }
        }
    }
    $folders = @($state.folders | Where-Object { $_ -and (Test-Path -LiteralPath (Join-Path $gameDir $_)) })
    $backups = @()
    if (Test-Path -LiteralPath $backupDir) { $backups = @(Get-ChildItem -LiteralPath $backupDir -File | Where-Object { $_.Name -like "Tropico4.exe.original*" }) }
    $asides = @()
    if (Test-Path -LiteralPath $backupDir) { $asides = @(Get-ChildItem -LiteralPath $backupDir -Directory | Where-Object { $_.Name -like "replaced-*" }) }
    $t = @()
    $screen = $script:Words
    $script:Words = $script:FileWords
    $t += (L "Tropico 4 Megamod, version {0} - what was changed in this game folder" $Version)
    $t += "=" * $t[0].Length
    $t += (L "Written by Tropico 4 Megamod Setup on {0} after: {1}" (Get-Date -Format "yyyy-MM-dd HH:mm") $action)
    if ($state.first) { $t += (L "First installed: {0}" $state.first) }
    $t += (L "Game folder: {0}" $gameDir)
    $t += ""
    $t += (L "SCRIPT FILES ADDED ({0})" $files.Count)
    $t += "  " + (L "The game reads loose script files from these folders. Each of the mod's files is there several times because the game loads its scripts twice at start-up, and from a different folder for each DLC set.")
    if ($files.Count -eq 0) { $t += "  " + (L "none") }
    foreach ($f in $files) { $t += "  " + $f }
    $t += ""
    $t += (L "FOLDERS MADE BY SETUP ({0})" $folders.Count)
    if ($folders.Count -eq 0) { $t += "  " + (L "none") }
    foreach ($f in $folders) { $t += "  " + $f }
    $t += ""
    $t += (L "PAINTED APARTMENTS (files made from your game's own; delete them to have the game's walls back)")
    $painted = @((Get-Painted $state).Keys)
    if ($painted.Count -eq 0) { $t += "  " + (L "none") }
    foreach ($f in @($painted | Sort-Object)) { $t += "  " + $f }
    $t += ""
    $t += (L "NIGHT SHADERS (made from your game's own; they go out with the graphics part)")
    $shaded = @((Get-Shaded $state).Keys)
    if ($shaded.Count -eq 0) { $t += "  " + (L "none") }
    else {
        foreach ($f in @($shaded | Sort-Object)) { $t += "  " + $f }
        $t += "  " + (L "Packs\ShaderCache.hpk, the game's ready-made shaders, is renamed to ShaderCache.hpk.aside, so that the game builds its shaders from these. It is renamed back when they are taken out.")
    }
    $t += ""
    $t += (L "THE GAME PROGRAM, Tropico4.exe")
    $t += "  " + (L "State now: {0} (SHA-256 {1})" $es.State (Hash-Of $exe))
    if ($es.State -eq "original") { $t += "  " + (L "It is as the game's installer left it, as far as this tool can tell.") }
    if ($es.State -eq "patched" -or $es.State -eq "older patch" -or $es.State -eq "partly patched") {
        $t += "  " + (L "Up to nineteen small places in it are changed: six in the code that draws letters (its work space for one letter is 128 x 256 dots, not 64 x 64), one in the road tool (a switch for the painted no-go areas), three in the code that opens the window (a switch for borderless full screen), three in the code that prepares the picture of the roads (so that they stay visible close to the camera) three in the code that loads shaders (so that the game does not crash when it uses more than 2 GB of memory) and three in the list of lights (so that every building can have its lamps at night).")
    }
    if ($backups.Count -eq 0) { $t += "  " + (L "Backup copy of the original: none in megamod\backup. (Setup makes one when it changes an original exe.)") }
    foreach ($b in $backups) { $t += "  " + (L "Backup copy of the original: {0} (SHA-256 {1})" ("megamod\backup\" + $b.Name) (Hash-Of $b.FullName)) }
    $t += ""
    $t += (L "THE SAME FIX IN MEMORY, faultrep.dll")
    if ($state.dll -and (Test-Path -LiteralPath (Join-Path $gameDir "faultrep.dll"))) {
        $t += "  " + (L "faultrep.dll in the game folder was added. The game loads it in place of Windows' crash reporter, passes that on, and makes the changes in memory. It writes exe-patch.log beside itself. Delete both to be rid of it.")
    }
    else { $t += "  " + (L "none") }
    $t += ""
    $t += (L "FILES KEPT ASIDE")
    $t += "  " + (L "A file Setup was about to overwrite or delete that was not identical to its own copy was kept first.")
    if ($asides.Count -eq 0) { $t += "  " + (L "none") }
    foreach ($a in $asides) {
        $t += "  megamod\backup\" + $a.Name + "\"
        foreach ($f in @(Get-ChildItem -LiteralPath $a.FullName -Recurse -File)) { $t += "      " + $f.FullName.Substring($a.FullName.Length + 1) }
    }
    $t += ""
    $t += (L "NOT TOUCHED")
    $t += "  " + (L "Your saved games and settings (%APPDATA%\Tropico 4), every .hpk archive, every other game file.")
    $t += "  " + (L "While the start-up part is on, the mod itself keeps one spare copy of the game's saved shaders: %APPDATA%\Tropico 4\ShaderCache\*.hpk.keep. Uninstall deletes it.")
    $t += "  " + (L "While the start-up part is on, the mod keeps copies of your settings and profile: %APPDATA%\Tropico 4\megamod\backups. Uninstall leaves them.")
    $t += "  " + (L "While the cursor part is on, the mod makes its enlarged cursor pictures in %APPDATA%\Tropico 4\megamod\*.tga, from the game's own. Uninstall deletes them.")
    $t += "  " + (L "While the graphics part is on and sharpening or ambient occlusion is used, the mod keeps its picture effects in %APPDATA%\Tropico 4\megamod\picture_*.fx. Uninstall deletes them.")
    $t += "  " + (L "Music of your own is in %APPDATA%\Tropico 4\megamod\Music. Setup never deletes it, Uninstall neither.")
    $t += "  " + (L "Fonts of your own are in %APPDATA%\Tropico 4\megamod\Fonts. Setup never touches them, Uninstall neither.")
    $t += "  " + (L "The game can only read fonts from its own folder, so the mod puts a copy of each there, Fonts\own-*.ttf, and of the free fonts that come with it (megamod\fonts, each with its licence). Uninstall deletes those copies.")
    $t += "  " + (L "Mods made for this one are in %APPDATA%\Tropico 4\megamod\Add-ons. Setup never touches them, Uninstall neither.")
    $t += "  " + (L "While the people part is on, a game you save carries the page's count (one small table inside the save). Such a save loads without the mod; the game does not read the table then. While the citizens part is on, new arrivals get their names from its lists; they keep them without the mod.")
    $t += "  " + (L "While the rules part is on, the rules picked in the game are written into the game's settings file (DeveloperStorage.lua), and price rules, a held sky and god mode into the games saved meanwhile, by the game itself. Before taking that part out: load the save, choose the preset Recommended in Mod Options, save it again.")
    $t += ""
    $t += (L "HOW TO PUT IT ALL BACK")
    $t += "  " + (L "The easy way: double-click ""Tropico 4 Megamod Setup.cmd"" in this folder and choose U (uninstall).")
    $t += "  " + (L "By hand:")
    $t += "    1. " + (L "Quit the game.")
    $t += "    2. " + (L "Delete the script files listed above. Folders in the second list can go too once they are empty.")
    $t += "    3. " + (L "If the exe is changed: copy megamod\backup\Tropico4.exe.original over Tropico4.exe in the game folder. (GOG Galaxy's ""Verify / Repair"" and Steam's ""Verify integrity of game files"" also bring the original exe back.)")
    $t += "    4. " + (L "If faultrep.dll was added (see above): delete it and exe-patch.log from the game folder.")
    $t += "    5. " + (L "If there are night shaders (see above): delete those files, and rename Packs\ShaderCache.hpk.aside back to ShaderCache.hpk.")
    $t += "    6. " + (L "Delete this megamod folder, and the folder of the same name in %APPDATA%\Tropico 4 if it is there.")
    $t += "  " + (L "If Detail was set to Max, or Visibility Distance or Shadows to Extreme or Maximum, choose a level again in Options > Visuals afterwards: the game does not know those names without the mod.")
    $script:Words = $screen
    $t = @($t | ForEach-Object { Right-To-Left $_ })
    [IO.File]::WriteAllLines((Join-Path $home4 "what-was-changed.txt"), $t, (New-Object Text.UTF8Encoding $true))
}

# $want: hashtable part key -> $true / $false. Returns lines for the screen.
function Invoke-Changes([string] $gameDir, [string] $home4, $layout, $state, $want, [string] $action) {
    $log = @()
    $exe = Join-Path $gameDir "Tropico4.exe"
    $backupDir = Join-Path $home4 "backup"
    $master = Join-Path $Root "mod"
    $allPlaces = Get-AllPlaces $layout $state
    $made = New-Object System.Collections.ArrayList
    foreach ($f in @($state.folders)) { [void] $made.Add([string] $f) }

    # 1. this megamod folder into the game folder, so the game folder holds its own setup, record and backups
    $here = (Resolve-Path -LiteralPath $Root).ProviderPath.TrimEnd('\')
    $sameFolder = ($here -eq $home4)
    if (-not $sameFolder -and (Test-Path -LiteralPath (Join-Path $home4 "scripts\setup.ps1"))) {
        # reached by another name (a link, a mapped drive)? Then a marker written here shows up there.
        $mark = "ui4k-same-" + [Guid]::NewGuid().ToString("N") + ".tmp"
        try { [IO.File]::WriteAllText((Join-Path $here $mark), "x"); $sameFolder = Test-Path -LiteralPath (Join-Path $home4 $mark) } catch { }
        Remove-Item -LiteralPath (Join-Path $here $mark) -Force -ErrorAction SilentlyContinue
    }
    if (-not $sameFolder) {
        New-Item -ItemType Directory -Force -Path (Join-Path $home4 "mod"), (Join-Path $home4 "scripts\lang") | Out-Null
        foreach ($f in "Tropico 4 Megamod Setup.cmd", "Update Tropico 4 Megamod.cmd", "Add Your Own Music.cmd", "Reset Graphics Settings.cmd", "README.txt", "Report a Problem.url") {
            if (Test-Path -LiteralPath (Join-Path $Root $f)) { Copy-Item -LiteralPath (Join-Path $Root $f) -Destination (Join-Path $home4 $f) -Force }
        }
        if (Test-Path -LiteralPath (Join-Path $Root "fonts") -PathType Container) {    # the free fonts that come with the mod, with their licences
            New-Item -ItemType Directory -Force -Path (Join-Path $home4 "fonts") | Out-Null
            Get-ChildItem -LiteralPath (Join-Path $Root "fonts") -File | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $home4 "fonts") -Force }
        }
        $texts = Join-Path $Root "language"    # the game's texts in Chinese, Russian and Arabic (t4_lang.lua reads them there)
        if (Test-Path -LiteralPath $texts -PathType Container) {    # (one a player has changed is kept aside first)
            New-Item -ItemType Directory -Force -Path (Join-Path $home4 "language") | Out-Null
            Get-ChildItem -LiteralPath $texts -Filter "*.lua" -File | ForEach-Object { [void] (Put-File $gameDir $home4 $_.FullName (Join-Path (Join-Path $home4 "language") $_.Name)) }
        }
        foreach ($f in "setup.ps1", "patch-exe.ps1", "paint.ps1", "night-shaders.ps1", "faultrep.dll") { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $f) -Destination (Join-Path (Join-Path $home4 "scripts") $f) -Force }
        $words = Join-Path $PSScriptRoot "lang"
        if (Test-Path -LiteralPath $words -PathType Container) { Get-ChildItem -LiteralPath $words -Filter "*.txt" -File | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $home4 "scripts\lang") -Force } }
        foreach ($part in $LuaParts) {
            foreach ($file in (Files-Of $part)) { [void] (Put-File $gameDir $home4 (Join-Path $master $file) (Join-Path (Join-Path $home4 "mod") $file)) }
        }
        $log += (L "Setup, readme and the mod's files copied to {0}" $home4)
    }

    # 2. the script parts
    foreach ($part in $LuaParts) {
        $files = @(Files-Of $part)
        if ($want[$part.Key]) {
            $n = 0
            foreach ($p in $layout.Places) {
                Make-Folder $gameDir $p $made
                foreach ($file in $files) { if (Put-File $gameDir $home4 (Join-Path $master $file) (Join-Path (Join-Path $gameDir $p) $file)) { $n++ } }
            }
            $log += ("{0,-9} " -f $part.Key) + (L "on (copies written: {0} of {1}; the others were there already)" $n ($layout.Places.Count * $files.Count))
            # A copy from an earlier run in a folder that is not counted now (a DLC pack that has gone, or was not seen
            # this time) is brought up to date too, so that no old version is left to be loaded.
            foreach ($p in $allPlaces) {
                if ($layout.Places -contains $p) { continue }
                foreach ($file in $files) {
                    $f = Join-Path (Join-Path $gameDir $p) $file
                    if (Test-Path -LiteralPath $f) { [void] (Put-File $gameDir $home4 (Join-Path $master $file) $f) }
                }
            }
        }
        else {
            $n = 0
            foreach ($file in $files) {
                $own = Hash-Of (Join-Path $master $file)
                foreach ($p in $allPlaces) {
                    $f = Join-Path (Join-Path $gameDir $p) $file
                    if (Test-Path -LiteralPath $f) {
                        if ((Hash-Of $f) -ne $own) { Keep-Aside $gameDir $home4 $f }
                        Remove-Item -LiteralPath $f -Force
                        $n++
                    }
                }
            }
            $log += ("{0,-9} " -f $part.Key) + (L "off (copies removed: {0})" $n)
            if ($part.Key -eq "startup") {
                Remove-Item (Join-Path $env:APPDATA "Tropico 4\ShaderCache\*.hpk.keep") -ErrorAction SilentlyContinue
            }
            if ($part.Key -eq "cursor" -or $part.Key -eq "rules" -or $part.Key -eq "graphics") {
                # what the part made for itself: the enlarged cursor pictures; the graphics part's picture effects; the
                # rules part's empty land map and its copies of the player's fonts. The player's own folders (music, fonts) go
                # only when there is nothing in them, and so does the folder itself.
                if ($part.Key -eq "rules") {
                    $fonts = Join-Path $gameDir "Fonts"
                    if (Test-Path -LiteralPath $fonts -PathType Container) {
                        Get-ChildItem -LiteralPath $fonts -Filter "own-*" -File -Force | Remove-Item -Force -ErrorAction SilentlyContinue
                        if (@(Get-ChildItem -LiteralPath $fonts -Force).Count -eq 0) { Remove-Item -LiteralPath $fonts -Force -ErrorAction SilentlyContinue }
                    }
                }
                $own4 = Join-Path $env:APPDATA ("Tropico 4\" + $HomeName)
                if (Test-Path -LiteralPath $own4 -PathType Container) {
                    if ($part.Key -eq "cursor") { Remove-Item (Join-Path $own4 "*.tga"), (Join-Path $own4 "source.tmp") -ErrorAction SilentlyContinue }
                    elseif ($part.Key -eq "graphics") { Remove-Item (Join-Path $own4 "picture_*.fx") -ErrorAction SilentlyContinue }
                    else { Remove-Item (Join-Path $own4 "open-land.grid"), (Join-Path $own4 "fonts.txt") -ErrorAction SilentlyContinue }
                    foreach ($d in $MusicDir, (Join-Path $own4 "Fonts"), $own4) {
                        if ((Test-Path -LiteralPath $d) -and @(Get-ChildItem -LiteralPath $d -Force).Count -eq 0) { Remove-Item -LiteralPath $d -Force -ErrorAction SilentlyContinue }
                    }
                }
            }
        }
    }
    Remove-EmptyFolders $gameDir $allPlaces

    $log += Set-Paint $gameDir $home4 $state ([bool] $want["paint"])
    $log += Set-Shaders $gameDir $home4 $state ([bool] $want["graphics"])

    # 3. the game program
    $es = Exe-State $exe $backupDir
    $out = @()
    if ($want["exe"]) {
        if ($es.State -eq "patched") { $log += "exe       " + (L "on (it was changed already)") }
        elseif ($es.State -eq "unknown") {
            $script:Failed++; $log += "exe       " + (L "NOT CHANGED: this Tropico4.exe is not one the tool knows, so it was left alone.")
            foreach ($p in $es.Problems) { $log += "            " + $p }
            $log += "            " + (L "The mod works without this part; see README.txt, ""Without part 10"".")
        }
        else {
            $out = @(& $Patcher -Exe $exe -BackupDir $backupDir 2>&1 | ForEach-Object { [string] $_ })
            if ($LASTEXITCODE -ne 0) { $script:Failed++; $log += "exe       " + (L "NOT CHANGED: the patch tool refused:"); foreach ($l in $out) { $log += "            " + $l } }
            else { $log += "exe       " + (L "on (changed now; backup in megamod\backup)") }
        }
    }
    else {
        if ($es.State -eq "original") { $log += "exe       " + (L "off (it is the original)") }
        elseif ($es.State -eq "unknown") { $log += "exe       " + (L "off (not one the tool knows; left alone)") }
        else {
            $out = @(& $Patcher -Restore -Exe $exe -BackupDir $backupDir 2>&1 | ForEach-Object { [string] $_ })
            if ($LASTEXITCODE -ne 0) { $script:Failed++; $log += "exe       " + (L "NOT RESTORED: the patch tool refused:"); foreach ($l in $out) { $log += "            " + $l } }
            else {
                $log += "exe       " + (L "off (original bytes put back)")
                foreach ($l in $out) { if ($l -match 'identical to the backup') { $log += "            " + $l.Trim() } }
            }
        }
    }

    # 4. the same fix in memory (after part 10, so that a changed exe has been put back first when one replaces the other)
    # Where the file is changed, the DLL is left beside it too, as a spare: it sees the change and does nothing, and it
    # makes the same fix if a repair (GOG Galaxy's, say) puts the original exe back. Another program's file stays.
    $there = Join-Path $gameDir "faultrep.dll"
    $spare = $want["exe"] -and $script:WantSpare -and (Exe-State $exe $backupDir).State -eq "patched" -and (Dll-Build $exe) -ne "" -and
        (-not (Test-Path -LiteralPath $there) -or (Hash-Of $there) -eq (Hash-Of $Dll) -or (Hash-Of $there) -eq $state.dll)
    if ($spare) {
        [void] (Set-Memory $gameDir $home4 $state $true)
        $log += "memory    " + (L "spare (faultrep.dll beside the changed exe; it does nothing unless the original exe comes back)")
    }
    else { $log += Set-Memory $gameDir $home4 $state ([bool] $want["memory"]) }
    if ($want["exe"]) { $state.nospare = -not $script:WantSpare }     # remembered for the next run

    # 5. remember and write the record
    $state.version = $Version
    $state.places = @($allPlaces | Where-Object { Test-Path -LiteralPath (Join-Path $gameDir $_) })
    $state.folders = @($made | Where-Object { Test-Path -LiteralPath (Join-Path $gameDir $_) })
    if (-not $state.first) { $state.first = (Get-Date -Format "yyyy-MM-dd HH:mm") }
    New-Item -ItemType Directory -Force -Path $home4 | Out-Null
    $json = [pscustomobject]@{ version = $state.version; first = $state.first; places = @($state.places); folders = @($state.folders); paint = @($state.paint); shaders = @($state.shaders); dll = $state.dll; nospare = [bool] $state.nospare } | ConvertTo-Json
    [IO.File]::WriteAllText((Join-Path $home4 "setup-state.json"), $json, (New-Object Text.ASCIIEncoding))
    Write-Record $gameDir $home4 $layout $allPlaces $state $action
    if ($script:Kept.Count -gt 0) {
        $log += (L "Files kept aside before overwriting or deleting: {0}, in {1}" $script:Kept.Count $script:Replaced)
    }
    return $log
}

# ---- main ----
if ($Music) {
    Say ""
    Say (" Tropico 4 Megamod - " + (L "your own music"))
    Say ""
    Import-Music (-not $Apply)
    Say ""
    exit 0
}
if (-not (Test-Path -LiteralPath $Patcher)) { Stop-Setup (L "A file of this package is missing: {0}" $Patcher) }
if (-not (Test-Path -LiteralPath $Painter)) { Stop-Setup (L "A file of this package is missing: {0}" $Painter) }
if (-not (Test-Path -LiteralPath $Shader)) { Stop-Setup (L "A file of this package is missing: {0}" $Shader) }
if (-not (Test-Path -LiteralPath $Dll)) { Stop-Setup ((L "A file of this package is missing: {0}" $Dll) + "`r`n " + (L "(A virus scanner may have taken it away.)")) }
foreach ($part in $LuaParts) {
    foreach ($file in (Files-Of $part)) {
        if (-not (Test-Path -LiteralPath (Join-Path (Join-Path $Root "mod") $file))) { Stop-Setup (L "A file of this package is missing: {0}" ("mod\" + $file)) }
    }
}
Say ""
Say (" Tropico 4 Megamod - " + (L "version {0}, setup" $Version))
Say ""
$gameDir = Choose-Game
if (-not $Status) {
    Move-OldFolder $gameDir
    Move-OldFolder (Join-Path $env:APPDATA "Tropico 4")
    # (the first v5 download's updater, which starts this with -Update, writes one note to the old place afterwards if
    # the game was running. It left its own copy in previous. Later updaters write to the new place and need nothing.)
    $was = Join-Path $gameDir ($HomeName + "\previous\scripts\setup.ps1")
    if ($Update -and (Test-Path -LiteralPath $was) -and -not (Select-String -LiteralPath $was -SimpleMatch -Quiet -Pattern '$HomeName = "megamod"')) {
        [void] [IO.Directory]::CreateDirectory((Join-Path $env:APPDATA "Tropico 4\4K UI Scaling"))
    }
}
$home4 = Join-Path $gameDir $HomeName
$exe = Join-Path $gameDir "Tropico4.exe"
$layout = Get-Places $gameDir
$state = Read-State $home4
$allPlaces = Get-AllPlaces $layout $state
if ($CheckUpdate) { Update-Mod $gameDir $state; Say ""; exit 0 }
function Get-Build {
    $b = $KnownExe[(Hash-Of $exe)]
    if (-not $b) { $b = if ((Dll-Build $exe) -eq "Steam") { "the Steam version" } else { "another version" } }
    return (L $b)
}
# Said when Tropico4.exe is not GOG's: Steam's, another version, or changed by something else.
function Say-Untested {
    if ($KnownExe[(Hash-Of $exe)]) { return }
    if ((Dll-Build $exe) -eq "Steam") {
        Say-P (L "NOTE: The Steam version's program file cannot be changed, so part 12 makes the same fix in memory.")
        Say ""
        return
    }
    Say-P (L "NOTE: Your Tropico4.exe isn't one this mod knows. The game program is only changed if every spot in it matches exactly.")
    Say ""
}

function Get-Now {
    $now = @{}
    foreach ($part in $LuaParts) {
        $states = @(Files-Of $part | ForEach-Object { Part-State $gameDir $layout $allPlaces $_ (Join-Path (Join-Path $Root "mod") $_) } | Select-Object -Unique)
        $now[$part.Key] = if ($states.Count -eq 1) { $states[0] } else { "part" }
    }
    $now["paint"] = Paint-State $gameDir $state
    $now["memory"] = Memory-State $gameDir $state
    $es = Exe-State $exe (Join-Path $home4 "backup")
    $now["exe"] = switch ($es.State) { "original" { "off" } "patched" { "on" } "unknown" { "n/a" } default { "part" } }
    # (beside a changed exe, faultrep.dll is only the spare of part 10, not part 12: "spare" if it is there)
    if (($now["exe"] -eq "on" -or $now["exe"] -eq "part") -and $now["memory"] -ne "n/a") { $now["memory"] = if ($now["memory"] -eq "off") { "off" } else { "spare" } }
    return $now
}

function Show-State($now, $want) {
    Say (" " + (L "Game folder: {0}" $gameDir))
    Say (" " + (L "Game program: {0}" (Get-Build)))
    Say-Untested
    Say (" " + (L "DLC script folders here: {0}" ($layout.Trees -join ", ")))
    foreach ($n in $layout.Notes) { Say-P (L "Note: {0}" $n) }
    Say ""
    $i = 0
    $names = @{ "on" = (L "on"); "off" = (L "off"); "part" = (L "part"); "n/a" = (L "n/a"); "spare" = (L "spare") }
    $wide = ($names.Values | Measure-Object -Property Length -Maximum).Maximum
    foreach ($part in $PartList) {
        $i++
        $state1 = if ($names.ContainsKey($now[$part.Key])) { $now[$part.Key] } else { "n/a" }
        $mark = "[" + $names[$state1].PadRight($wide) + "]"
        $line = "  {0,2}  {1}  {2}" -f $i, $mark, $part.Text
        if ($want -and $now[$part.Key] -ne "n/a") {
            $w = if ($want[$part.Key]) { "on" } else { "off" }
            if ($part.Key -eq "memory" -and $want["exe"] -and $script:WantSpare) { $w = "spare" }
            if ($w -ne $now[$part.Key]) { $line += "   -> " + $names[$w] }
        }
        Say $line
    }
    if (@($now.Values | Where-Object { $_ -eq "part" }).Count -gt 0) { Say-P (L "[{0}] = some copies are missing or are another version; Apply puts that right." $names["part"]) "     " }
    if ($now["memory"] -eq "spare" -or ($want -and $want["exe"] -and $script:WantSpare -and $now["memory"] -ne "n/a")) {
        Say-P (L "[{0}] = faultrep.dll lies beside the changed Tropico4.exe as a spare. It does nothing unless a repair puts the original program back. Type 12 to go without it. To use part 12 in place of part 10, switch 10 off first." $names["spare"]) "     "
    }
    if ($now["paint"] -eq "n/a") { Say-P (L "[{0}] at part 11 = another mod's files are in the way, and Setup leaves them alone: {1}" $names["n/a"] (@(Paint-Others $gameDir $state) -join ", ")) "     " }
    if ($now["exe"] -eq "n/a" -and $now["memory"] -ne "n/a") { Say-P (L "[{0}] = this Tropico4.exe cannot be changed in the file. Part 12 does the same without changing it." $names["n/a"]) "     " }
    elseif ($now["exe"] -eq "n/a") { Say-P (L "[{0}] = this Tropico4.exe is not one the tool knows; it is left alone. The mod works without it." $names["n/a"]) "     " }
}

# the menu in the player's own language, for a window that cannot draw it
function Show-Sheet {
    $screen = $script:Words
    $script:Words = $script:FileWords
    try {
        $t = @("Tropico 4 Megamod", "", (L "This window cannot show your language, so Setup's messages on screen are in English. This sheet explains its menu."), "")
        $i = 0
        foreach ($part in $PartList) { $i++; $t += ("{0,2}. " -f $i) + (L $part.Plain) }
        $t += ""
        $t += (L "Type a number to switch a part on or off. Nothing is changed until you choose A.")
        $t += "A = " + (L "apply")
        $t += "U = " + (L "uninstall everything")
        $t += "M = " + (L "add your own music")
        $t += "Q = " + (L "quit, change nothing")
        $t += "G = " + (L "this is the wrong Tropico 4, let me choose the folder")
        $t += ""
        $t += (L "Take every part out again and put the game program back as it was? (Y / N)")
        $t += (L "Tropico 4 is running. Quit the game first, then run this again. Nothing was changed.")
        $file = Join-Path $env:TEMP "Tropico 4 Megamod Setup - menu.txt"
        [IO.File]::WriteAllLines($file, @($t | ForEach-Object { Right-To-Left $_ }), (New-Object Text.UTF8Encoding $true))
        Start-Process notepad.exe -ArgumentList ('"' + $file + '"')
    }
    catch { }
    finally { $script:Words = $screen }
}

$now = Get-Now
if ($Status) { Show-State $now $null; Say ""; exit 0 }

$fresh = (@($LuaParts | Where-Object { $now[$_.Key] -ne "off" }).Count -eq 0) -and ($now["exe"] -ne "on") -and ($now["exe"] -ne "part") -and ($now["paint"] -eq "off" -or $now["paint"] -eq "n/a") -and ($now["memory"] -ne "on") -and ($now["memory"] -ne "part")
$want = @{}
foreach ($part in $PartList) { $want[$part.Key] = if ($fresh) { $true } else { $now[$part.Key] -ne "off" } }
if ($now["exe"] -eq "n/a") { $want["exe"] = $false }
if ($now["paint"] -eq "n/a") { $want["paint"] = $false }        # another mod's files are in its place
if ($now["memory"] -eq "spare") { $want["memory"] = $false }    # the spare belongs to part 10
# Beside a changed exe Setup leaves faultrep.dll as a spare, unless the player chose to go without it (remembered).
$script:WantSpare = (-not $state.nospare) -and (-not $NoSpare)
# Parts 10 and 12 are two ways to the same fix, so only one of them is on: the file is changed where it can be, unless
# the player has chosen the other.
function Only-One {
    if ($now["memory"] -eq "n/a") { $want["memory"] = $false }
    elseif ($now["exe"] -eq "n/a") { if ($fresh) { $want["memory"] = $true } }
    elseif ($fresh) { $want["memory"] = $false }
    if ($want["memory"]) { $want["exe"] = $false }
}
Only-One
$action = ""

if ($Uninstall) {
    if ($fresh -and -not (Test-Path -LiteralPath $home4)) { Say-P (L "Nothing of Tropico 4 Megamod is installed in this game folder. Nothing was changed."); exit 0 }
    foreach ($k in @($want.Keys)) { $want[$k] = $false }; $action = "uninstall"
}
elseif ($Update) {
    $action = "apply (" + ((@($PartList | Where-Object { $want[$_.Key] }) | ForEach-Object { $_.Key }) -join ", ") + ")"
}
elseif ($Apply) {
    if ($Parts -ne "" -and $Parts -ne "all") {
        $asked = @($Parts -split '[,; ]+' | Where-Object { $_ } | ForEach-Object { $_.ToLower() })
        foreach ($a in $asked) { if (@($PartList | Where-Object { $_.Key -eq $a }).Count -eq 0) { Stop-Setup (L "Unknown part: {0}. The parts are: {1}" $a (($PartList | ForEach-Object { $_.Key }) -join " ")) } }
        foreach ($part in $PartList) { $want[$part.Key] = ($asked -contains $part.Key) }
        if ($want["memory"] -and $want["exe"] -and $now["exe"] -ne "n/a") { $want["memory"] = $false; if (-not $NoSpare) { $script:WantSpare = $true } }     # both named: the file, with its spare
    }
    else {      # everything that can be used; of parts 10 and 12, the one that is on already, else the first that works
        foreach ($part in $PartList) { $want[$part.Key] = ($now[$part.Key] -ne "n/a") }
        $want["memory"] = ($now["memory"] -ne "n/a") -and (($now["memory"] -eq "on") -or ($now["memory"] -eq "part") -or ($now["exe"] -eq "n/a"))
        if ($want["memory"]) { $want["exe"] = $false }
    }
    $action = "apply (" + ((@($PartList | Where-Object { $want[$_.Key] }) | ForEach-Object { $_.Key }) -join ", ") + ")"
}
else {
    if ($script:Tongue -eq "ar" -and $script:FileWords.Count -gt 0) { Show-Sheet }
    while ($action -eq "") {
        Show-State $now $want
        Say ""
        if ($fresh) { Say-P (L "Nothing of Tropico 4 Megamod is installed yet. The arrows show what a first install switches on.") }
        Say-P (L "Type a number to switch a part on or off. Nothing is changed until you choose A.")
        Say ("   A = " + (L "apply") + "     U = " + (L "uninstall everything"))
        Say ("   M = " + (L "add your own music") + "     Q = " + (L "quit, change nothing"))
        Say ("   G = " + (L "this is the wrong Tropico 4, let me choose the folder"))
        if ($script:Words.Count -gt 0) { Say "   E = English" }
        $a = (Ask (" " + (L "Your choice"))).ToUpper()
        Say ""
        if ($a -match '^\d{1,2}$' -and [int] $a -ge 1 -and [int] $a -le $PartList.Count) {
            $key = $PartList[[int] $a - 1].Key
            if ($now[$key] -eq "n/a" -and $key -eq "paint") { Say-P (L "That part cannot be used while another mod's files are in its place.") ; Say "" }
            elseif ($now[$key] -eq "n/a") { Say-P (L "That part cannot be used with this Tropico4.exe.") ; Say "" }
            elseif ($key -eq "memory" -and $want["exe"]) { $script:WantSpare = -not $script:WantSpare }     # beside part 10 it is the spare: with it or without
            else {
                $want[$key] = -not $want[$key]
                if ($want[$key] -and $key -eq "exe") { $want["memory"] = $false }
                if ($want[$key] -and $key -eq "memory") { $want["exe"] = $false }
            }
        }
        elseif ($a -eq "A") { $action = "apply (" + ((@($PartList | Where-Object { $want[$_.Key] }) | ForEach-Object { $_.Key }) -join ", ") + ")" }
        elseif ($a -eq "U") {
            $sure = (Ask (" " + (L "Take every part out again and put the game program back as it was? (Y / N)"))).ToUpper()
            if ($sure -eq "Y") { foreach ($k in @($want.Keys)) { $want[$k] = $false }; $action = "uninstall" }
            Say ""
        }
        elseif ($a -eq "M") { Import-Music $true; Say "" }
        elseif ($a -eq "G") {
            $other = Ask-Game
            & $PSCommandPath -Game $other -UserData $UserData -Language $script:Tongue       # (from the top, with the other folder)
            exit $LASTEXITCODE
        }
        elseif ($a -eq "E" -and $script:Tongue -ne "en") {
            & $PSCommandPath -Game $gameDir -UserData $UserData -Language "en"
            exit $LASTEXITCODE
        }
        elseif ($a -eq "Q" -or $a -eq "") { Say-P (L "Nothing was changed."); exit 0 }
    }
}

# (a game that crashed and is still held by a debugger is listed too, but it has ended)
if (Get-Process -Name Tropico4 -ErrorAction SilentlyContinue | Where-Object { -not $_.HasExited }) { Stop-Setup (" " + (L "Tropico 4 is running. Quit the game first, then run this again. Nothing was changed.")) }
# May this window write where the mod's files go? "" or what Windows said. (A folder may be open for writing while one inside it is not.)
function Test-Writing {
    foreach ($rel in @("") + @($layout.Places)) {
        $dir = if ($rel -eq "") { $gameDir } else { Join-Path $gameDir $rel }
        if (-not (Test-Path -LiteralPath $dir -PathType Container)) { continue }
        $probe = Join-Path $dir ("ui4k-write-test-" + [Guid]::NewGuid().ToString("N") + ".tmp")
        try { [IO.File]::WriteAllText($probe, "x"); Remove-Item -LiteralPath $probe -Force }
        catch { return ($dir + ": " + $_.Exception.GetBaseException().Message) }
    }
    return ""
}
# the same work once more, in a window with administrator rights; the choices made here go along
function Get-AdminCall {
    # (PowerShell takes the curly apostrophes for quotes too, so they are doubled with the straight one)
    $q = { "'" + [Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent([string] $args[0]) + "'" }
    $on = @($PartList | Where-Object { $want[$_.Key] } | ForEach-Object { $_.Key })
    $do = if ($action -eq "uninstall" -or $on.Count -eq 0) { "-Uninstall" } else { "-Apply -Parts " + ($on -join ",") }
    # the spare beside part 10 goes along too: both parts named means with it, -NoSpare without
    if ($want["exe"] -and $script:WantSpare -and $on -notcontains "memory") { $on += "memory" }
    if ($do -like "-Apply*") { $do = "-Apply -Parts '" + ($on -join ",") + "'" }
    if ($do -like "-Apply*" -and $want["exe"] -and -not $script:WantSpare) { $do += " -NoSpare" }
    return ("-NoProfile -ExecutionPolicy Bypass -Command ""& " + (& $q $PSCommandPath) + " -Game " + (& $q $gameDir) + " -UserData " + (& $q $env:APPDATA) + " -Language " + $script:Tongue + " " + $do + "; Write-Host ''; [void] (Read-Host " + (& $q ((L "Press Enter to close this window").Replace('"', ""))) + ")""")
}
$refused = Test-Writing
if ($refused -ne "") {
    Say-P (L "Windows does not let this window write to the game folder:")
    Say ("   " + $refused)
    $how = " " + (L "Close it, right-click ""Tropico 4 Megamod Setup.cmd"" and choose ""Run as administrator"".") + "`r`n " +
        (L "If that does not help either, look in Windows Security > Virus & threat protection > Ransomware protection: ""Controlled folder access"" may be guarding the folder. Nothing was changed.")
    $admin = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($Interactive -and -not $admin) {
        if ((Ask (" " + (L "Go on in a new window with administrator rights? Windows will ask you too. (Y / N)"))).ToUpper() -eq "Y") {
            try {
                Start-Process -FilePath (Join-Path $PSHOME "powershell.exe") -Verb RunAs -ArgumentList (Get-AdminCall)
                Say-P (L "The rest happens in the new window. This one can be closed.")
                exit 0
            }
            catch { Say-P (L "That did not work: {0}" $_.Exception.GetBaseException().Message) }
        }
    }
    Stop-Setup $how
}
# Is there room? (every copy of the mod's files, the backup of the program, and what is kept aside)
try {
    $free = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($gameDir))).AvailableFreeSpace
    if ($action -ne "uninstall" -and $free -lt 200MB) { Stop-Setup (" " + (L "There are only {0} MB free on the drive of the game. Setup needs about 200 MB for its backups. Nothing was changed." ([int] ($free / 1MB)))) }
}
catch { }       # (a network folder: Windows does not say)
# Can Tropico4.exe be changed, if it has to be?
if (($now["exe"] -ne "n/a") -and ($want["exe"] -ne ($now["exe"] -eq "on"))) {
    $held = ""
    try {
        if ((Get-Item -LiteralPath $exe -Force).IsReadOnly) { $held = (L "it is marked read-only (right-click it, Properties, and take the tick at Read-only away)") }
        else { ([IO.File]::Open($exe, "Open", "ReadWrite", "None")).Dispose() }
    }
    catch { $held = $_.Exception.GetBaseException().Message }
    if ($held -ne "") {
        Stop-Setup (" " + (L "Tropico4.exe cannot be changed right now: {0}" $held) + "`r`n " +
            (L "If another program is using it (a virus scanner, a debugger, GOG Galaxy or Steam repairing the game), wait for it or close it, and run this again. Or leave part 10 the way it is and use part 12, which changes no file. Nothing was changed."))
    }
}

try { $log = Invoke-Changes $gameDir $home4 $layout $state $want $action }
catch {
    Say-P (L "STOPPED on an error:")
    Say ("   " + $_.Exception.Message)
    Say-P (L "What had been done before it stays done. Run Setup again to finish or to uninstall; files that were replaced, if any, are in megamod\backup in the game folder.")
    exit 1
}
foreach ($l in $log) { Say (" " + $l) }
Say ""
$now = Get-Now
Show-State $now $null
Say ""
Say-P (L "A record of every change, and how to undo it by hand: {0}" (Join-Path $home4 "what-was-changed.txt"))
if ($action -eq "uninstall") {
    Say-P (L "Tropico 4 Megamod is out of the game. The megamod folder in the game folder holds only the record, the setup and the backups now; delete it when you like.")
    Say-P (L "If Detail was on Max, or Visibility Distance or Shadows on Extreme or Maximum, choose a level again in Options > Visuals.")
    if (Test-Path -LiteralPath $MusicDir) { Say-P (L "Your own music was left where it is: {0}" $MusicDir) }
}
else {
    Say-P (L "To change parts or uninstall later: ""Tropico 4 Megamod Setup.cmd"" in {0}" $home4)
    if ($want["ui"]) { Say-P (L "In the game: Options > Visuals > UI Size (100% to 160%). The interface is scaled above 1200 lines.") }
    if ($want["people"]) { Say-P (L "In the game: the almanac's People tab has a new last row and page, People in Need.") }
    if ($want["citizens"]) { Say-P (L "In the game: click a citizen and open the thoughts tab; the bottom line is what is on their mind.") }
    if ($want["rules"]) { Say-P (L "In the game: press Escape for Cheats and Mod Options (try the preset Cozy). Your own music: M in this Setup.") }
}
if ($script:Failed -gt 0 -and (($want["exe"] -and $now["exe"] -ne "on") -or ($want["memory"] -and $now["memory"] -ne "on"))) { exit 2 }
exit 0

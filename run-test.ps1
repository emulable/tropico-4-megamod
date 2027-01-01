# UI4K dev: one automated test run of Tropico 4.
# Installs the harness scripts, launches the game, waits for it to quit itself,
# removes the harness scripts again, then prints the [UI4K] log lines and converts the screenshot.
param(
    [int]$TimeoutSec = 120,
    [string]$LiveDlc = $(if ($env:T4_LIVE_DLC) { $env:T4_LIVE_DLC } else { "NuclearTakedown" }),  # the highest-versioned DLC installed; its script tree is the live one
    [switch]$Bare,                         # run without any file of the mod
    [switch]$NoShim,                       # run without mod\ui4k.lua, for a stock comparison
    [switch]$NoGfx,                        # run without mod\t4gfx.lua (the extra graphics levels)
    [switch]$NoStart,                      # run without mod\t4start.lua (opening screens, saved shaders)
    [switch]$NoRoads,                      # run without mod\t4roads.lua (roads through painted no-go areas)
    [switch]$NoTraffic,                    # run without mod\t4traffic.lua (cars keep junctions clear)
    [switch]$NoCursor,                     # run without mod\t4cursor.lua (larger mouse cursor)
    [switch]$NoPeople,                     # run without mod\t4people.lua (the almanac's People in Need page)
    [switch]$NoCitizens,                   # run without mod\t4citizens.lua (more citizen thoughts and names)
    [switch]$NoRules,                      # run without mod\t4rules.lua, t4walk.lua and t4touch.lua (cheats, Mod Options, first person, touchscreen)
    [switch]$CrashMarker,                  # start as if the last run had crashed (safe-mode marker present)
    [int]$Tail = 0                         # also print the last N lines of the log
)

$game = Split-Path $PSScriptRoot -Parent
$dev = $PSScriptRoot
$appdata = Join-Path $env:APPDATA "Tropico 4"
# First-load (base tree) files need two copies: the engine LISTS game\core from the loose Packs folder
# but OPENS files relative to the game root first.
# The boot harness is named aa_ so it runs before ui4k.lua and can hand it the test settings.
$listDir = Join-Path $game "Packs\boot\persist\Game\Game\core"
$bootList = Join-Path $listDir "aa_ui4k_boot.lua"
$bootDir = Join-Path $game "game\core"
$bootDst = Join-Path $bootDir "aa_ui4k_boot.lua"
$testDir = Join-Path $game "$LiveDlc\game\core"
$testDst = Join-Path $testDir "zz_ui4k_test.lua"
$devDst = Join-Path $testDir "aa_ui4k_dev.lua"
$marker = Join-Path $appdata "cvdata._cl"

# A file named NO-LAUNCHES beside this script keeps every test from starting the game, also one that is queued already.
if (Test-Path (Join-Path $PSScriptRoot "NO-LAUNCHES")) { "NO-LAUNCHES is there: the game is not started."; exit 1 }
# (a process that has ended but is still held by a debugger is listed too; it is no running game)
# T4_OWN_HOME=1: this is a separate copy of the whole game with a settings folder of its own (tools\beside.sh), so
# only a game running from this same folder is in the way.
$ownHome = $env:T4_OWN_HOME -eq "1" -and $env:APPDATA -like "*t4home*"
if (Get-Process -Name Tropico4 -ErrorAction SilentlyContinue | Where-Object { -not $_.HasExited -and -not ($ownHome -and $_.Path -and $_.Path -ne (Join-Path $game "Tropico4.exe")) }) { "Tropico 4 is already running - not starting a test run."; exit 1 }

Remove-Item (Join-Path $appdata "ui4k_shot*.tga"), (Join-Path $dev "last-shot*.png") -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $testDir, $bootDir | Out-Null
Copy-Item (Join-Path $dev "harness\boot.lua") $bootDst -Force
Copy-Item (Join-Path $dev "harness\boot.lua") $bootList -Force
Copy-Item (Join-Path $dev "harness\test.lua") $testDst -Force
Copy-Item (Join-Path $dev "harness\dev.lua") $devDst -Force
# T4_RELOAD_ONLY=1: the mod files go to the DLC tree only (the first entry of each list below), as on an install
# whose base tree takes no loose files; the boot harness is still planted in the base tree.
$lastCopy = if ($env:T4_RELOAD_ONLY -eq "1") { 0 } else { 2 }
# Every file of the mod goes to three places for the run. What is installed there is kept, and put back afterwards.
$off = @()
if ($NoShim) { $off += "ui4k.lua" }
if ($NoGfx) { $off += "t4gfx.lua" }
if ($NoStart) { $off += "t4start.lua" }
if ($NoRoads) { $off += "t4roads.lua" }
if ($NoTraffic) { $off += "t4traffic.lua" }
if ($NoCursor) { $off += "t4cursor.lua" }
if ($NoPeople) { $off += "t4people.lua" }
if ($NoCitizens) { $off += "t4citizens.lua", "t4citizens_lang.lua" }
if ($NoRules) { $off += "t4rules.lua", "t4walk.lua", "t4touch.lua" }
$mods = @(foreach ($f in Get-ChildItem (Join-Path $dev "mod") -Filter "*.lua") {
    $to = @((Join-Path $testDir $f.Name), (Join-Path $bootDir $f.Name), (Join-Path $listDir $f.Name))
    $had = @($to | ForEach-Object { if (Test-Path $_) { , [IO.File]::ReadAllBytes($_) } else { $null } })
    [pscustomobject]@{ File = $f; To = $to; Had = $had }
})
foreach ($m in $mods) {
    Remove-Item $m.To -ErrorAction SilentlyContinue
    if (-not $Bare -and $off -notcontains $m.File.Name) { foreach ($t in @($m.To)[0..$lastCopy]) { Copy-Item $m.File.FullName $t -Force } }
}

$began = Get-Date
$env:T4_TEST = "1"      # the harness does nothing without it, should it ever be left behind in the game folder
try {
    if ($CrashMarker) { [IO.File]::WriteAllBytes($marker, (New-Object byte[] 1024)); "crash marker created before launch" }
    # Quiet mode (environment variable T4_QUIET=1): the test window is kept off-screen and the window that was in
    # front before the launch gets the keyboard back, so a test does not get in the way of whoever is using the PC.
    $quiet = $env:T4_QUIET -eq "1"
    # T4_QUIET_SIZE=3840x2160 (with quiet mode): a true picture of that size in the off-screen window. The harness
    # reads the same variable (harness\boot.lua) and switches the game to it once the main menu is up.
    $quietSize = if ($quiet -and $env:T4_QUIET_SIZE -match '^(\d+)x(\d+)$') { [int]$Matches[1], [int]$Matches[2] } else { $null }
    if ($quiet) {
        Add-Type @'
using System; using System.Runtime.InteropServices;
public class T4Win {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool attach);
    [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
    // a minimised game stands still: put the window back without activating it; true when that was needed
    public static bool Unminimise(IntPtr h) {
        if (!IsIconic(h)) return false;
        ShowWindow(h, 4);
        return true;
    }
    [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
    [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);
    // Gives the window an inside of w x hh real pixels, off-screen. Windows keeps a window with a title bar or a
    // frame smaller than the screen, so both are taken off. Returns the size it had when that was needed.
    public static string Big(IntPtr h, int w, int hh) {
        IntPtr old = SetThreadDpiAwarenessContext(new IntPtr(-4));   // count in real pixels
        try {
            RECT c; if (!GetClientRect(h, out c) || (c.R == w && c.B == hh)) return null;
            int style = GetWindowLong(h, -16);
            SetWindowLong(h, -16, unchecked((int)0x80000000) | (style & ~0x00CF0000));   // popup, without caption and frame
            SetWindowPos(h, new IntPtr(1), -20000, 100, w, hh, 0x0010 | 0x0020);         // no activation, frame changed
            return c.R + "x" + c.B;
        } finally { SetThreadDpiAwarenessContext(old); }
    }
    // true when the window had to be moved
    public static bool KeepOff(IntPtr h) {
        RECT r; if (!GetWindowRect(h, out r)) return false;
        if (r.R < -2000) return false;
        SetWindowPos(h, new IntPtr(1), -9000, 100, 0, 0, 0x0001 | 0x0010);   // no resize, no activation, bottom of the stack
        return true;
    }
    // hands the keyboard back, only if the test window took it
    public static bool GiveBack(IntPtr game, IntPtr to) {
        if (to == IntPtr.Zero || to == game || !IsWindow(to)) return false;
        IntPtr fg = GetForegroundWindow();
        if (fg != game) return false;
        uint pid; uint t = GetWindowThreadProcessId(fg, out pid); uint me = GetCurrentThreadId();
        bool att = AttachThreadInput(me, t, true);
        bool ok = SetForegroundWindow(to);
        if (att) AttachThreadInput(me, t, false);
        return ok;
    }
}
'@
        $front0 = [T4Win]::GetForegroundWindow()
    }
    # A test that crashes must not bring Windows' crash window or a debugger onto the screen: the game inherits this
    # process's error mode (1 + 2 + 0x8000: no such windows), which it does only when it is started without the shell.
    Add-Type -Namespace T4 -Name ErrorMode -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetErrorMode(uint mode);'
    $errorMode = [T4.ErrorMode]::SetErrorMode(0x8003)
    $start = New-Object Diagnostics.ProcessStartInfo (Join-Path $game "Tropico4.exe")
    $start.WorkingDirectory = $game
    $start.UseShellExecute = $false
    $crashDir = Join-Path $appdata "crashes"
    $crashesBefore = @(Get-ChildItem $crashDir -Filter *.crash -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
    $p = [Diagnostics.Process]::Start($start)
    $null = [T4.ErrorMode]::SetErrorMode($errorMode)
    $crashSeen = $null; $crashFile = $null
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $moved = 0; $gaveBack = 0; $restored = 0; $events = @(); $wasInFront = $false
    while (-not $p.HasExited -and $sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
        # the game writes a report when it crashes and then waits with a window of its own: end it instead
        if (-not $crashFile) {
            $crashFile = Get-ChildItem $crashDir -Filter *.crash -ErrorAction SilentlyContinue | Where-Object { $crashesBefore -notcontains $_.Name } | Select-Object -First 1
            if ($crashFile) { $crashSeen = $sw.Elapsed.TotalSeconds }
        } elseif ($sw.Elapsed.TotalSeconds - $crashSeen -gt 4) { break }
        # quiet mode looks more often at the start, so the new window holds the keyboard for a moment only
        Start-Sleep -Milliseconds $(if ($quiet -and $sw.Elapsed.TotalSeconds -lt 10) { 100 } else { 500 })
        if ($quiet -and -not $p.HasExited) {
            try {
                $p.Refresh()
                $h = $p.MainWindowHandle
                if ($h -is [IntPtr] -and $h -ne [IntPtr]::Zero) {
                    if ([T4Win]::Unminimise($h)) { $restored++; $events += "$([int]$sw.Elapsed.TotalSeconds)s minimised" }
                    if ([T4Win]::KeepOff($h)) { $moved++ }
                    if ($quietSize -and $sw.Elapsed.TotalSeconds -gt 5) {
                        $was = [T4Win]::Big($h, $quietSize[0], $quietSize[1])
                        if ($was) { $events += "$([int]$sw.Elapsed.TotalSeconds)s resized from $was" }
                    }
                    if ([T4Win]::GiveBack($h, $front0)) { $gaveBack++ }
                    $inFront = [T4Win]::GetForegroundWindow() -eq $h
                    if ($inFront -and -not $wasInFront) { $events += "$([int]$sw.Elapsed.TotalSeconds)s in front" }
                    $wasInFront = $inFront
                }
            } catch { }
        }
    }
    if ($quiet) { "quiet mode: window moved off-screen $moved times, keyboard handed back $gaveBack times, restored from minimised $restored times" + $(if ($events) { "; " + ($events -join ", ") } else { "" }) }
    if ($crashFile) {
        "GAME CRASHED after $([int]$crashSeen)s; its report: $($crashFile.FullName)"
        if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force; $null = $p.WaitForExit(10000) }
        Remove-Item $marker -ErrorAction SilentlyContinue
        Get-Content $crashFile.FullName | Select-String 'TEST:|Too many|^Address|^Error:|^Remarks|location' | Select-Object -Last 12 | ForEach-Object { "CRASH: " + $_.Line.Trim() }
    }
    elseif ($p.HasExited) {
        Start-Sleep -Milliseconds 500
        if (Test-Path $marker) {
            "GAME CRASHED after $([int]$sw.Elapsed.TotalSeconds)s (it exited without cleaning up) - removing the safe-mode marker"
            Remove-Item $marker -ErrorAction SilentlyContinue
            if ($Tail -eq 0) { $Tail = 25 }
        } else {
            "game quit by itself after $([int]$sw.Elapsed.TotalSeconds)s"
        }
    } else {
        "TIMEOUT after ${TimeoutSec}s - asking the window to close"
        $null = $p.CloseMainWindow()
        $null = $p.WaitForExit(15000)
        if (-not $p.HasExited) {
            "still running - stopping the process"
            Stop-Process -Id $p.Id -Force
            Start-Sleep 1
            # an unclean exit leaves this marker, which would start the game in safe mode next time
            Remove-Item $marker -ErrorAction SilentlyContinue
        }
    }
}
finally {
    Remove-Item $bootDst, $bootList, $testDst, $devDst -ErrorAction SilentlyContinue
    foreach ($m in $mods) {
        Remove-Item $m.To -ErrorAction SilentlyContinue
        for ($i = 0; $i -lt 3; $i++) { if ($null -ne $m.Had[$i]) { [IO.File]::WriteAllBytes($m.To[$i], $m.Had[$i]) } }
    }
    # remove the loose folders again if we were the only thing in them
    foreach ($d in @($testDir, (Split-Path $testDir -Parent), (Join-Path $game $LiveDlc), $bootDir, (Split-Path $bootDir -Parent))) {
        if ((Test-Path $d) -and -not (Get-ChildItem $d -Force)) { Remove-Item $d }
    }
    Remove-Item (Join-Path $game "AppData\ui4k_shot*.tga") -ErrorAction SilentlyContinue
}

"safe-mode marker present: " + (Test-Path $marker)
$log = Get-ChildItem (Join-Path $appdata "logs") | Where-Object { $_.LastWriteTime -ge $began } | Sort-Object LastWriteTime | Select-Object -Last 1
if (-not $log) { "FAILED: the game wrote no log in this run"; exit 1 }     # (or the log of an earlier run would be read for this one)
Copy-Item $log.FullName (Join-Path $dev "last-run.log") -Force
"log: $($log.Name)"
$ms = 0
Get-Content $log.FullName | ForEach-Object {
    if ($_ -match '^\s+@ (\d+),') { $ms = [int]$Matches[1] }
    elseif ($_ -match 'UI4K|\d+ x \d+, \d+ Hz|PlayLogo|Playing finished|BinkOpen|All DLCs mounted|Reloading done|Debug::Done' -or
            (($_ -notmatch 'packed animation') -and (($_ -replace '^\[Console Error\] ', '') -match 'rror|Attempt to|stack traceback'))) {
        $line = $_.Trim(); if ($line.Length -gt 220) { $line = $line.Substring(0, 220) + '...' }
        "{0,7:N1}s  {1}" -f ($ms / 1000), $line
    }
}
if ($Tail -gt 0) {
    "---- last $Tail log lines ----"
    Get-Content $log.FullName | Where-Object { $_ -notmatch '^\s+[@#] \d' -and $_.Trim() -ne '' } | Select-Object -Last $Tail |
        ForEach-Object { if ($_.Length -gt 260) { $_.Substring(0, 260) + '...' } else { $_ } }
}
$shots = @(Get-ChildItem $appdata -Filter "ui4k_shot*.tga" | Sort-Object Name)
if ($shots.Count -eq 0) { "no screenshot was written" }
foreach ($f in $shots) {
    $png = Join-Path $dev (($f.BaseName -replace '^ui4k_shot', 'last-shot') + ".png")
    python -I (Join-Path $dev "tools\tga2png.py") $f.FullName $png
    if (Test-Path $png) { Remove-Item $f.FullName }
}

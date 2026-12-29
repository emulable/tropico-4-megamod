# Test helper, read-only: logs every change (appears, disappears, size, write time) of the given files while Tropico 4 runs.
param([string]$Paths, [string]$Out, [int]$MaxSec = 700)   # -Paths: file paths separated by |
$Path = $Paths -split "\|"
$last = @{}
$seen = $false
$end = (Get-Date).AddSeconds($MaxSec)
$gone = 0
while ((Get-Date) -lt $end) {
    $game = Get-Process Tropico4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($game) { $seen = $true; $gone = 0 } elseif ($seen) { $gone++; if ($gone -gt 300) { break } }
    foreach ($p in $Path) {
        $f = Get-Item -LiteralPath $p -ErrorAction SilentlyContinue
        $state = if ($f) { "{0} bytes, written {1:HH:mm:ss.fff}" -f $f.Length, $f.LastWriteTime } else { "ABSENT" }
        if ($last[$p] -ne $state) {
            $age = if ($game) { "{0,6:N1}s after game start" -f ((Get-Date) - $game.StartTime).TotalSeconds } else { "game not running      " }
            Add-Content -LiteralPath $Out -Value ("{0:HH:mm:ss.fff} {1} | {2} | {3}" -f (Get-Date), $age, (Split-Path $p -Leaf), $state)
            $last[$p] = $state
        }
    }
    Start-Sleep -Milliseconds 50
}

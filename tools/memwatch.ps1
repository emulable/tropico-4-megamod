# Records how much memory Tropico 4 uses while it is being played. It only reads; it changes nothing.
# Waits for the game to start, writes one line every few seconds, and stops a few minutes after the game closes.
#   tools\memwatch.ps1 [-Out file] [-EverySec 5] [-WaitMin 60] [-IdleMin 3] [-MaxHours 4]
param(
    [string]$Out = (Join-Path (Split-Path $PSScriptRoot -Parent) "play-memory.txt"),
    [int]$EverySec = 5,
    [int]$WaitMin = 60,     # give up if the game has not been started by then
    [int]$IdleMin = 3,      # after the game closes, wait this long for it to be started again
    [int]$MaxHours = 4
)
$start = Get-Date
$seen = $false
$gone = $null
"# started $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); columns: time pid working_set_MB private_MB virtual_MB gpu_used_MB" |
    Set-Content $Out -Encoding utf8
while ($true) {
    $p = Get-Process Tropico4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($p) {
        $seen = $true
        $gone = $null
        $gpu = & nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits 2>$null | Select-Object -First 1
        '{0} {1} {2} {3} {4} {5}' -f (Get-Date -Format 'HH:mm:ss'), $p.Id, [int]($p.WorkingSet64 / 1MB),
            [int]($p.PrivateMemorySize64 / 1MB), [int]($p.VirtualMemorySize64 / 1MB), $gpu | Add-Content $Out -Encoding utf8
    }
    elseif ($seen) {
        if (-not $gone) {
            $gone = Get-Date
            "# game closed $(Get-Date -Format 'HH:mm:ss')" | Add-Content $Out -Encoding utf8
        }
        if (((Get-Date) - $gone).TotalMinutes -ge $IdleMin) { "game closed; recorder stopped"; break }
    }
    elseif (((Get-Date) - $start).TotalMinutes -ge $WaitMin) { "game was not started within $WaitMin minutes; recorder stopped"; break }
    if (((Get-Date) - $start).TotalHours -ge $MaxHours) { "recorder stopped after $MaxHours hours"; break }
    Start-Sleep -Seconds $EverySec
}

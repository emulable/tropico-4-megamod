# Test helper, read-only: while Tropico 4 runs, tracks its peak memory and the GPU memory in use; writes one line per launch.
param([string]$Out, [int]$MaxSec = 900)
$end = (Get-Date).AddSeconds($MaxSec); $idle = 0; $cur = $null
while ((Get-Date) -lt $end) {
    $g = Get-Process Tropico4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($g) {
        $idle = 0
        if (-not $cur -or $cur.Id -ne $g.Id) { $cur = @{ Id = $g.Id; Start = $g.StartTime; Ws = 0; Priv = 0; Virt = 0; Gpu = 0 } }
        $cur.Ws = [Math]::Max($cur.Ws, $g.WorkingSet64 / 1MB); $cur.Priv = [Math]::Max($cur.Priv, $g.PrivateMemorySize64 / 1MB); $cur.Virt = [Math]::Max($cur.Virt, $g.VirtualMemorySize64 / 1MB)
        $gpu = (& nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits 2>$null | Select-Object -First 1)
        if ($gpu -match '^\s*\d+') { $cur.Gpu = [Math]::Max($cur.Gpu, [int]$gpu) }
    } else {
        if ($cur) { Add-Content -LiteralPath $Out -Value ("launch {0:HH:mm:ss}: peak working set {1:N0} MB, private {2:N0} MB, address space {3:N0} MB, GPU memory in use (all programs) {4:N0} MB" -f $cur.Start, $cur.Ws, $cur.Priv, $cur.Virt, $cur.Gpu); $cur = $null }
        $idle++; if ($idle -gt 12) { break }
    }
    Start-Sleep -Seconds 2
}

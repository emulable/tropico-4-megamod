# Runs one test case with its own params.lua, prints the lines that matter and any Windows fault record,
# then puts params.lua back.
#   tools\case.ps1 -Label "stock 4K" -Params 'width = 3840, height = 2160, windowed = false, scenario = "game"' -NoShim
param(
    [Parameter(Mandatory)] [string] $Label,
    [Parameter(Mandatory)] [string] $Params,   # the inside of the Lua table
    [switch] $NoShim,
    [switch] $CrashMarker,   # start as if the last run had crashed
    [int] $TimeoutSec = 150,
    [string] $Show = 'GAME TEST|BIGTEXT|TILE TEST|UI space|safe mode|saved options|SETTINGS'
)
$dev = Split-Path $PSScriptRoot -Parent
$paramsFile = Join-Path $dev "params.lua"
$keep = [IO.File]::ReadAllText($paramsFile)
$start = Get-Date
"=== $Label ==="
try {
    [IO.File]::WriteAllText($paramsFile, "return {`r`n`t$Params`r`n}`r`n")
    $a = @{ TimeoutSec = $TimeoutSec }
    if ($NoShim) { $a.NoShim = $true }
    if ($CrashMarker) { $a.CrashMarker = $true }
    & (Join-Path $dev "run-test.ps1") @a 2>&1 | Out-String -Width 300 -Stream |
        Where-Object { $_ -match "^game quit|CRASHED|TIMEOUT|FAILED|still running|^\s+\d+\.\ds\s+.*($Show)" }
}
finally {
    [IO.File]::WriteAllText($paramsFile, $keep)
}
Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'Application Error'; StartTime = $start } -ErrorAction SilentlyContinue |
    Where-Object { $_.Message -match 'Tropico4' } | Sort-Object TimeCreated | ForEach-Object {
        $m = $_.Message
        "  Windows fault record {0}: code {1} in {2} at offset {3}" -f $_.TimeCreated.ToString("HH:mm:ss"),
            $(if ($m -match 'Exception code: (0x[0-9a-fA-F]+)') { $Matches[1] }),
            $(if ($m -match 'Faulting module name: ([^,]+)') { $Matches[1] }),
            $(if ($m -match 'Fault offset: (0x[0-9a-fA-F]+)') { $Matches[1] })
    }

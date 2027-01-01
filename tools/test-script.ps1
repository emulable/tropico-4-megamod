# Runs one test script: test-scripts\<Name>.lua becomes params.lua for the run, then params.lua is put back.
# Screenshots are kept in shots\scripts\<Name>\.
#   tools\test-script.ps1 -Name explore1 [-TimeoutSec 150] [-NoShim] [-Show 'regex of extra log lines']
param(
    [Parameter(Mandatory)] [string] $Name,
    [int] $TimeoutSec = 150,
    [switch] $Bare,
    [switch] $NoShim,
    [switch] $NoGfx,
    [switch] $NoStart,
    [switch] $NoRoads,
    [switch] $NoTraffic,
    [switch] $NoCursor,
    [switch] $NoPeople,
    [switch] $NoCitizens,
    [switch] $NoRules,
    [switch] $CrashMarker,
    [string] $Show = 'TEST|screenshot|---- screen|^\s+\d+\.\ds\s+\[UI4K\]   |click|wait_dialog|UI space|letter buffer'
)
$dev = Split-Path $PSScriptRoot -Parent
$paramsFile = Join-Path $dev "params.lua"
$keep = [IO.File]::ReadAllText($paramsFile)
$start = Get-Date
try {
    Copy-Item (Join-Path $dev "test-scripts\$Name.lua") $paramsFile -Force
    $a = @{ TimeoutSec = $TimeoutSec }
    if ($Bare) { $a.Bare = $true }
    if ($NoShim) { $a.NoShim = $true }
    if ($NoGfx) { $a.NoGfx = $true }
    if ($NoStart) { $a.NoStart = $true }
    if ($NoRoads) { $a.NoRoads = $true }
    if ($NoTraffic) { $a.NoTraffic = $true }
    if ($NoCursor) { $a.NoCursor = $true }
    if ($NoPeople) { $a.NoPeople = $true }
    if ($NoCitizens) { $a.NoCitizens = $true }
    if ($NoRules) { $a.NoRules = $true }
    if ($CrashMarker) { $a.CrashMarker = $true }
    & (Join-Path $dev "run-test.ps1") @a 2>&1 | Out-String -Width 260 -Stream |
        Where-Object { $_ -match "^game quit|^quiet mode|CRASHED|TIMEOUT|FAILED|still running|attempt to|rror:|$Show" }
}
finally {
    [IO.File]::WriteAllText($paramsFile, $keep)
}
$out = Join-Path $dev "shots\scripts\$Name"
New-Item -ItemType Directory -Force $out | Out-Null
Remove-Item (Join-Path $out "*.png") -ErrorAction SilentlyContinue
Copy-Item (Join-Path $dev "last-shot_*.png") $out -Force
Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'Application Error'; StartTime = $start } -ErrorAction SilentlyContinue |
    Where-Object { $_.Message -match 'Tropico4' } | ForEach-Object { "  Windows fault record at " + $_.TimeCreated.ToString("HH:mm:ss") }

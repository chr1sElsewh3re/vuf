<#
.SYNOPSIS
Compares two reference runs from their launcher.log files: base build and fix build.

.DESCRIPTION
Reads the last Play session of each log (or the one given by -Session) and
prints for both runs and their difference:
- fps per draw band and the number of samples (one fps line every 5 s,
  each for a window of 1 s); lines under 2500 draws/frame (menus, loading)
  are left out,
- CPU preparation ms per frame (median and 90th percentile) of the same lines,
- hitches over the session, world loading included (count and largest),
- card memory over the session: largest and last card_mb, and one pool's MB
  (-Pool).
A release log holds INFO lines and above only.

.EXAMPLE
.\compare-runs.ps1 -Base builds\base-v0.7.0\logs\launcher.log -Fix builds\v1\logs\launcher.log -Pool Bind
#>
param(
    [Parameter(Mandatory)] [string]$Base,
    [Parameter(Mandatory)] [string]$Fix,
    # A pool of the card memory summary, e.g. Bind, Copies, FrameGen.
    [string]$Pool,
    # Which Play session of each log: 1 is the first, 0 the last.
    [int]$Session = 0
)

$ErrorActionPreference = 'Stop'
$Bands = @(@(2500, 5000, '2.5-5k'), @(5000, 7000, '5-7k'), @(7000, 9000, '7-9k'), @(9000, [int]::MaxValue, '9k+'))

function Get-Percentile([double[]]$Values, [double]$P) {
    if ($Values.Count -eq 0) { return [double]::NaN }
    $sorted = @($Values | Sort-Object)
    $sorted[[math]::Min($sorted.Count - 1, [math]::Floor($P * $sorted.Count))]
}

function Read-Run([string]$Path) {
    $lines = Get-Content -LiteralPath $Path
    $starts = @(for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -like '`[launcher`] Play *' -and $lines[$i] -notlike '*Play finished*') { $i } })
    if ($starts.Count -eq 0) { throw "$Path has no Play session." }
    $index = if ($Session -gt 0) { $Session - 1 } else { $starts.Count - 1 }
    if ($index -ge $starts.Count) { throw "$Path has $($starts.Count) Play sessions." }
    $end = if ($index + 1 -lt $starts.Count) { $starts[$index + 1] } else { $lines.Count }

    $run = @{ Fps = @{}; Prep = @(); Hitches = @(); CardMb = @(); Pool = @() }
    foreach ($band in $Bands) { $run.Fps[$band[2]] = @() }
    $inWorld = $false
    foreach ($line in $lines[$starts[$index]..($end - 1)]) {
        if ($line -match ' ([\d.]+) fps, [\d.]+ ms/frame \(([\d.]+) ms preparing.*?\), (\d+) draws/frame') {
            $fps, $prep, $draws = [double]$Matches[1], [double]$Matches[2], [int]$Matches[3]
            if ($draws -lt $Bands[0][0]) { continue }
            $inWorld = $true
            $run.Prep += $prep
            foreach ($band in $Bands) {
                if ($draws -lt $band[1]) { $run.Fps[$band[2]] += $fps; break }
            }
        } elseif ($line -match 'card memory summary pools=(.*?) free_in_layer_heaps_mb=.* card_mb=(\d+)') {
            $run.CardMb += [int]$Matches[2]
            if ($Pool -and $Matches[1] -match "(^|, )$([regex]::Escape($Pool)) (\d+)") { $run.Pool += [int]$Matches[2] }
        } elseif ($line -match 'hitch: frame interval exceeded threshold dt_ms=([\d.]+)') {
            $run.Hitches += [double]$Matches[1]
        }
    }
    if (-not $inWorld) { throw "$Path, session $($index + 1): no frame with $($Bands[0][0]) draws or more (never in the world)." }
    if ($run.CardMb.Count -eq 0) { throw "$Path, session $($index + 1): no card memory summary." }
    $run
}

function Get-Mean([double[]]$Values) {
    if ($Values.Count -eq 0) { return [double]::NaN }
    ($Values | Measure-Object -Average).Average
}

$runs = (Read-Run $Base), (Read-Run $Fix)
$rows = New-Object System.Collections.Generic.List[object]
function Add-Row([string]$Name, [double]$A, [double]$B, [string]$Note = '') {
    $rows.Add([pscustomobject]@{
        Measure = $Name
        Base = [math]::Round($A, 1)
        Fix = [math]::Round($B, 1)
        Delta = [math]::Round($B - $A, 1)
        Note = $Note
    })
}

foreach ($band in $Bands) {
    $a, $b = $runs[0].Fps[$band[2]], $runs[1].Fps[$band[2]]
    Add-Row "fps $($band[2])" (Get-Mean $a) (Get-Mean $b) "samples $($a.Count) / $($b.Count)"
}
Add-Row 'prep ms median' (Get-Percentile $runs[0].Prep 0.5) (Get-Percentile $runs[1].Prep 0.5)
Add-Row 'prep ms p90' (Get-Percentile $runs[0].Prep 0.9) (Get-Percentile $runs[1].Prep 0.9)
Add-Row 'hitches' $runs[0].Hitches.Count $runs[1].Hitches.Count
Add-Row 'largest hitch ms' (($runs[0].Hitches + 0) | Measure-Object -Maximum).Maximum (($runs[1].Hitches + 0) | Measure-Object -Maximum).Maximum
Add-Row 'card_mb largest' ($runs[0].CardMb | Measure-Object -Maximum).Maximum ($runs[1].CardMb | Measure-Object -Maximum).Maximum
Add-Row 'card_mb last' $runs[0].CardMb[-1] $runs[1].CardMb[-1]
if ($Pool) {
    if ($runs[0].Pool.Count -eq 0 -or $runs[1].Pool.Count -eq 0) { throw "Pool $Pool is not in the card memory summary of both runs." }
    Add-Row "$Pool MB largest" ($runs[0].Pool | Measure-Object -Maximum).Maximum ($runs[1].Pool | Measure-Object -Maximum).Maximum
    Add-Row "$Pool MB last" $runs[0].Pool[-1] $runs[1].Pool[-1]
}
$rows | Format-Table -AutoSize | Out-String -Width 200 | Write-Host

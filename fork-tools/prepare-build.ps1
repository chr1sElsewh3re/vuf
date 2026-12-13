#requires -Version 5.1
<#
.SYNOPSIS
Sets up or resets one VODKA test build inside this test folder.
.DESCRIPTION
New build (default): checks the downloaded GitHub Actions artifact against its SHA256SUMS.txt,
extracts it into builds\<Name>, copies the runtime files from the official install, writes a
launcher-config.json that points into the build folder, and gives the build its own data and
cache folders.
-ResetData: moves launcher.log, crashes.log and stalls.log of the previous run into
builds\<Name>\logs with a time stamp, then restores builds\<Name>\data from backup\data.
Run it before every measured run.
If the execution policy blocks the script, start it for this one call with
powershell -ExecutionPolicy Bypass -File .\prepare-build.ps1 -Name ...
The script writes only inside the folder it lies in. It reads from the official install.
.EXAMPLE
.\prepare-build.ps1 -Name base-v0.7.0 -Artifact "$HOME\Downloads\vodka-win64-49098171945.zip"
.EXAMPLE
.\prepare-build.ps1 -Name base-v0.7.0 -ResetData
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9._-]*(?<!\.)$')][string]$Name,
    [string]$Artifact,
    [string]$Install = (Join-Path $env:LOCALAPPDATA 'VODKA'),
    [switch]$ResetData
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$build = Join-Path (Join-Path $root 'builds') $Name
$backupData = Join-Path $root 'backup\data'
$backupConfig = Join-Path $root 'backup\launcher-config.json'

function Assert-Path([string]$Path, [string]$What) {
    if (-not (Test-Path -LiteralPath $Path)) { throw "$What not found: $Path" }
}

function Stop-IfVodkaRuns {
    $running = @(Get-Process -Name 'vodka', 'vodka-launcher' -ErrorAction SilentlyContinue)
    if ($running.Count -gt 0) { throw 'Close VODKA and every VODKA launcher first.' }
}

function Restore-Data {
    Assert-Path $backupData 'Backup of the data folder'
    $data = Join-Path $build 'data'
    if (Test-Path -LiteralPath $data) { Remove-Item -LiteralPath $data -Recurse -Force }
    Copy-Item -LiteralPath $backupData -Destination $data -Recurse
    # Old crash and stall logs from the backup must not come back with each restore.
    foreach ($f in '7952987A\crashes.log', 'stalls.log') {
        $p = Join-Path $data $f
        if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force }
    }
}

Stop-IfVodkaRuns

if ($ResetData) {
    Assert-Path (Join-Path $build 'vodka.exe') 'Build'
    # Keep the logs of the previous run before the data folder is replaced.
    $stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
    $logs = Join-Path $build 'logs'
    New-Item -ItemType Directory -Path $logs -Force | Out-Null
    foreach ($rel in 'data\7952987A\crashes.log', 'data\stalls.log', 'logs\launcher.log') {
        $old = Join-Path $build $rel
        if (Test-Path -LiteralPath $old) {
            $leaf = (Split-Path $rel -Leaf) -replace '\.log$', "-$stamp.log"
            Move-Item -LiteralPath $old -Destination (Join-Path $logs $leaf)
        }
    }
    Restore-Data
    Write-Host "Data restored for '$Name'. Logs of the previous run are in $logs with the stamp $stamp."
    return
}

# --- New build ---------------------------------------------------------------------------
if (-not $Artifact) { throw 'Give the downloaded artifact zip with -Artifact.' }
Assert-Path $Artifact 'Artifact zip'
Assert-Path $Install 'Official install'
Assert-Path $backupData 'Backup of the data folder'
Assert-Path $backupConfig 'Backup of launcher-config.json'
if (Test-Path -LiteralPath $build) { throw "Build folder exists already: $build" }

# 1. Unpack the artifact and check the zip against the checksum file of the same run.
$temp = Join-Path $root ('builds\.tmp-' + [guid]::NewGuid().ToString('N'))
try {
    Expand-Archive -LiteralPath $Artifact -DestinationPath $temp
    $zip = Join-Path $temp 'vodka-win64.zip'
    $sums = Join-Path $temp 'SHA256SUMS.txt'
    Assert-Path $zip 'vodka-win64.zip inside the artifact'
    Assert-Path $sums 'SHA256SUMS.txt inside the artifact'
    $line = @(Get-Content -LiteralPath $sums | Where-Object { $_ -match '\svodka-win64\.zip$' })
    if ($line.Count -ne 1) { throw 'SHA256SUMS.txt has no single line for vodka-win64.zip.' }
    $expected = ($line[0] -split '\s+')[0].ToLowerInvariant()
    $actual = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash.ToLowerInvariant()
    if ($expected -ne $actual) { throw "Hash mismatch. Expected $expected, got $actual." }
    Write-Host "Hash OK: $actual"

    # 2. Extract the build.
    Expand-Archive -LiteralPath $zip -DestinationPath $build
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
$exe = Join-Path $build 'vodka.exe'
Assert-Path $exe 'vodka.exe in the build'
Assert-Path (Join-Path $build 'vodka-launcher.exe') 'vodka-launcher.exe in the build'

# 3. Copy the runtime files from the official install. The zip does not contain them.
$runtimes = @('D3D12', 'SDL3.dll', 'dlss', 'dlss-int8', 'fsr', 'xess', 'streamline', 'mfg', 'RTX40MFG-UI.ini')
$missing = @()
foreach ($item in $runtimes) {
    $source = Join-Path $Install $item
    if (Test-Path -LiteralPath $source) {
        Copy-Item -LiteralPath $source -Destination (Join-Path $build $item) -Recurse
    } else {
        $missing += $item
    }
}
if ($missing -contains 'D3D12') { throw "The official install has no D3D12 folder: $Install" }
if ($missing.Count -gt 0) { Write-Warning ("Not in the official install, not copied: " + ($missing -join ', ')) }

# 4. Launcher configuration: same settings as the official install, paths inside the build.
$config = Get-Content -LiteralPath $backupConfig -Raw -Encoding UTF8 | ConvertFrom-Json
$config.paths.larpExe = $exe
$config.paths.dataDir = Join-Path $build 'data'
$config.paths.cacheDir = Join-Path $build 'cache'
$json = $config | ConvertTo-Json -Depth 20
[IO.File]::WriteAllText((Join-Path $build 'launcher-config.json'), $json, (New-Object Text.UTF8Encoding($false)))
Set-Content -LiteralPath (Join-Path $build 'vodka-portable.txt') -Value '' -Encoding ascii

# 5. Own cache and own data.
New-Item -ItemType Directory -Path (Join-Path $build 'cache') | Out-Null
Restore-Data

# 6. LARP_* variables pass through to the game. Both builds must run with the same set.
$vars = @()
foreach ($scope in 'Process', 'User', 'Machine') {
    $all = [Environment]::GetEnvironmentVariables($scope)
    foreach ($key in $all.Keys) {
        if ($key -like 'LARP_*') { $vars += "$scope  $key=$($all[$key])" }
    }
}
if ($vars.Count -gt 0) {
    Write-Warning 'LARP_* variables are set:'
    $vars | Sort-Object -Unique | ForEach-Object { Write-Host "  $_" }
} else {
    Write-Host 'No LARP_* variables are set.'
}

Write-Host ''
Write-Host "Build '$Name' is ready: $build"
Write-Host 'Next: start vodka-launcher.exe from that folder and check the paths page.'
Write-Host 'Then run the shader preparation (Full) and one warm-up run. Discard both.'
Write-Host 'Run this script with -ResetData before every measured run.'
Write-Host 'Do not accept an update in this launcher.'

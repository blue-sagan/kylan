param(
    [switch]$ConfirmOverwrite
)

$ErrorActionPreference = "Continue"
Set-Location $PSScriptRoot

if (-not $ConfirmOverwrite) {
    throw "This script regenerates the master geography and overwrites output\ plus godot\data\ files. Back up those folders and pass -ConfirmOverwrite only after approving that replacement."
}

$pythonCommand = Get-Command python -ErrorAction Stop
$python = $pythonCommand.Source
$godotData = Join-Path $PSScriptRoot "godot\data"

function Invoke-PythonStep {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    Write-Host ""
    Write-Host ("=== " + $Name + " ===") -ForegroundColor Cyan
    & $python @Arguments
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) {
        throw ($Name + " failed with exit code " + $exitCode + ".")
    }
    Write-Host ($Name + ": PASS") -ForegroundColor Green
}

Invoke-PythonStep -Name "Generate base map, elevation and biome raster" -Arguments @(
    "-B", "-m", "tools.world_map.generate_map"
)

Invoke-PythonStep -Name "Generate physical geography and hydrology" -Arguments @(
    "-B", "-m", "tools.world_map.generate_geography"
)

Invoke-PythonStep -Name "Geography acceptance tests" -Arguments @(
    "-B", "-m", "unittest", "discover", "-s", "tests", "-p", "test_geography.py", "-v"
)

Invoke-PythonStep -Name "Master-map regression tests" -Arguments @(
    "-B", "-m", "unittest", "discover", "-s", "tests", "-p", "validate_map.py", "-v"
)

Write-Host ""
Write-Host "=== Synchronize generated data into Godot ===" -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $godotData -ErrorAction Stop | Out-Null
Copy-Item -LiteralPath @(
    (Join-Path $PSScriptRoot "output\geography.json"),
    (Join-Path $PSScriptRoot "output\elevation.json"),
    (Join-Path $PSScriptRoot "output\biome_raster.json")
) -Destination $godotData -Force -ErrorAction Stop
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "world\region_polygons.json") -Destination (Join-Path $godotData "region_polygons.json") -Force -ErrorAction Stop

Invoke-PythonStep -Name "Generate Godot region index" -Arguments @(
    "-B", "-c",
    "import json,pathlib; d=json.load(open('world/world_metadata.json',encoding='utf-8')); pathlib.Path('godot/data/regions.json').write_text(json.dumps(d['regions']),encoding='utf-8')"
)

$syncPairs = @(
    @("output\geography.json", "godot\data\geography.json"),
    @("output\elevation.json", "godot\data\elevation.json"),
    @("output\biome_raster.json", "godot\data\biome_raster.json"),
    @("world\region_polygons.json", "godot\data\region_polygons.json")
)
foreach ($pair in $syncPairs) {
    $sourcePath = Join-Path $PSScriptRoot $pair[0]
    $targetPath = Join-Path $PSScriptRoot $pair[1]
    $sourceHash = (Get-FileHash -LiteralPath $sourcePath -Algorithm SHA256).Hash
    $targetHash = (Get-FileHash -LiteralPath $targetPath -Algorithm SHA256).Hash
    if ($sourceHash -ne $targetHash) {
        throw ("Generated data sync hash mismatch: " + $pair[0])
    }
}

Write-Host ""
Write-Host "Master geography regeneration, validation and Godot data synchronization completed." -ForegroundColor Green

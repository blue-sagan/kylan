$ErrorActionPreference = 'Stop'
$cargo = Join-Path $env:USERPROFILE '.cargo\bin\cargo.exe'
$godot = 'C:\Godot engine\Godot_v4.8-stable_win64.exe'
$manifest = Join-Path $PSScriptRoot 'rust\Cargo.toml'
$project = Join-Path $PSScriptRoot 'godot'

if (-not (Test-Path $cargo)) { throw 'Rust Cargo is not installed. Install Rustup first.' }
if (-not (Test-Path $godot)) { throw 'Godot 4.8 was not found at C:\Godot engine.' }

Write-Host 'Checking Rust GDExtension...'
& $cargo check --manifest-path $manifest
if ($LASTEXITCODE -ne 0) { throw 'Cargo check failed.' }

Write-Host 'Building Rust GDExtension...'
& $cargo build --manifest-path $manifest
if ($LASTEXITCODE -ne 0) { throw 'Cargo build failed.' }

$dll = Join-Path $PSScriptRoot 'rust\target\debug\kylan_game.dll'
if (-not (Test-Path $dll)) { throw "Expected GDExtension DLL was not created: $dll" }

Write-Host 'Launching KYLAN in Godot...'
& $godot --path $project

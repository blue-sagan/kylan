param(
    [string]$GodotExe = "C:\Godot engine\Godot_v4.8-stable_win64_console.exe"
)

$ErrorActionPreference = "Continue"

$ProjectRoot = $PSScriptRoot
$GodotProject = Join-Path $ProjectRoot "godot"
$RustManifest = Join-Path $ProjectRoot "rust\Cargo.toml"
$GodotExtension = Join-Path $GodotProject "kylan.gdextension"
$RegionPolygonsSource = Join-Path $ProjectRoot "world\region_polygons.json"
$RegionPolygonsTarget = Join-Path $GodotProject "data\region_polygons.json"
$DebugExtension = Join-Path $ProjectRoot "rust\target\debug\kylan_game.dll"

function Invoke-NativeCheck {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$Executable,
        [Parameter(Mandatory = $true)][string[]]$Arguments,
        [Parameter(Mandatory = $true)][string]$WorkingDirectory
    )

    Write-Host ""
    Write-Host ("=== " + $Name + " ===") -ForegroundColor Cyan

    Push-Location $WorkingDirectory
    try {
        & $Executable @Arguments
        $exitCode = $LASTEXITCODE
    }
    finally {
        Pop-Location
    }

    if ($exitCode -ne 0) {
        throw ($Name + " failed with exit code " + $exitCode + ".")
    }

    Write-Host ($Name + ": PASS") -ForegroundColor Green
}

if (-not (Test-Path -LiteralPath $GodotProject)) {
    throw ("Godot project directory not found: " + $GodotProject)
}
if (-not (Test-Path -LiteralPath $RustManifest)) {
    throw ("Rust manifest not found: " + $RustManifest)
}
if (-not (Test-Path -LiteralPath $GodotExtension)) {
    throw ("Godot GDExtension manifest not found: " + $GodotExtension)
}
if (-not (Test-Path -LiteralPath $RegionPolygonsSource) -or -not (Test-Path -LiteralPath $RegionPolygonsTarget)) {
    throw "Kalo City region polygon source or Godot data copy is missing."
}
$sourcePolygonHash = (Get-FileHash -LiteralPath $RegionPolygonsSource -Algorithm SHA256).Hash
$targetPolygonHash = (Get-FileHash -LiteralPath $RegionPolygonsTarget -Algorithm SHA256).Hash
if ($sourcePolygonHash -ne $targetPolygonHash) {
    throw "Kalo City region polygon copy is out of sync with the world source."
}
if (-not (Test-Path -LiteralPath $GodotExe)) {
    throw ("Godot 4.8 console executable not found: " + $GodotExe)
}

$pythonCommand = Get-Command python -ErrorAction Stop
$cargoCommand = Get-Command cargo -ErrorAction Stop
$gitCommand = Get-Command git -ErrorAction Stop

Write-Host "KYLAN verification build (no world-data regeneration or deployment)." -ForegroundColor Yellow

Invoke-NativeCheck -Name "Python geography acceptance tests" -Executable $pythonCommand.Source -Arguments @(
    "-B", "-m", "unittest", "discover", "-s", "tests", "-p", "test_geography.py", "-v"
) -WorkingDirectory $ProjectRoot

Invoke-NativeCheck -Name "Python master-map regression tests" -Executable $pythonCommand.Source -Arguments @(
    "-B", "-m", "unittest", "discover", "-s", "tests", "-p", "validate_map.py", "-v"
) -WorkingDirectory $ProjectRoot

Invoke-NativeCheck -Name "Python region metadata consistency tests" -Executable $pythonCommand -Arguments @("-B", "-m", "unittest", "discover", "-s", "tests", "-p", "test_region_metadata.py", "-v") -WorkingDirectory $ProjectRoot

Invoke-NativeCheck -Name "Rust GDExtension build (offline)" -Executable $cargoCommand.Source -Arguments @(
    "build", "--locked", "--offline", "--manifest-path", $RustManifest
) -WorkingDirectory $ProjectRoot

Invoke-NativeCheck -Name "Rust unit tests (offline)" -Executable $cargoCommand.Source -Arguments @(
    "test", "--locked", "--offline", "--manifest-path", $RustManifest
) -WorkingDirectory $ProjectRoot

if (-not (Test-Path -LiteralPath $DebugExtension)) {
    throw ("Rust debug GDExtension library was not produced: " + $DebugExtension)
}

Invoke-NativeCheck -Name "Godot 4.8 main-scene headless startup" -Executable $GodotExe -Arguments @(
    "--headless", "--path", $GodotProject, "--quit-after", "3"
) -WorkingDirectory $ProjectRoot

$godotTests = @(
    "res://tests/test_kivala_world_data.gd",
    "res://tests/test_player_controller.gd",
    "res://tests/test_player_health.gd",
    "res://tests/test_main_scene_visibility.gd",
    "res://tests/test_gamepad_input.gd",
    "res://tests/test_world_coordinate_mapping.gd",
    "res://tests/test_terrain_streaming.gd",
    "res://tests/test_grass_streaming.gd",
    "res://tests/test_city_streaming.gd",
    "res://tests/test_npc_population_streaming.gd",
    "res://tests/test_day_night_cycle.gd",
    "res://tests/test_weather_system.gd",
    "res://tests/test_streamed_world_integration.gd",
    "res://tests/test_forest_sprite.gd",
    "res://tests/test_kalo_city_builder.gd",
    "res://tests/test_weapon_controller.gd",
    "res://tests/test_first_person_weapon_feedback.gd",
    "res://tests/test_enemy_ai.gd",
    "res://tests/test_mission_director.gd",
    "res://tests/test_mission_registry.gd",
    "res://tests/test_campaign_progression.gd",
    "res://tests/test_campaign_hud.gd",
    "res://tests/test_campaign_atoll_playthrough.gd",
    "res://tests/test_campaign_bandari_playthrough.gd",
    "res://tests/test_campaign_bandari_site.gd",
    "res://tests/test_campaign_green_front_playthrough.gd",
    "res://tests/test_campaign_green_front_site.gd",
    "res://tests/test_campaign_tembwe_playthrough.gd",
    "res://tests/test_campaign_tembwe_site.gd",
    "res://tests/test_campaign_tembwe_live_deployment.gd",
    "res://tests/test_campaign_ash_line_site.gd",
    "res://tests/test_campaign_ash_line_playthrough.gd",
    "res://tests/test_campaign_ash_line_live_deployment.gd",
    "res://tests/test_campaign_chain_of_custody_site.gd",
    "res://tests/test_campaign_chain_of_custody_playthrough.gd",
    "res://tests/test_campaign_chain_of_custody_live_deployment.gd",
    "res://tests/test_campaign_ghost_2021_site.gd",
    "res://tests/test_campaign_ghost_2021_playthrough.gd",
    "res://tests/test_campaign_ghost_2021_live_deployment.gd",
    "res://tests/test_campaign_name_in_dust_site.gd",
    "res://tests/test_campaign_name_in_dust_playthrough.gd",
    "res://tests/test_campaign_name_in_dust_live_deployment.gd",
    "res://tests/test_campaign_name_in_dust_withdrawal.gd",
    "res://tests/test_campaign_station_four_site.gd",
    "res://tests/test_campaign_station_four_playthrough.gd",
    "res://tests/test_campaign_station_four_live_deployment.gd",
    "res://tests/test_campaign_station_four_publish_now.gd",
    "res://tests/test_campaign_hard_choice_site.gd",
    "res://tests/test_campaign_hard_choice_playthrough.gd",
    "res://tests/test_campaign_hard_choice_live_deployment.gd",
    "res://tests/test_campaign_paper_republic_site.gd",
    "res://tests/test_campaign_paper_republic_playthrough.gd",
    "res://tests/test_campaign_paper_republic_live_deployment.gd",
    "res://tests/test_campaign_dead_current_site.gd",
    "res://tests/test_campaign_dead_current_playthrough.gd",
    "res://tests/test_campaign_dead_current_live_deployment.gd",
    "res://tests/test_campaign_act_three_sites.gd",
    "res://tests/test_campaign_last_transmission_site.gd",
    "res://tests/test_campaign_last_transmission_playthrough.gd",
    "res://tests/test_campaign_act_three_live_deployment.gd",
    "res://tests/test_campaign_act_five_sites.gd",
    "res://tests/test_campaign_act_five_playthrough.gd",
    "res://tests/test_campaign_act_five_live_deployment.gd",
    "res://tests/test_campaign_objective_interactions.gd",
    "res://tests/test_campaign_deployment_terminal.gd",
    "res://tests/test_campaign_atoll.gd",
    "res://tests/test_narrative_state.gd",
    "res://tests/test_vertical_slice.gd",
    "res://tests/test_save_system.gd",
    "res://tests/test_civilian_npc.gd",
    "res://tests/test_assassin_kc.gd",
    "res://tests/test_main_menu.gd",
    "res://tests/test_pause_menu.gd",
    "res://tests/test_african_elephant_asset.gd",
    "res://tests/test_african_elephant_wandering.gd",
    "res://tests/test_savannah_wildlife_placement.gd",
    "res://tests/test_ungulate_herd_follow.gd",
    "res://tests/test_kivala_utility_4x4.gd",
    "res://tests/test_kivala_utility_4x4_drive.gd",
    "res://tests/test_vehicle_interaction.gd",
    "res://tests/test_vehicle_damage_repair.gd",
    "res://tests/test_vehicle_collision_smoke.gd",
    "res://tests/test_vehicle_repair_station.gd",
    "res://tests/test_4x4_live_world_placement.gd",
    "res://tests/kivala_executive_suv_test.gd",
    "res://tests/test_executive_suv_live_world_placement.gd",
    "res://tests/test_executive_suv_drive.gd",
    "res://tests/test_rural_market_shop.gd",
    "res://tests/test_kivala_market_stall.gd",
    "res://tests/test_nderaforest_bandit_hideout.gd",
    "res://tests/test_rural_market_shop_placement.gd",
    "res://tests/test_rural_market_shop_live_world.gd",
    "res://tests/test_kivala_community_health_centre.gd",
    "res://tests/test_health_centre_live_world_placement.gd",
    "res://tests/test_kivala_community_primary_school.gd",
    "res://tests/test_primary_school_live_world_placement.gd",
    "res://tests/test_kivala_agricultural_produce_depot.gd",
    "res://tests/test_produce_depot_live_world_placement.gd",
    "res://tests/test_kivala_regional_bus_terminal.gd",
    "res://tests/test_bus_terminal_live_world_placement.gd",
    "res://tests/test_kivala_commuter_minibus.gd",
    "res://tests/test_kivala_commuter_minibus_drive.gd",
    "res://tests/test_kivala_commuter_minibus_live_world.gd",
    "res://tests/test_world_clearings.gd",
    "res://tests/test_surface_height_interpolation.gd"
)

foreach ($test in $godotTests) {
    Invoke-NativeCheck -Name ("Godot test " + $test) -Executable $GodotExe -Arguments @(
        "--headless", "--path", $GodotProject, "--script", $test
    ) -WorkingDirectory $ProjectRoot
}

Write-Host ""
# Godot 4.8's headless editor import can append a redundant blank line to project.godot.
# Normalize only this generated EOF whitespace before checking the rest of the working tree.
$projectConfigPath = Join-Path $GodotProject "project.godot"
$projectConfigText = [System.IO.File]::ReadAllText($projectConfigPath)
$normalizedProjectConfigText = $projectConfigText.TrimEnd([char[]]@([char]13, [char]10)) + "`n"
if ($normalizedProjectConfigText -cne $projectConfigText) {
    [System.IO.File]::WriteAllText(
        $projectConfigPath,
        $normalizedProjectConfigText,
        [System.Text.UTF8Encoding]::new($false)
    )
}

Write-Host "=== Git whitespace validation ===" -ForegroundColor Cyan
& $gitCommand.Source -C $ProjectRoot diff --check
if ($LASTEXITCODE -ne 0) {
    throw "git diff --check failed."
}
Write-Host "git diff --check: PASS" -ForegroundColor Green

Write-Host ""
Write-Host "=== Git working-tree status (read-only) ===" -ForegroundColor Cyan
& $gitCommand.Source -C $ProjectRoot status --short --branch

Write-Host ""
Write-Host "KYLAN verification build completed successfully." -ForegroundColor Green
Write-Host "World generation is intentionally separate: build_master_map.ps1 overwrites generated output and Godot data, so it is not run by this safe verification script."

$ErrorActionPreference = 'Stop'
$Godot = 'C:\Godot engine\Godot_v4.8-stable_win64_console.exe'
$Project = 'C:\KYLAN\godot'
$Tests = @(
  'res://tests/test_african_elephant_cc0_asset.gd',
  'res://tests/test_african_elephant_cc0_wandering.gd',
  'res://tests/test_african_lion_cc0_asset.gd',
  'res://tests/test_lion_savannah_placement.gd',
  'res://tests/test_african_ungulate_pack.gd',
  'res://tests/test_wildlife_population_placement.gd',
  'res://tests/test_savannah_wildlife_placement.gd'
)
$Failed = @()
foreach ($Test in $Tests) {
  Write-Output "=== RUN $Test ==="
  & $Godot --headless --path $Project --script $Test 2>&1
  $Code = $LASTEXITCODE
  Write-Output "=== EXIT $Code : $Test ==="
  if ($Code -ne 0) { $Failed += $Test }
}
if ($Failed.Count -gt 0) {
  Write-Output ('WILDLIFE_REGRESSION_FAILED=' + ($Failed -join ';'))
  exit 1
}
Write-Output ('WILDLIFE_REGRESSION_PASSED=' + $Tests.Count)
exit 0

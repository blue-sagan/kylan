$ErrorActionPreference = "Stop"
$exe = "C:\Godot engine\Godot_v4.8-stable_win64_console.exe"
$project = "C:\KYLAN\godot"
$tests = @(
    "res://tests/test_kivala_commuter_minibus.gd",
    "res://tests/test_kivala_commuter_minibus_drive.gd",
    "res://tests/test_kivala_commuter_minibus_live_world.gd"
)
$log = "C:\KYLAN\tools\asset_production\commuter_minibus_verification.log"
"KYLAN COMMUTER MINIBUS VERIFICATION" | Set-Content $log
foreach ($test in $tests) {
    "=== $test ===" | Add-Content $log
    & $exe --headless --path $project --script $test 2>&1 | Tee-Object -FilePath $log -Append
    if ($LASTEXITCODE -ne 0) {
        "FAIL: $test (exit $LASTEXITCODE)" | Tee-Object -FilePath $log -Append
        exit $LASTEXITCODE
    }
}
"ALL COMMUTER MINIBUS TESTS PASSED" | Tee-Object -FilePath $log -Append
exit 0

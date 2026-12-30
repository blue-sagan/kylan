extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	var world := packed_scene.instantiate()
	root.add_child(world)
	await process_frame

	var hud := world.get_node("GameHUD")
	var pause_panel := hud.get_node_or_null("Overlay/PausePanel")
	var failures := 0
	if pause_panel == null:
		push_error("FAIL: HUD must contain a pause menu.")
		failures += 1
	elif bool(pause_panel.get("visible")):
		push_error("FAIL: Pause menu must start hidden.")
		failures += 1

	if hud.has_method("pause_game"):
		hud.call("pause_game")
		if not paused:
			push_error("FAIL: Opening pause menu must pause the scene tree.")
			failures += 1
		if pause_panel != null and not bool(pause_panel.get("visible")):
			push_error("FAIL: Opening pause menu must show the menu.")
			failures += 1
		var weapon := world.get_node("Player/WeaponController")
		weapon.call("restore_ammo", 0, 10)
		var fire_event := InputEventAction.new()
		fire_event.action = "fire"
		fire_event.pressed = true
		weapon.call("_unhandled_input", fire_event)
		var reload_event := InputEventAction.new()
		reload_event.action = "reload"
		reload_event.pressed = true
		weapon.call("_unhandled_input", reload_event)
		if int(weapon.get("ammo_in_mag")) != 0 or bool(weapon.get("is_reloading")):
			push_error("FAIL: Paused input must not fire or reload the weapon.")
			failures += 1
		hud.call("resume_game")
		if paused:
			push_error("FAIL: Resuming must unpause the scene tree.")
			failures += 1
		if pause_panel != null and bool(pause_panel.get("visible")):
			push_error("FAIL: Resuming must hide the menu.")
			failures += 1

		var player := world.get_node("Player")
		player.call("apply_damage", 100000.0)
		await process_frame
		var status := hud.get_node("Overlay/Status") as Label
		if not paused or status.text != "MISSION FAILED":
			push_error("FAIL: Player death must pause the mission and show a defeat state.")
			failures += 1
		var restart_button := hud.get_node_or_null("Overlay/PausePanel/PauseButtons/PauseRestart")
		if restart_button == null or not bool(restart_button.get("visible")):
			push_error("FAIL: Defeat menu must offer a restart action.")
			failures += 1
	else:
		push_error("FAIL: HUD pause/resume API is missing.")
		failures += 1

	world.queue_free()
	if failures == 0:
		print("PAUSE_MENU_TESTS=PASS (pause visibility, tree pause and resume)")
	quit(1 if failures > 0 else 0)

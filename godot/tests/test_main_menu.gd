extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main_menu.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: Main menu scene must exist.")
		quit(1)
		return
	var menu := packed.instantiate()
	root.add_child(menu)
	await process_frame
	var failures := 0
	var center := menu.get_node_or_null("MenuCenter") as CenterContainer
	var main_panel := menu.get_node_or_null("MenuCenter/MainPanel") as PanelContainer
	if center == null or main_panel == null:
		push_error("FAIL: Main menu must have a named full-viewport centering container and main panel.")
		failures += 1
	else:
		var viewport_size: Vector2 = menu.get_viewport_rect().size
		if center.size.x < viewport_size.x * 0.95 or center.size.y < viewport_size.y * 0.95:
			push_error("FAIL: Main menu centering container must occupy the complete viewport.")
			failures += 1
		var expected_position: Vector2 = (center.size - main_panel.size) * 0.5
		if main_panel.position.distance_to(expected_position) > 2.0:
			push_error("FAIL: Main menu panel must be centred within the viewport. Center=%s Panel=%s Expected=%s Size=%s" % [center.size, main_panel.position, expected_position, main_panel.size])
			failures += 1
	for button_name in ["NewGameButton", "ContinueButton", "SettingsButton", "CreditsButton", "ExitButton"]:
		if menu.find_child(button_name, true, false) == null:
			push_error("FAIL: Missing main menu control: " + button_name)
			failures += 1
	if menu.has_method("open_settings"):
		menu.call("open_settings")
		if menu.get_node_or_null("SettingsPanel") == null or not menu.get_node("SettingsPanel").visible:
			push_error("FAIL: Settings action must display the settings panel.")
			failures += 1
	else:
		push_error("FAIL: Main menu must expose settings navigation.")
		failures += 1
	if not menu.has_method("save_settings") or not menu.has_method("load_settings"):
		push_error("FAIL: Settings must have persistent save/load methods.")
		failures += 1
	if menu.has_method("get_graphics_preset_options"):
		var presets: Array = menu.call("get_graphics_preset_options")
		if presets != ["Minimum", "Low", "Balanced", "High", "Cinematic"]:
			push_error("FAIL: All five graphics presets must be available.")
			failures += 1
	else:
		push_error("FAIL: Graphics preset list must be exposed for validation.")
		failures += 1
	menu.queue_free()
	if failures == 0:
		print("MAIN_MENU_TESTS=PASS (navigation, settings panel, persistence API and five graphics presets)")
	quit(1 if failures > 0 else 0)


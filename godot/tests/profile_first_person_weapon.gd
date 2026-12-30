extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("WEAPON_CAPTURE_FAILED: main scene unavailable")
		quit(1)
		return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8):
		await process_frame
	var player := world.get_node_or_null("Player") as CharacterBody3D
	var hud := world.get_node_or_null("GameHUD")
	if player == null or hud == null:
		push_error("WEAPON_CAPTURE_FAILED: player or HUD missing")
		world.queue_free(); await process_frame; quit(1); return
	paused = false
	var pause_panel := hud.get_node_or_null("Overlay/PausePanel") as Control
	if pause_panel != null:
		pause_panel.visible = false
	var camera := player.get_node("Head/Camera3D") as Camera3D
	var weapon := player.get_node("WeaponController")
	camera.current = true
	var target_script := load("res://tests/weapon_capture_target.gd") as Script
	var target := Node3D.new()
	target.set_script(target_script)
	world.add_child(target)
	if not bool(weapon.call("fire_at", target)):
		push_error("WEAPON_CAPTURE_FAILED: capture shot was rejected")
		world.queue_free(); await process_frame; quit(1); return
	await process_frame
	if pause_panel != null:
		pause_panel.visible = false
	var screenshot := root.get_texture().get_image()
	if screenshot == null or screenshot.is_empty():
		push_error("WEAPON_CAPTURE_FAILED: rendered viewport image is empty")
		world.queue_free(); await process_frame; quit(1); return
	var screenshot_path := "C:/KYLAN/qa-first-person-rifle-feedback.png"
	var save_error := screenshot.save_png(screenshot_path)
	var view := camera.get_node_or_null("FirstPersonWeaponView")
	var hit_marker := hud.get_node_or_null("Overlay/HitMarker")
	print("WEAPON_VISUAL_CAPTURE=" + JSON.stringify({
		"size": [screenshot.get_width(), screenshot.get_height()],
		"view_model_present": view != null,
		"sleeves_present": view != null and view.get_node_or_null("LeftSleeve") != null and view.get_node_or_null("RightSleeve") != null,
		"muzzle_flash_visible": view != null and view.get_node("MuzzleFlash").visible,
		"hit_marker_visible": hit_marker != null and hit_marker.visible,
		"pause_panel_visible": pause_panel != null and pause_panel.visible,
		"target_health": target.get("health"),
		"screenshot": screenshot_path,
		"error": save_error
	}))
	world.queue_free()
	await process_frame
	quit(0)


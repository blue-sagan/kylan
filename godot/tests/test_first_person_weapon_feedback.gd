extends SceneTree

class DamageTarget:
	extends Node3D
	var health := 100.0
	func apply_damage(amount: float) -> void:
		health = maxf(0.0, health - amount)


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var player_scene := load("res://scenes/player.tscn") as PackedScene
	var weapon_view_script := load("res://scripts/first_person_weapon_view.gd") as Script
	if player_scene == null or weapon_view_script == null:
		push_error("FAIL: First-person weapon view script and player scene must load.")
		quit(1)
		return
	var player := player_scene.instantiate() as CharacterBody3D
	root.add_child(player)
	var hud := CanvasLayer.new()
	hud.set_script(load("res://scripts/game_hud.gd"))
	root.add_child(hud)
	await process_frame
	var weapon := player.get_node_or_null("WeaponController")
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	var view := camera.get_node_or_null("FirstPersonWeaponView") if camera != null else null
	if weapon == null or camera == null or view == null:
		push_error("FAIL: A live first-person weapon model must attach to the player's camera.")
		quit(1)
		return
	for model_part in ["LeftSleeve", "LeftGlove", "RightSleeve", "RightGlove", "Stock", "Receiver", "Handguard", "Barrel", "Muzzle", "Magazine", "PistolGrip", "FrontSight"]:
		if view.get_node_or_null(model_part) == null:
			push_error("FAIL: Procedural rifle view model is missing component " + model_part)
			quit(1)
			return
	for arm_part in ["LeftSleeve", "LeftCuff", "LeftGlove", "RightSleeve", "RightCuff", "RightGlove"]:
		var segment := view.get_node_or_null(arm_part) as MeshInstance3D
		if segment == null or not segment.mesh is CapsuleMesh:
			push_error("FAIL: First-person arms and gloves must use rounded low-polygon geometry: " + arm_part)
			quit(1)
			return
	var flash := view.get_node_or_null("MuzzleFlash") as MeshInstance3D
	var flash_light := view.get_node_or_null("MuzzleFlashLight") as OmniLight3D
	if flash == null or flash_light == null or flash.visible or flash_light.visible:
		push_error("FAIL: Muzzle flash mesh and light must exist and start inactive.")
		quit(1)
		return
	hud.call("bind_player", player)
	hud.call("bind_weapon", weapon)
	var hit_marker := hud.get_node_or_null("Overlay/HitMarker") as Label
	if hit_marker == null or hit_marker.visible:
		push_error("FAIL: HUD must provide a hidden hit-confirmation marker by default.")
		quit(1)
		return
	var target := DamageTarget.new()
	root.add_child(target)
	if not bool(weapon.call("fire_at", target)):
		push_error("FAIL: Test shot must be fired successfully.")
		quit(1)
		return
	if not flash.visible or not flash_light.visible:
		push_error("FAIL: Successful fire must activate a brief muzzle flash and light.")
		quit(1)
		return
	await process_frame
	var recoil: Vector3 = view.get("recoil_offset")
	if recoil.length() <= 0.01:
		push_error("FAIL: Each shot must impart visible first-person recoil.")
		quit(1)
		return
	if not hit_marker.visible:
		push_error("FAIL: A target_hit event must activate the HUD hit marker.")
		quit(1)
		return
	if not is_equal_approx(target.health, 75.0):
		push_error("FAIL: Feedback must not change the weapon's configured damage amount.")
		quit(1)
		return
	for _frame in range(90):
		view.call("_process", 1.0 / 60.0)
		hud.call("_process", 1.0 / 60.0)
	if (view.get("recoil_offset") as Vector3).length() > 0.012:
		push_error("FAIL: Spring-damped recoil must return the weapon near its rest position.")
		quit(1)
		return
	if flash.visible or flash_light.visible or hit_marker.visible:
		push_error("FAIL: Muzzle flash, light and hit marker must expire after their short feedback window.")
		quit(1)
		return
	weapon.call("tick", 0.25)
	if not bool(weapon.call("fire_at", null)):
		push_error("FAIL: A miss shot must still fire after cooldown.")
		quit(1)
		return
	if hit_marker.visible:
		push_error("FAIL: Firing into empty space must not show a hit-confirmation marker.")
		quit(1)
		return
	target.queue_free()
	hud.queue_free()
	player.queue_free()
	await process_frame
	print("FIRST_PERSON_WEAPON_FEEDBACK_TESTS=PASS (rifle model, muzzle flash/light, damped recoil, hit-only marker and feedback expiry)")
	quit(0)


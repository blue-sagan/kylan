extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var scene := load("res://scenes/assassin_kc.tscn") as PackedScene
	if scene == null:
		push_error("FAIL: K.C. assassin scene must exist.")
		quit(1)
		return
	var assassin := scene.instantiate() as CharacterBody3D
	root.add_child(assassin)
	await process_frame
	var failures := 0
	if str(assassin.get("assassin_name")) != "K.C.":
		push_error("FAIL: Assassin identity must be K.C.")
		failures += 1
	if not assassin.is_in_group("assassin_characters"):
		push_error("FAIL: K.C. must register as an assassin character.")
		failures += 1
	if float(assassin.get("max_health")) < 100.0 or float(assassin.get("move_speed")) <= 2.8:
		push_error("FAIL: K.C. must have elite health and faster-than-scout movement.")
		failures += 1
	if not assassin.has_method("set_target") or not assassin.has_method("apply_damage"):
		push_error("FAIL: K.C. must participate in the existing combat system.")
		failures += 1
	var player := CharacterBody3D.new()
	root.add_child(player)
	player.global_position = Vector3(100.0, 0.0, 0.0)
	assassin.call("set_target", player)
	assassin.call("_process", 0.1)
	var visual := assassin.get_node_or_null("Visual") as Node3D
	if visual == null or visual.visible:
		push_error("FAIL: K.C. must remain concealed outside reveal distance.")
		failures += 1
	player.global_position = Vector3(10.0, 0.0, 0.0)
	assassin.call("_process", 0.1)
	if visual == null or not visual.visible:
		push_error("FAIL: K.C. must reveal when the player approaches.")
		failures += 1
	assassin.queue_free()
	player.queue_free()
	if failures == 0:
		print("KC_ASSASSIN_TESTS=PASS (identity, elite stats, combat integration, stealth concealment and reveal)")
	quit(1 if failures > 0 else 0)

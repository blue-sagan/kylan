extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	if packed_scene == null:
		push_error("FAIL: Main scene could not be loaded.")
		quit(1)
		return
	var world := packed_scene.instantiate()
	root.add_child(world)
	await process_frame
	await process_frame

	var failures := 0
	var player := world.get_node_or_null("Player")
	var enemy := world.get_node_or_null("PerimeterHostile")
	var hud := world.get_node_or_null("GameHUD")
	var mission := world.get_node_or_null("MissionDirector")
	var civilians := get_nodes_in_group("civilian_npcs")
	var assassins := get_nodes_in_group("assassin_characters")
	if player == null or enemy == null or hud == null or mission == null:
		push_error("FAIL: Main scene must assemble player, enemy, HUD and mission director.")
		failures += 1
	else:
		if civilians.size() != 8:
			push_error("FAIL: Kalo City vertical slice must spawn eight named civilian NPCs.")
			failures += 1
		if assassins.size() != 1:
			push_error("FAIL: Main world must spawn exactly one K.C. assassin.")
			failures += 1
		elif str(assassins[0].get("assassin_name")) != "K.C.":
			push_error("FAIL: Spawned assassin must be identified as K.C.")
			failures += 1
		if not player.has_method("interact_with_nearest_civilian"):
			push_error("FAIL: Player must expose civilian interaction.")
			failures += 1
		elif not civilians.is_empty():
			var first_civilian := civilians[0] as Node3D
			first_civilian.set("wander_enabled", false)
			first_civilian.global_position = player.global_position + Vector3(0.0, 0.0, -2.0)
			var blocker := StaticBody3D.new()
			var blocker_shape := CollisionShape3D.new()
			var wall := BoxShape3D.new()
			wall.size = Vector3(0.8, 2.2, 0.25)
			blocker_shape.shape = wall
			blocker.add_child(blocker_shape)
			world.add_child(blocker)
			blocker.global_position = player.global_position + Vector3(0.0, 1.1, -1.0)
			await physics_frame
			await process_frame
			if bool(player.call("interact_with_nearest_civilian", 3.5)):
				push_error("FAIL: Civilian interaction must be blocked by an opaque wall.")
				failures += 1
			blocker.queue_free()
			await physics_frame
			await process_frame
			if not bool(player.call("interact_with_nearest_civilian", 3.5)):
				push_error("FAIL: Player must interact with a nearby civilian when the path is clear.")
				failures += 1
			if str(world.get_node("CampaignProgression").get("progression_state")) != "idle":
				push_error("FAIL: A deployment terminal behind the player must not intercept nearby civilian interaction.")
				failures += 1
			for index in range(civilians.size()):
				var civilian := civilians[index] as Node3D
				civilian.set("wander_enabled", false)
				civilian.global_position = player.global_position + Vector3(30.0 + index * 2.0, 0.0, 30.0)
		if player.get_node_or_null("WeaponController") == null:
			push_error("FAIL: Player scene must include its weapon controller.")
			failures += 1
		if str(mission.get("mission_state")) != "active":
			push_error("FAIL: Vertical-slice mission must start active.")
			failures += 1
		if int(mission.get("remaining_targets")) != 1:
			push_error("FAIL: K.C. must not alter the initial Perimeter Breach target count.")
			failures += 1
		if not bool(hud.get("visible")):
			push_error("FAIL: Game HUD must be visible.")
			failures += 1

		var weapon := player.get_node_or_null("WeaponController")
		if weapon != null:
			var camera := player.get_node("Head/Camera3D") as Camera3D
			camera.look_at(enemy.global_position + Vector3.UP * 0.85, Vector3.UP)
			var ray_origin := camera.global_position
			var ray_end := ray_origin + (-camera.global_transform.basis.z * 150.0)
			var aim_query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
			aim_query.exclude = [player.get_rid()]
			var aim_hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(aim_query)
			if aim_hit.get("collider") != enemy:
				push_error("FAIL: The crosshair ray must reach the active hostile in the vertical-slice test.")
				failures += 1
			for shot in range(3):
				if not bool(weapon.call("fire_from_camera")):
					push_error("FAIL: Player weapon must be able to fire at the mission target.")
					failures += 1
				weapon.call("tick", 0.25)
			if str(mission.get("mission_state")) != "completed":
				push_error("FAIL: Defeating the hostile must complete the active mission.")
				failures += 1
			var status := hud.get_node_or_null("Overlay/Status") as Label
			if status == null or status.text != "MISSION COMPLETE":
				push_error("FAIL: HUD must display the mission-complete state after the final target falls.")
				failures += 1

	world.queue_free()
	if failures == 0:
		print("VERTICAL_SLICE_TESTS=PASS (scene assembly, eight civilians, K.C. assassin, interaction, firing, hostile elimination and mission HUD)")
	quit(1 if failures > 0 else 0)

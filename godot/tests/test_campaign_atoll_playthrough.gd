extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var world_scene := load("res://scenes/main.tscn") as PackedScene
	if world_scene == null:
		push_error("FAIL: Main world scene is missing.")
		quit(1)
		return
	var world := world_scene.instantiate()
	root.add_child(world)
	for _frame in range(8):
		await process_frame
	var player := world.get_node_or_null("Player") as CharacterBody3D
	var progression := world.get_node_or_null("CampaignProgression")
	var save_system := world.get_node_or_null("SaveSystem")
	var atoll := world.get_node_or_null("KylanAtollSite")
	var terminal := world.get_node_or_null("KaloCampaignDeploymentTerminal")
	if player == null or progression == null or save_system == null or atoll == null or terminal == null:
		push_error("FAIL: Live main scene must wire player, save system, campaign progression, atoll and deployment terminal.")
		world.queue_free(); quit(1); return
	var home_position := player.global_position
	player.rotation.y = PI
	if bool(atoll.visible) or atoll.is_in_group("world_stream_anchors"):
		push_error("FAIL: Kylan Atoll must be dormant before deployment.")
		world.queue_free(); quit(1); return
	if not bool(player.call("interact_with_nearest_civilian", 3.5)):
		push_error("FAIL: Player E interaction must deploy from the Kalo field terminal.")
		world.queue_free(); quit(1); return
	for _frame in range(3):
		await process_frame
	if str(progression.get("active_mission_id")) != "M01_BLACKOUT_ATOLL" or str(progression.get("progression_state")) != "active":
		push_error("FAIL: Deployment must start the playable M01 campaign mission.")
		world.queue_free(); quit(1); return
	var initial_chunks: Dictionary = world.get("_terrain_chunks")
	if not bool(atoll.visible) or not atoll.is_in_group("world_stream_anchors") or not initial_chunks.has("3:11"):
		push_error("FAIL: Deploying M01 must reveal the atoll and retain its offshore terrain chunk 3:11.")
		world.queue_free(); quit(1); return
	var expected_labels := ["Reach the relay area", "restore enough local power to retrieve the stored message", "recover Amina's encrypted fragment", "escape the atoll and reach the mainland"]
	for objective_index in range(expected_labels.size()):
		var objective_path := "M01_Objective_%02d" % objective_index
		var objective := atoll.get_node_or_null(objective_path) as Node3D
		if objective == null:
			push_error("FAIL: M01 objective actor is missing: " + objective_path)
			world.queue_free(); quit(1); return
		if str(progression.call("get_current_objective")) != expected_labels[objective_index]:
			push_error("FAIL: M01 HUD objective must match the canonical mission story at step " + str(objective_index) + ".")
			world.queue_free(); quit(1); return
		player.global_position = objective.global_position + Vector3(0.0, 0.0, 1.2)
		player.rotation.y = 0.0
		player.velocity = Vector3.ZERO
		for _frame in range(2):
			await process_frame
		if not bool(player.call("interact_with_nearest_civilian", 3.5)):
			push_error("FAIL: E interaction must complete the active M01 objective index " + str(objective_index) + ".")
			world.queue_free(); quit(1); return
		if objective_index < expected_labels.size() - 1 and int(progression.get("current_objective_index")) != objective_index + 1:
			push_error("FAIL: M01 objective index must advance in order after step " + str(objective_index) + ".")
			world.queue_free(); quit(1); return
		if objective_index == 0:
			var mid_mission_save := "user://kylan_m01_mid_mission.json"
			if not bool(save_system.call("save_to_path", mid_mission_save)):
				push_error("FAIL: Saving after the first M01 objective must succeed.")
				world.queue_free(); quit(1); return
			var second_objective := atoll.get_node("M01_Objective_01") as Node3D
			player.global_position = second_objective.global_position + Vector3(0.0, 0.0, 1.2)
			for _frame in range(2): await process_frame
			if not bool(player.call("interact_with_nearest_civilian", 3.5)) or int(progression.get("current_objective_index")) != 2:
				push_error("FAIL: Test must advance beyond the saved M01 objective before loading.")
				world.queue_free(); quit(1); return
			if not bool(save_system.call("load_from_path", mid_mission_save)):
				push_error("FAIL: Loading a mid-M01 save must succeed.")
				world.queue_free(); quit(1); return
			if int(progression.get("current_objective_index")) != 1 or not bool(atoll.visible) or not atoll.is_in_group("world_stream_anchors"):
				push_error("FAIL: Loading a mid-M01 save must restore the objective index and active atoll stream anchor.")
				world.queue_free(); quit(1); return
			var save_file := ProjectSettings.globalize_path(mid_mission_save)
			if FileAccess.file_exists(mid_mission_save):
				DirAccess.remove_absolute(save_file)
		if objective_index == 1:
			var relay := atoll.get_node_or_null("CoastalRelayTower")
			if relay == null or not (relay.get_node("RelayBeacon") as OmniLight3D).visible:
				push_error("FAIL: Restoring generator power must illuminate relay status beacons.")
				world.queue_free(); quit(1); return
	if progression.call("get_completed_mission_ids") != ["M01_BLACKOUT_ATOLL"] or str(progression.get("progression_state")) != "idle":
		push_error("FAIL: M01 must record completion only after the final extraction objective.")
		world.queue_free(); quit(1); return
	var completed_chunks: Dictionary = world.get("_terrain_chunks")
	if bool(atoll.visible) or atoll.is_in_group("world_stream_anchors") or completed_chunks.has("3:11") or completed_chunks.size() != 12:
		push_error("FAIL: Completing M01 must hide the atoll and release its offshore chunk while preserving the three wildlife habitat anchors.")
		world.queue_free(); quit(1); return
	if player.global_position.distance_to(home_position) > 0.1:
		push_error("FAIL: Atoll extraction must return the player to the Kalo deployment point.")
		world.queue_free(); quit(1); return
	world.queue_free()
	await process_frame
	print("M01_LIVE_CAMPAIGN_PLAYTHROUGH=PASS (Kalo deployment, atoll streaming, four E-interactions, generator activation, extraction, campaign completion and mainland return)")
	quit(0)

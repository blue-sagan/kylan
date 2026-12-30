extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: Main world must load for the M02 deployment integration test.")
		quit(1); return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8): await process_frame
	var player := world.get_node_or_null("Player") as CharacterBody3D
	var progression := world.get_node_or_null("CampaignProgression") as Node
	var terminal := world.get_node_or_null("KaloCampaignDeploymentTerminal") as Node3D
	var site := world.get_node_or_null("TembweCampaignSite") as Node3D
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	if player == null or progression == null or terminal == null or site == null or registry_script == null:
		push_error("FAIL: Main world must register player, campaign progression, deployment terminal and Tembwe site.")
		world.queue_free(); await process_frame; quit(1); return
	var registry: RefCounted = registry_script.new()
	for mission_id in ["M01_BLACKOUT_ATOLL", "M01B_BANDARI_CROSSING", "M01C_GREEN_FRONT"]:
		if not bool(progression.call("start_mission", mission_id)):
			push_error("FAIL: Main-world route test could not complete prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission", mission_id)
		var objectives: Array = mission.get("objectives", [])
		for index in range(objectives.size()): progression.call("advance_objective", mission_id, index)
		if not bool(progression.call("complete_active_mission", "default")):
			push_error("FAIL: Main-world route test could not complete prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M02_CANOPY_FIRE":
		push_error("FAIL: Kalo deployment terminal must expose M02 after M01, M01B and M01C are complete.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player", player)):
		push_error("FAIL: Player must be able to deploy to M02 from the Kalo operations terminal.")
		world.queue_free(); await process_frame; quit(1); return
	var terrain_chunks: Dictionary = world.get("_terrain_chunks")
	var lookout := site.get_node_or_null("RedDustLookout") as CharacterBody3D
	if str(progression.get("active_mission_id")) != "M02_CANOPY_FIRE" or not site.visible or not site.is_in_group("world_stream_anchors") or not terrain_chunks.has("6:4") or lookout == null or lookout.get("target") != player:
		push_error("FAIL: Live M02 deployment must activate Tembwe and retain its terrain chunk 6:4.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_TEMBWE_LIVE_DEPLOYMENT=PASS (Kalo terminal unlock order, M02 route registration, deployment, active site and forest chunk pin)")
	world.queue_free(); await process_frame; quit(0)



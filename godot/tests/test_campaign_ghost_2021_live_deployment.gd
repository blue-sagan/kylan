extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: Main world must load for M03 deployment.")
		quit(1); return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8): await process_frame
	var player := world.get_node_or_null("Player") as CharacterBody3D
	var progression := world.get_node_or_null("CampaignProgression") as Node
	var terminal := world.get_node_or_null("KaloCampaignDeploymentTerminal") as Node3D
	var site := world.get_node_or_null("Ghost2021CampaignSite") as Node3D
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	if player == null or progression == null or terminal == null or site == null or registry_script == null:
		push_error("FAIL: Main world must register player, progression, terminal and Ghost of 2021 site.")
		world.queue_free(); await process_frame; quit(1); return
	var registry: RefCounted = registry_script.new()
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M03 prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		var objectives: Array = mission.get("objectives",[])
		for index in range(objectives.size()): progression.call("advance_objective",mission_id,index)
		if not bool(progression.call("complete_active_mission","default")):
			push_error("FAIL: Could not complete M03 prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M03_FATHERS_LEDGER":
		push_error("FAIL: Kalo terminal must expose Ghost of 2021 after Chain of Custody.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player",player)):
		push_error("FAIL: Player must deploy to M03 from the Kalo operations terminal.")
		world.queue_free(); await process_frame; quit(1); return
	var terrain_chunks: Dictionary = world.get("_terrain_chunks")
	var kc := site.get_node_or_null("KCFieldContact") as CharacterBody3D
	if str(progression.get("active_mission_id")) != "M03_FATHERS_LEDGER" or not site.visible or not site.is_in_group("world_stream_anchors") or not terrain_chunks.has("8:8") or kc == null or kc.get_parent() != site or not kc.is_in_group("campaign_companions"):
		push_error("FAIL: Live M03 deployment must pin the rail depot and bring the persistent K.C. companion into the mission site.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_GHOST_2021_LIVE_DEPLOYMENT=PASS (terminal prerequisites, M03 route, rail-depot chunk and persistent K.C. companion handoff)")
	world.queue_free(); await process_frame; quit(0)

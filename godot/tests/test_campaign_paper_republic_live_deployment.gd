extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: Main world must load for M04A deployment.")
		quit(1); return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8): await process_frame
	var player := world.get_node_or_null("Player") as CharacterBody3D
	var progression := world.get_node_or_null("CampaignProgression") as Node
	var terminal := world.get_node_or_null("KaloCampaignDeploymentTerminal") as Node3D
	var site := world.get_node_or_null("PaperRepublicCampaignSite") as Node3D
	var registry: RefCounted = load("res://scripts/campaign_mission_registry.gd").new()
	if player == null or progression == null or terminal == null or site == null:
		push_error("FAIL: Main world must register player, campaign progression, deployment terminal and Paper Republic site.")
		world.queue_free(); await process_frame; quit(1); return
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS","M03B_STATION_FOUR","M04_SPLIT_FREQUENCY"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M04A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()):
			progression.call("advance_objective",mission_id,index)
		if mission_id == "M04_SPLIT_FREQUENCY":
			progression.call("record_mission_choice",mission_id,"priority","A")
			progression.call("record_mission_choice",mission_id,"amina_saved",true)
			progression.call("record_mission_choice",mission_id,"broadcast_live",false)
		if not bool(progression.call("complete_active_mission","A" if mission_id == "M04_SPLIT_FREQUENCY" else "default")):
			push_error("FAIL: Could not complete M04A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M04A_MISSING_VOTES":
		push_error("FAIL: Kalo terminal must expose Paper Republic after The Hard Choice.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player",player)):
		push_error("FAIL: Player must deploy to M04A from the Kalo operations terminal.")
		world.queue_free(); await process_frame; quit(1); return
	var terrain_chunks: Dictionary = world.get("_terrain_chunks")
	var clerk := site.get_node_or_null("RecordsClerk") as CharacterBody3D
	if str(progression.get("active_mission_id")) != "M04A_MISSING_VOTES" or not site.visible or not site.is_in_group("world_stream_anchors") or not terrain_chunks.has("6:7") or clerk == null:
		push_error("FAIL: Live M04A deployment must activate civic records, pin city chunk 6:7 and load the clerk.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_PAPER_REPUBLIC_LIVE_DEPLOYMENT=PASS (terminal prerequisites, M04A route, civic archive, clerk and urban chunk pin)")
	world.queue_free(); await process_frame; quit(0)

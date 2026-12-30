extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: Main world must load for M03A deployment.")
		quit(1); return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8): await process_frame
	var player := world.get_node_or_null("Player") as CharacterBody3D
	var progression := world.get_node_or_null("CampaignProgression") as Node
	var terminal := world.get_node_or_null("KaloCampaignDeploymentTerminal") as Node3D
	var site := world.get_node_or_null("NameInDustCampaignSite") as Node3D
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	if player == null or progression == null or terminal == null or site == null or registry_script == null:
		push_error("FAIL: Main world must register player, progression, terminal and Name in the Dust site.")
		world.queue_free(); await process_frame; quit(1); return
	var registry: RefCounted = registry_script.new()
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M03A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		var objectives: Array = mission.get("objectives",[])
		for index in range(objectives.size()): progression.call("advance_objective",mission_id,index)
		if mission_id == "M03_FATHERS_LEDGER":
			progression.call("record_mission_choice",mission_id,"samuel_journal_recovered",true)
		if not bool(progression.call("complete_active_mission","default")):
			push_error("FAIL: Could not complete M03A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M03A_THE_WITNESS":
		push_error("FAIL: Kalo terminal must expose A Name in the Dust after Ghost of 2021.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player",player)):
		push_error("FAIL: Player must deploy to M03A from the Kalo operations terminal.")
		world.queue_free(); await process_frame; quit(1); return
	var terrain_chunks: Dictionary = world.get("_terrain_chunks")
	var clerk := site.get_node_or_null("FormerRecordsClerk") as CharacterBody3D
	var kc_nodes := world.get_tree().get_nodes_in_group("campaign_companions")
	if str(progression.get("active_mission_id")) != "M03A_THE_WITNESS" or not site.visible or not site.is_in_group("world_stream_anchors") or not terrain_chunks.has("8:6") or clerk == null or kc_nodes.is_empty():
		push_error("FAIL: Live M03A deployment must pin Wanyaga, activate the witness and retain K.C. as companion.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_NAME_IN_DUST_LIVE_DEPLOYMENT=PASS (terminal prerequisites, M03A route, Wanyaga chunk, clerk and persistent K.C.)")
	world.queue_free(); await process_frame; quit(0)

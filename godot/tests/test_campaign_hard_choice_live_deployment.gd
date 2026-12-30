extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: Main world must load for M04 deployment.")
		quit(1); return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8): await process_frame
	var player := world.get_node_or_null("Player") as CharacterBody3D
	var progression := world.get_node_or_null("CampaignProgression") as Node
	var terminal := world.get_node_or_null("KaloCampaignDeploymentTerminal") as Node3D
	var site := world.get_node_or_null("HardChoiceCampaignSite") as Node3D
	var registry: RefCounted = load("res://scripts/campaign_mission_registry.gd").new()
	if player == null or progression == null or terminal == null or site == null:
		push_error("FAIL: Main world must register player, progression, terminal and Hard Choice site.")
		world.queue_free(); await process_frame; quit(1); return
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS","M03B_STATION_FOUR"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M04 prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()): progression.call("advance_objective",mission_id,index)
		if mission_id == "M03_FATHERS_LEDGER": progression.call("record_mission_choice",mission_id,"samuel_journal_recovered",true)
		if mission_id == "M03A_THE_WITNESS":
			progression.call("record_mission_choice",mission_id,"second_copy_preserved",true)
			progression.call("record_mission_choice",mission_id,"evidence_strength",2)
		if not bool(progression.call("complete_active_mission","default")):
			push_error("FAIL: Could not complete M04 prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M04_SPLIT_FREQUENCY":
		push_error("FAIL: Kalo terminal must expose The Hard Choice after Old Growth.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player",player)):
		push_error("FAIL: Player must deploy to M04 from the Kalo operations terminal.")
		world.queue_free(); await process_frame; quit(1); return
	var terrain_chunks: Dictionary = world.get("_terrain_chunks")
	if str(progression.get("active_mission_id")) != "M04_SPLIT_FREQUENCY" or not site.visible or not site.is_in_group("world_stream_anchors") or not terrain_chunks.has("5:7"):
		push_error("FAIL: Live M04 deployment must activate Mawingu safehouse and retain Kalo urban chunk 5:7.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_HARD_CHOICE_LIVE_DEPLOYMENT=PASS (terminal prerequisites, M04 route, Mawingu safehouse and urban chunk pin)")
	world.queue_free(); await process_frame; quit(0)

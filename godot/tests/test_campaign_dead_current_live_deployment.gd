extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: Main world must load for M04B deployment.")
		quit(1); return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8): await process_frame
	var player := world.get_node_or_null("Player") as CharacterBody3D
	var progression := world.get_node_or_null("CampaignProgression") as Node
	var terminal := world.get_node_or_null("KaloCampaignDeploymentTerminal") as Node3D
	var site := world.get_node_or_null("DeadCurrentCampaignSite") as Node3D
	var registry: RefCounted = load("res://scripts/campaign_mission_registry.gd").new()
	if player == null or progression == null or terminal == null or site == null:
		push_error("FAIL: Main world must register player, progression, Kalo terminal and Lake Kivo site.")
		world.queue_free(); await process_frame; quit(1); return
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS","M03B_STATION_FOUR","M04_SPLIT_FREQUENCY","M04A_MISSING_VOTES"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M04B prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()):
			progression.call("advance_objective",mission_id,index)
		var outcome := "A" if mission_id == "M04_SPLIT_FREQUENCY" else "default"
		if mission_id == "M04_SPLIT_FREQUENCY":
			progression.call("record_mission_choice",mission_id,"priority","A")
			progression.call("record_mission_choice",mission_id,"amina_saved",true)
			progression.call("record_mission_choice",mission_id,"broadcast_live",false)
		if not bool(progression.call("complete_active_mission",outcome)):
			push_error("FAIL: Could not complete M04B prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M04B_DEAD_CURRENT":
		push_error("FAIL: Kalo terminal must expose Dead Current after Paper Republic.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player",player)):
		push_error("FAIL: Kalo terminal must deploy to the dedicated Lake Kivo site.")
		world.queue_free(); await process_frame; quit(1); return
	var terrain_chunks: Dictionary = world.get("_terrain_chunks")
	if str(progression.get("active_mission_id")) != "M04B_DEAD_CURRENT" or not site.visible or not site.is_in_group("world_stream_anchors") or not terrain_chunks.has("1:6") or str(site.call("get_stream_chunk_key")) != "1:6":
		push_error("FAIL: Live M04B must activate the dedicated wetland port and retain terrain chunk 1:6.")
		world.queue_free(); await process_frame; quit(1); return
	var shipping := site.get_node("ShippingRecordTerminal") as Node3D
	var damaged := site.get_node("DamagedEquipmentLog") as Node3D
	var nuru := site.get_node("NuruContact") as Node3D
	var service := site.get_node("FerryServiceControl") as Node3D
	var boat := site.get_node("FerryVessel") as Node3D
	player.global_position = shipping.global_position + Vector3(0.0,0.0,1.0)
	if not bool(shipping.call("interact_with_player",player)):
		push_error("FAIL: Live M04B must trace the shipping record.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = nuru.global_position + Vector3(0.0,0.0,1.0)
	if not bool(nuru.call("interact_with_player",player)):
		push_error("FAIL: Live M04B must expose Nuru's fishing-cooperative contact.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = damaged.global_position + Vector3(0.0,0.0,1.0)
	if not bool(damaged.call("interact_with_player",player)):
		push_error("FAIL: Live M04B must recover the equipment log.")
		world.queue_free(); await process_frame; quit(1); return
	boat.set("crossing_duration",0.15)
	player.global_position = service.global_position + Vector3(0.0,0.0,1.0)
	if not bool(service.call("interact_with_player",player)):
		push_error("FAIL: Live M04B must board and operate the civilian ferry.")
		world.queue_free(); await process_frame; quit(1); return
	await boat.crossing_completed
	if not progression.call("get_completed_mission_ids").has("M04B_DEAD_CURRENT") or str(terminal.call("get_next_mission_id")) != "M04C_BELOW_THE_LEASE":
		push_error("FAIL: Live Lake Kivo ferry crossing must complete M04B and unlock M04C.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_DEAD_CURRENT_LIVE_DEPLOYMENT=PASS (Kalo terminal unlock, wetland chunk pin, shipping/equipment evidence, Nuru contact, passenger crossing and M04C unlock)")
	world.queue_free(); await process_frame; quit(0)

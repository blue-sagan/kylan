extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: Main world must load for M05 deployment.")
		quit(1); return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8): await process_frame
	var player := world.get_node("Player") as CharacterBody3D
	var progression := world.get_node("CampaignProgression") as Node
	var terminal := world.get_node("KaloCampaignDeploymentTerminal") as Node3D
	var registry: RefCounted = load("res://scripts/campaign_mission_registry.gd").new()
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS","M03B_STATION_FOUR","M04_SPLIT_FREQUENCY","M04A_MISSING_VOTES","M04B_DEAD_CURRENT","M04C_BELOW_THE_LEASE","M04D_THE_LAST_TRANSMISSION"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M05 live-deployment prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()): progression.call("advance_objective",mission_id,index)
		if mission_id == "M03_FATHERS_LEDGER": progression.call("record_mission_choice",mission_id,"samuel_journal_recovered",true)
		if mission_id == "M03A_THE_WITNESS":
			progression.call("record_mission_choice",mission_id,"second_copy_preserved",true)
			progression.call("record_mission_choice",mission_id,"evidence_strength",2)
		if mission_id == "M04_SPLIT_FREQUENCY":
			progression.call("record_mission_choice",mission_id,"priority","A")
			progression.call("record_mission_choice",mission_id,"amina_saved",true)
		if mission_id == "M04D_THE_LAST_TRANSMISSION":
			progression.call("record_mission_choice",mission_id,"amina_saved",true)
			progression.call("record_mission_choice",mission_id,"dam_evidence_verified",true)
		if not bool(progression.call("complete_active_mission","A" if mission_id == "M04_SPLIT_FREQUENCY" else "default")):
			push_error("FAIL: Could not complete M05 live-deployment prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M05A_NDOVU_JUNCTION":
		push_error("FAIL: The Cost of Steel must unlock after Voice Under Water.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player",player)):
		push_error("FAIL: Kalo terminal must deploy to M05A.")
		world.queue_free(); await process_frame; quit(1); return
	var junction := world.get_node("NdovuJunctionCampaignSite") as Node3D
	var terrain_chunks: Dictionary = world.get("_terrain_chunks")
	if not junction.visible or not junction.is_in_group("world_stream_anchors") or not terrain_chunks.has("5:9"):
		push_error("FAIL: M05A must activate Ndovu Junction and pin chunk 5:9.")
		world.queue_free(); await process_frame; quit(1); return
	for actor_name in ["WorkerHouseholdSurvey","ClinicCommittee","WageRelocationArchive"]:
		var actor := junction.get_node(actor_name) as Node3D
		player.global_position = actor.global_position + Vector3(0.0,0.0,1.0)
		if not bool(actor.call("interact_with_player",player)):
			push_error("FAIL: M05A live community objective failed: " + actor_name)
			world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M05B_FUEL_FOR_THE_FIRE":
		push_error("FAIL: Fuel for the Fire must unlock after The Cost of Steel.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player",player)):
		push_error("FAIL: Kalo terminal must deploy to M05B.")
		world.queue_free(); await process_frame; quit(1); return
	var convoy := world.get_node("NdovuSolisConvoyCampaignSite") as Node3D
	terrain_chunks = world.get("_terrain_chunks")
	if not convoy.visible or not convoy.is_in_group("world_stream_anchors") or not terrain_chunks.has("6:8"):
		push_error("FAIL: M05B must activate the convoy yard and pin chunk 6:8.")
		world.queue_free(); await process_frame; quit(1); return
	var manifest := convoy.get_node("SupplyManifestTerminal") as Node3D
	player.global_position = manifest.global_position + Vector3(0.0,0.0,1.0)
	if not bool(manifest.call("interact_with_player",player)):
		push_error("FAIL: M05B must secure the supply manifest.")
		world.queue_free(); await process_frame; quit(1); return
	var recipient := convoy.get_node("GreenFrontReliefChoice") as Node3D
	player.global_position = recipient.global_position + Vector3(0.0,0.0,1.0)
	if not bool(recipient.call("interact_with_player",player)):
		push_error("FAIL: M05B must let the player select Green Front relief.")
		world.queue_free(); await process_frame; quit(1); return
	var delivery := convoy.get_node("DeliveryImpactRecorder") as Node3D
	player.global_position = delivery.global_position + Vector3(0.0,0.0,1.0)
	if not bool(delivery.call("interact_with_player",player)) or str(progression.call("get_mission_choice","M05B_FUEL_FOR_THE_FIRE","recipient","")) != "green_front_relief" or not bool(progression.call("get_mission_choice","M05B_FUEL_FOR_THE_FIRE","public_impact_recorded",false)):
		push_error("FAIL: M05B must complete the relief delivery and record its public impact.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_ACT_FIVE_LIVE_DEPLOYMENT=PASS (Kalo M05A/M05B routes, Ndovu stream chunks, community support and convoy recipient outcome)")
	world.queue_free(); await process_frame; quit(0)

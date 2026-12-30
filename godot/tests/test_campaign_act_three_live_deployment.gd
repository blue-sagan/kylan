extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FAIL: Main world must load for act-three deployment.")
		quit(1); return
	var world := packed.instantiate()
	root.add_child(world)
	for _frame in range(8): await process_frame
	var player := world.get_node_or_null("Player") as CharacterBody3D
	var progression := world.get_node_or_null("CampaignProgression") as Node
	var terminal := world.get_node_or_null("KaloCampaignDeploymentTerminal") as Node3D
	var registry: RefCounted = load("res://scripts/campaign_mission_registry.gd").new()
	if player == null or progression == null or terminal == null:
		push_error("FAIL: Main world must register player, progression and Kalo terminal.")
		world.queue_free(); await process_frame; quit(1); return
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS","M03B_STATION_FOUR"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M04A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()): progression.call("advance_objective",mission_id,index)
		if mission_id == "M03_FATHERS_LEDGER": progression.call("record_mission_choice",mission_id,"samuel_journal_recovered",true)
		if mission_id == "M03A_THE_WITNESS":
			progression.call("record_mission_choice",mission_id,"second_copy_preserved",true)
			progression.call("record_mission_choice",mission_id,"evidence_strength",2)
		if not bool(progression.call("complete_active_mission","default")):
			push_error("FAIL: Could not complete M04A prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M04_SPLIT_FREQUENCY":
		push_error("FAIL: The Hard Choice must be next after Old Growth.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player",player)):
		push_error("FAIL: Must deploy to M04 from the Kalo terminal.")
		world.queue_free(); await process_frame; quit(1); return
	var hard_choice := world.get_node("HardChoiceCampaignSite") as Node3D
	var branch := hard_choice.get_node("RescueAminaFirstChoice") as Node3D
	player.global_position = branch.global_position + Vector3(0.0,0.0,1.0)
	if not bool(branch.call("interact_with_player",player)):
		push_error("FAIL: Live M04 must allow the Amina-first branch.")
		world.queue_free(); await process_frame; quit(1); return
	var amina_console := hard_choice.get_node("AminaTransferConsole") as Node3D
	player.global_position = amina_console.global_position + Vector3(0.0,0.0,1.0)
	if not bool(amina_console.call("interact_with_player",player)):
		push_error("FAIL: Live M04 must complete Amina extraction.")
		world.queue_free(); await process_frame; quit(1); return
	var evidence_vault := hard_choice.get_node("EvidenceChainVault") as Node3D
	player.global_position = evidence_vault.global_position + Vector3(0.0,0.0,1.0)
	if not bool(evidence_vault.call("interact_with_player",player)):
		push_error("FAIL: Live M04 must protect the evidence chain.")
		world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M04A_MISSING_VOTES":
		push_error("FAIL: Paper Republic must follow The Hard Choice.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player",player)):
		push_error("FAIL: Kalo terminal must deploy to Paper Republic.")
		world.queue_free(); await process_frame; quit(1); return
	var paper_site := world.get_node("PaperRepublicCampaignSite") as Node3D
	var paper_chunks: Dictionary = world.get("_terrain_chunks")
	if not paper_site.visible or not paper_site.is_in_group("world_stream_anchors") or not paper_chunks.has("6:7"):
		push_error("FAIL: Live Paper Republic must activate and pin Mawingu urban chunk 6:7.")
		world.queue_free(); await process_frame; quit(1); return
	var copy_a := paper_site.get_node("IndependentRecordCopyA") as Node3D
	var copy_b := paper_site.get_node("IndependentRecordCopyB") as Node3D
	var records_clerk := paper_site.get_node("RecordsClerk") as CharacterBody3D
	var safe_route := paper_site.get_node("ClerkSafeRoute") as Node3D
	var amara_desk := paper_site.get_node("AmaraDeliveryDesk") as Node3D
	player.global_position = copy_a.global_position + Vector3(0.0,0.0,1.0)
	if not bool(copy_a.call("interact_with_player",player)):
		push_error("FAIL: Live Paper Republic must recover independent record copy A.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = copy_b.global_position + Vector3(0.0,0.0,1.0)
	if not bool(copy_b.call("interact_with_player",player)):
		push_error("FAIL: Live Paper Republic must recover independent record copy B.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = records_clerk.global_position + Vector3(0.0,0.0,1.0)
	if not bool(records_clerk.call("interact_with_player",player)):
		push_error("FAIL: Live Paper Republic must start the clerk escort.")
		world.queue_free(); await process_frame; quit(1); return
	records_clerk.global_position = safe_route.global_position + Vector3(0.0,0.0,1.0)
	player.global_position = safe_route.global_position + Vector3(0.0,0.0,1.0)
	if not bool(safe_route.call("interact_with_player",player)):
		push_error("FAIL: Live Paper Republic must secure the clerk on the civic safe route.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = amara_desk.global_position + Vector3(0.0,0.0,1.0)
	if not bool(amara_desk.call("interact_with_player",player)):
		push_error("FAIL: Live Paper Republic must deliver verified records to Amara.")
		world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M04B_DEAD_CURRENT":
		push_error("FAIL: Dead Current must follow Paper Republic.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player",player)):
		push_error("FAIL: Kalo terminal must deploy to Dead Current.")
		world.queue_free(); await process_frame; quit(1); return
	var kivo_site := world.get_node("DeadCurrentCampaignSite") as Node3D
	var kivo_chunks: Dictionary = world.get("_terrain_chunks")
	if not kivo_site.visible or not kivo_site.is_in_group("world_stream_anchors") or not kivo_chunks.has("1:6"):
		push_error("FAIL: Live Dead Current must activate Lake Kivo and pin wetland shoreline chunk 1:6.")
		world.queue_free(); await process_frame; quit(1); return
	var shipping_record := kivo_site.get_node("ShippingRecordTerminal") as Node3D
	var damaged_log := kivo_site.get_node("DamagedEquipmentLog") as Node3D
	var nuru_contact := kivo_site.get_node("NuruContact") as Node3D
	var ferry_control := kivo_site.get_node("FerryServiceControl") as Node3D
	var ferry := kivo_site.get_node("FerryVessel") as Node3D
	player.global_position = shipping_record.global_position + Vector3(0.0,0.0,1.0)
	if not bool(shipping_record.call("interact_with_player",player)):
		push_error("FAIL: Live Dead Current must trace the shipping ledger.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = nuru_contact.global_position + Vector3(0.0,0.0,1.0)
	if not bool(nuru_contact.call("interact_with_player",player)):
		push_error("FAIL: Live Dead Current must expose Nuru's optional fishing-family contact.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = damaged_log.global_position + Vector3(0.0,0.0,1.0)
	if not bool(damaged_log.call("interact_with_player",player)):
		push_error("FAIL: Live Dead Current must recover the damaged equipment log.")
		world.queue_free(); await process_frame; quit(1); return
	ferry.set("crossing_duration",0.15)
	player.global_position = ferry_control.global_position + Vector3(0.0,0.0,1.0)
	if not bool(ferry_control.call("interact_with_player",player)):
		push_error("FAIL: Live Dead Current must start the restored civilian ferry.")
		world.queue_free(); await process_frame; quit(1); return
	await ferry.crossing_completed
	if str(terminal.call("get_next_mission_id")) != "M04C_BELOW_THE_LEASE" or str(progression.get("progression_state")) != "idle":
		push_error("FAIL: Live passenger crossing must complete Dead Current and unlock Below the Lease.")
		world.queue_free(); await process_frame; quit(1); return
	var missions := [
		{"id":"M04C_BELOW_THE_LEASE","site":"Quarry9IndustrialBasin","chunk":"4:9","actors":["Quarry9LeaseArchive","ContractChainVerifier","LegalAidPressCopyDesk"]}
	]
	for mission_config in missions:
		if str(terminal.call("get_next_mission_id")) != str(mission_config.id):
			push_error("FAIL: Kalo terminal mission order mismatch; expected " + str(mission_config.id))
			world.queue_free(); await process_frame; quit(1); return
		player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
		if not bool(terminal.call("interact_with_player",player)):
			push_error("FAIL: Kalo terminal must deploy to " + str(mission_config.id))
			world.queue_free(); await process_frame; quit(1); return
		var site := world.get_node(str(mission_config.site)) as Node3D
		var terrain_chunks: Dictionary = world.get("_terrain_chunks")
		if not site.visible or not site.is_in_group("world_stream_anchors") or not terrain_chunks.has(str(mission_config.chunk)):
			push_error("FAIL: Live site must pin its streamed terrain chunk: " + str(mission_config.id))
			world.queue_free(); await process_frame; quit(1); return
		for actor_name in mission_config.actors:
			var actor := site.get_node(str(actor_name)) as Node3D
			player.global_position = actor.global_position + Vector3(0.0,0.0,1.0)
			if not bool(actor.call("interact_with_player",player)):
				push_error("FAIL: Live mission objective failed: " + str(mission_config.id) + " / " + str(actor_name))
				world.queue_free(); await process_frame; quit(1); return
	if str(terminal.call("get_next_mission_id")) != "M04D_THE_LAST_TRANSMISSION":
		push_error("FAIL: Voice Under Water must unlock after M04A, M04B and M04C.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = terminal.global_position + Vector3(0.0,0.0,1.0)
	if not bool(terminal.call("interact_with_player",player)):
		push_error("FAIL: Kalo terminal must deploy to M04D.")
		world.queue_free(); await process_frame; quit(1); return
	var last_transmission := world.get_node("LastTransmissionCampaignSite") as Node3D
	if not last_transmission.visible or not last_transmission.is_in_group("world_stream_anchors") or not (last_transmission.get_node("AminaEngineeringArchive") as Node3D).visible or (last_transmission.get_node("AminaRescueTrail") as Node3D).visible:
		push_error("FAIL: Live M04D must activate the saved-Amina engineering archive route at Lake Kivo.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_ACT_THREE_LIVE_DEPLOYMENT=PASS (Kalo route order M04A→M04B→M04C→M04D, streamed civic/ferry/quarry/dam sites and Amina archive route)")
	world.queue_free(); await process_frame; quit(0)

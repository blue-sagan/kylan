extends SceneTree

class TestWorld:
	extends Node3D
	var landcover: Array = []
	var river_mask: Array = []
	var lakes: Array = []
	var elevation: Array = []
	func _height_at_cell_offset(row: int, col: int, x: float, y: float) -> float:
		var a := float(elevation[row][col]); var b := float(elevation[row][col + 1])
		var c := float(elevation[row + 1][col]); var d := float(elevation[row + 1][col + 1])
		if x + y <= 1.0: return a * (1.0 - x - y) + b * x + c * y
		return b * (1.0 - y) + c * (1.0 - x) + d * (x + y - 1.0)
	func _world_to_chunk_coords(position: Vector3) -> Vector2i:
		return Vector2i(floori((position.x + 15000.0) / 2500.0),floori((15000.0 - position.z) / 2500.0))
	func _update_terrain_streaming(_position: Vector3) -> void: pass

func _initialize() -> void:
	call_deferred("_run_test")

func _complete_paper_republic(world: Node3D,progression: Node,player: CharacterBody3D,home_position: Vector3,home_yaw: float) -> bool:
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_paper_republic_site.gd"))
	site.call("configure",world,progression,player)
	world.add_child(site)
	progression.call("set_return_location",home_position,home_yaw)
	if not bool(progression.call("start_mission","M04A_MISSING_VOTES")):
		push_error("FAIL: Paper Republic must unlock after The Hard Choice.")
		return false
	await process_frame
	var copy_a := site.get_node("IndependentRecordCopyA") as Node3D
	var copy_b := site.get_node("IndependentRecordCopyB") as Node3D
	var clerk := site.get_node("RecordsClerk") as CharacterBody3D
	var safe_route := site.get_node("ClerkSafeRoute") as Node3D
	var amara := site.get_node("AmaraDeliveryDesk") as Node3D
	player.global_position = copy_a.global_position + Vector3(0.0,0.0,1.0)
	if not bool(copy_a.call("interact_with_player",player)):
		push_error("FAIL: Paper Republic first independent record copy must be recovered.")
		return false
	player.global_position = copy_b.global_position + Vector3(0.0,0.0,1.0)
	if not bool(copy_b.call("interact_with_player",player)):
		push_error("FAIL: Paper Republic second independent record copy must be recovered.")
		return false
	player.global_position = clerk.global_position + Vector3(0.0,0.0,1.0)
	if not bool(clerk.call("interact_with_player",player)):
		push_error("FAIL: Paper Republic records clerk must agree to leave.")
		return false
	clerk.global_position = safe_route.global_position + Vector3(0.0,0.0,1.0)
	player.global_position = safe_route.global_position + Vector3(0.0,0.0,1.0)
	if not bool(safe_route.call("interact_with_player",player)):
		push_error("FAIL: Paper Republic records clerk must reach the safe civic route.")
		return false
	player.global_position = amara.global_position + Vector3(0.0,0.0,1.0)
	if not bool(amara.call("interact_with_player",player)):
		push_error("FAIL: Paper Republic verified copies must be delivered to Amara.")
		return false
	site.queue_free()
	await process_frame
	return str(progression.get("progression_state")) == "idle"

func _complete_investigation(world: Node3D, progression: Node, player: CharacterBody3D, mission_id: String, site_name: String, map_position: Vector2, actor_names: Array[String], home_position: Vector3, home_yaw: float) -> bool:
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_act_three_site.gd"))
	site.call("configure",world,progression,player,mission_id,site_name,map_position)
	world.add_child(site)
	progression.call("set_return_location",home_position,home_yaw)
	if not bool(progression.call("start_mission",mission_id)):
		push_error("FAIL: Could not start act-three investigation " + mission_id)
		return false
	site.call("begin_campaign_mission",mission_id,home_position,home_yaw)
	await process_frame
	for index in range(actor_names.size()):
		var actor := site.get_node_or_null(actor_names[index]) as Node3D
		if actor == null:
			push_error("FAIL: " + mission_id + " missing objective " + actor_names[index])
			return false
		player.global_position = actor.global_position + Vector3(0.0,0.0,1.0)
		if not bool(actor.call("interact_with_player",player)):
			push_error("FAIL: " + mission_id + " objective " + actor_names[index] + " must complete.")
			return false
	site.queue_free()
	await process_frame
	return str(progression.get("progression_state")) == "idle"

func _run_branch(branch: String) -> bool:
	var world := TestWorld.new()
	var geo_file := FileAccess.open("res://data/geography.json",FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json",FileAccess.READ)
	var geography: Dictionary = JSON.parse_string(geo_file.get_as_text())
	world.landcover = geography.get("landcover_raster",[])
	world.river_mask = geography.get("river_mask",[])
	world.lakes = geography.get("lakes",[])
	world.elevation = JSON.parse_string(elevation_file.get_as_text())
	root.add_child(world)
	var progression: Node = load("res://scripts/campaign_progression.gd").new()
	world.add_child(progression)
	var registry: RefCounted = load("res://scripts/campaign_mission_registry.gd").new()
	progression.call("configure",registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(540.0,150.0,-280.0)
	player.rotation.y = 0.72
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE","M02B_BROKEN_BADGE","M03_FATHERS_LEDGER","M03A_THE_WITNESS","M03B_STATION_FOUR"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M04D prerequisite " + mission_id)
			world.queue_free(); await process_frame; return false
		var mission: Dictionary = registry.call("get_mission",mission_id)
		for index in range((mission.get("objectives",[]) as Array).size()): progression.call("advance_objective",mission_id,index)
		if mission_id == "M03_FATHERS_LEDGER": progression.call("record_mission_choice",mission_id,"samuel_journal_recovered",true)
		if mission_id == "M03A_THE_WITNESS":
			progression.call("record_mission_choice",mission_id,"second_copy_preserved",true)
			progression.call("record_mission_choice",mission_id,"evidence_strength",2)
		if not bool(progression.call("complete_active_mission","default")):
			push_error("FAIL: Could not complete M04D prerequisite " + mission_id)
			world.queue_free(); await process_frame; return false
	progression.call("set_return_location",home_position,home_yaw)
	var hard_choice := Node3D.new()
	hard_choice.set_script(load("res://scripts/campaign_hard_choice_site.gd"))
	hard_choice.call("configure",world,progression,player)
	world.add_child(hard_choice)
	if not bool(progression.call("start_mission","M04_SPLIT_FREQUENCY")):
		push_error("FAIL: M04 must unlock before M04D.")
		world.queue_free(); await process_frame; return false
	hard_choice.call("begin_campaign_mission","M04_SPLIT_FREQUENCY",home_position,home_yaw)
	await process_frame
	var branch_node := hard_choice.get_node("RescueAminaFirstChoice" if branch == "A" else "ProtectBroadcastFirstChoice") as Node3D
	player.global_position = branch_node.global_position + Vector3(0.0,0.0,1.0)
	if not bool(branch_node.call("interact_with_player",player)):
		push_error("FAIL: M04 branch " + branch + " must select before M04D.")
		world.queue_free(); await process_frame; return false
	var objective_node := hard_choice.get_node("AminaTransferConsole" if branch == "A" else "TariqBroadcastConsole") as Node3D
	player.global_position = objective_node.global_position + Vector3(0.0,0.0,1.0)
	if not bool(objective_node.call("interact_with_player",player)):
		push_error("FAIL: M04 branch " + branch + " selected objective must complete before M04D.")
		world.queue_free(); await process_frame; return false
	var vault := hard_choice.get_node("EvidenceChainVault") as Node3D
	player.global_position = vault.global_position + Vector3(0.0,0.0,1.0)
	if not bool(vault.call("interact_with_player",player)):
		push_error("FAIL: M04 branch " + branch + " evidence chain must be protected before M04D.")
		world.queue_free(); await process_frame; return false
	if not await _complete_paper_republic(world,progression,player,home_position,home_yaw):
		world.queue_free(); await process_frame; return false
	if not await _complete_investigation(world,progression,player,"M04B_DEAD_CURRENT","DeadCurrentCampaignSite",Vector2(18.875,4.125),["ShippingRecordTerminal","DamagedEquipmentLog","FerryServiceControl"],home_position,home_yaw):
		world.queue_free(); await process_frame; return false
	if not await _complete_investigation(world,progression,player,"M04C_BELOW_THE_LEASE","Quarry9IndustrialBasin",Vector2(24.5,12.125),["Quarry9LeaseArchive","ContractChainVerifier","LegalAidPressCopyDesk"],home_position,home_yaw):
		world.queue_free(); await process_frame; return false
	var dam_site := Node3D.new()
	dam_site.set_script(load("res://scripts/campaign_last_transmission_site.gd"))
	dam_site.call("configure",world,progression,player)
	world.add_child(dam_site)
	if not bool(progression.call("start_mission","M04D_THE_LAST_TRANSMISSION")):
		push_error("FAIL: Voice Under Water must unlock after The Hard Choice.")
		world.queue_free(); await process_frame; return false
	dam_site.call("begin_campaign_mission","M04D_THE_LAST_TRANSMISSION",home_position,home_yaw)
	await process_frame
	var archive := dam_site.get_node("AminaEngineeringArchive") as Node3D
	var rescue := dam_site.get_node("AminaRescueTrail") as Node3D
	if (branch == "A" and (not archive.visible or rescue.visible)) or (branch == "B" and (archive.visible or not rescue.visible)):
		push_error("FAIL: M04D must select the Amina engineering archive or rescue route from the M04 branch.")
		world.queue_free(); await process_frame; return false
	var amina_route := archive if branch == "A" else rescue
	player.global_position = amina_route.global_position + Vector3(0.0,0.0,1.0)
	if not bool(amina_route.call("interact_with_player",player)) or not bool(progression.call("get_mission_choice","M04D_THE_LAST_TRANSMISSION","amina_saved",false)):
		push_error("FAIL: M04D must locate Amina or her verified engineering archive.")
		world.queue_free(); await process_frame; return false
	var dam_vault := dam_site.get_node("DamEvidenceVault") as Node3D
	player.global_position = dam_vault.global_position + Vector3(0.0,0.0,1.0)
	if not bool(dam_vault.call("interact_with_player",player)):
		push_error("FAIL: M04D must preserve the dam evidence.")
		world.queue_free(); await process_frame; return false
	var snapshot: Dictionary = progression.call("to_dictionary")
	if not bool(progression.call("from_dictionary",snapshot)):
		push_error("FAIL: M04D Amina and dam evidence state must survive campaign save/restore.")
		world.queue_free(); await process_frame; return false
	var safeguards := dam_site.get_node("EssentialServicesSafeguardsConsole") as Node3D
	player.global_position = safeguards.global_position + Vector3(0.0,0.0,1.0)
	if not bool(safeguards.call("interact_with_player",player)):
		push_error("FAIL: M04D must agree safeguards for water and power continuity.")
		world.queue_free(); await process_frame; return false
	if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M04D_THE_LAST_TRANSMISSION") or str(progression.call("get_mission_choice","M04D_THE_LAST_TRANSMISSION","amina_contact_mode","")) != ("verified_archive" if branch == "A" else "rescued") or not bool(progression.call("get_mission_choice","M04D_THE_LAST_TRANSMISSION","dam_evidence_verified",false)) or str(progression.call("get_mission_choice","M04D_THE_LAST_TRANSMISSION","critical_service_safeguards","")) != "water_power_continuity" or not bool(progression.call("get_mission_choice","M04D_THE_LAST_TRANSMISSION","independent_engineer_handover",false)):
		push_error("FAIL: M04D branch " + branch + " must preserve Amina's testimony, dam evidence and service safeguards.")
		world.queue_free(); await process_frame; return false
	if not player.global_position.is_equal_approx(home_position) or dam_site.visible or dam_site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M04D branch " + branch + " must return to Kalo and release the dam site stream pin.")
		world.queue_free(); await process_frame; return false
	world.queue_free()
	await process_frame
	return true

func _run_test() -> void:
	if not await _run_branch("A"):
		quit(1); return
	if not await _run_branch("B"):
		quit(1); return
	print("CAMPAIGN_LAST_TRANSMISSION_PLAYTHROUGH=PASS (Amina already rescued/archive and moved/rescue routes, dam evidence, save/restore and essential-service safeguards)")
	quit(0)

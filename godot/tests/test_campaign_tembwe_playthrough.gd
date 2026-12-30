extends SceneTree

class TestWorld:
	extends Node3D
	var landcover: Array = []
	var elevation: Array = []
	var stream_update_count := 0
	func _height_at_cell_offset(row: int, col: int, x: float, y: float) -> float:
		var a := float(elevation[row][col]); var b := float(elevation[row][col + 1])
		var c := float(elevation[row + 1][col]); var d := float(elevation[row + 1][col + 1])
		if x + y <= 1.0: return a * (1.0 - x - y) + b * x + c * y
		return b * (1.0 - y) + c * (1.0 - x) + d * (x + y - 1.0)
	func _world_to_chunk_coords(position: Vector3) -> Vector2i:
		return Vector2i(floori((position.x + 15000.0) / 2500.0), floori((15000.0 - position.z) / 2500.0))
	func _update_terrain_streaming(_position: Vector3) -> void:
		stream_update_count += 1

func _initialize() -> void:
	call_deferred("_run_test")

func _make_scenario() -> Dictionary:
	var world := TestWorld.new()
	var geo_file := FileAccess.open("res://data/geography.json", FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json", FileAccess.READ)
	world.landcover = (JSON.parse_string(geo_file.get_as_text()) as Dictionary).get("landcover_raster", [])
	world.elevation = JSON.parse_string(elevation_file.get_as_text())
	root.add_child(world)
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var progression: Node = progression_script.new()
	world.add_child(progression)
	var registry: RefCounted = registry_script.new()
	progression.call("configure", registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(540.0, 150.0, -280.0)
	player.rotation.y = 0.42
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	for mission_id in ["M01_BLACKOUT_ATOLL", "M01B_BANDARI_CROSSING", "M01C_GREEN_FRONT"]:
		if not bool(progression.call("start_mission", mission_id)):
			return {"world":world,"error":"Could not complete prerequisite " + mission_id}
		var mission: Dictionary = registry.call("get_mission", mission_id)
		var objectives: Array = mission.get("objectives", [])
		for index in range(objectives.size()): progression.call("advance_objective", mission_id, index)
		progression.call("complete_active_mission", "default")
	progression.call("set_return_location", home_position, home_yaw)
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_tembwe_site.gd"))
	site.call("configure", world, progression, player)
	world.add_child(site)
	progression.call("start_mission", "M02_CANOPY_FIRE")
	site.call("begin_campaign_mission", "M02_CANOPY_FIRE", home_position, home_yaw)
	return {"world":world,"progression":progression,"player":player,"site":site,"home_position":home_position,"home_yaw":home_yaw}

func _run_test() -> void:
	var actor_script := load("res://scripts/tembwe_objective_actor.gd") as Script
	var group_script := load("res://scripts/tembwe_resident_group.gd") as Script
	if actor_script == null or group_script == null:
		push_error("FAIL: Tembwe mission actor and resident escort scripts must load.")
		quit(1); return
	var scenario := _make_scenario()
	if scenario.has("error"):
		push_error("FAIL: " + str(scenario["error"]))
		scenario["world"].queue_free(); await process_frame; quit(1); return
	var world: TestWorld = scenario["world"]
	var progression: Node = scenario["progression"]
	var player: CharacterBody3D = scenario["player"]
	var site: Node3D = scenario["site"]
	await process_frame
	if str(progression.call("get_current_objective")) != "Help residents reach safety":
		push_error("FAIL: M02 must begin with the canonical resident evacuation objective.")
		world.queue_free(); await process_frame; quit(1); return
	var nalia := site.get_node("TembweVillage/NaliaTembwe/NaliaObjective") as Node3D
	player.global_position = nalia.global_position + Vector3(0.0,0.0,1.0)
	if not bool(nalia.call("interact_with_player", player)) or not bool(nalia.call("interact_with_player", player)) or not bool(site.call("is_escorting_residents")):
		push_error("FAIL: Nalia's dialogue must start a real resident evacuation group.")
		world.queue_free(); await process_frame; quit(1); return
	var fire_a := site.get_node("ForestEdgeFireFront/FireFrontWest/WaterPointWest/FireResponseWest") as Node3D
	var fire_b := site.get_node("ForestEdgeFireFront/FireFrontEast/WaterPointEast/FireResponseEast") as Node3D
	player.global_position = fire_a.global_position + Vector3(0.0,0.0,1.0)
	if not bool(fire_a.call("interact_with_player", player)) or bool(site.call("is_fire_active", 0)):
		push_error("FAIL: West fire front must be suppressed by the water-point interaction.")
		world.queue_free(); await process_frame; quit(1); return
	var snapshot: Dictionary = progression.call("to_dictionary")
	progression.call("record_mission_choice", "M02_CANOPY_FIRE", "fire_front_0_suppressed", false)
	if not bool(progression.call("from_dictionary", snapshot)) or not bool(progression.call("get_mission_choice", "M02_CANOPY_FIRE", "fire_front_0_suppressed", false)):
		push_error("FAIL: M02 fire-response evidence must survive campaign save/restore.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = fire_b.global_position + Vector3(0.0,0.0,1.0)
	if not bool(fire_b.call("interact_with_player", player)) or bool(site.call("is_fire_active", 1)):
		push_error("FAIL: East fire front must be suppressed by the second water point.")
		world.queue_free(); await process_frame; quit(1); return
	var safe_zone := site.get_node("TembweSafeZone/ResidentSafeZone") as Node3D
	player.global_position = safe_zone.global_position
	var group := site.get_node("TembweResidents") as Node3D
	group.global_position = safe_zone.global_position
	group.call("stop_following")
	player.global_position = safe_zone.global_position + Vector3(0.0,0.0,1.0)
	if not bool(site.call("are_residents_safe")) or not bool(safe_zone.call("interact_with_player", player)):
		push_error("FAIL: Residents may only be marked safe after the escort group reaches the protected clearing and both fires are out.")
		world.queue_free(); await process_frame; quit(1); return
	if int(progression.get("current_objective_index")) != 1 or not bool(progression.call("get_mission_choice", "M02_CANOPY_FIRE", "residents_safe", false)):
		push_error("FAIL: M02 must persist safe evacuation before records objective.")
		world.queue_free(); await process_frame; quit(1); return
	var records := site.get_node("VillageRecordsShelter/ElderRecordsArchive") as Node3D
	player.global_position = records.global_position + Vector3(0.0,0.0,1.0)
	if not bool(records.call("interact_with_player", player)) or int(progression.get("current_objective_index")) != 2:
		push_error("FAIL: Elder Njoroge's records must be preserved after the village is safe.")
		world.queue_free(); await process_frame; quit(1); return
	var evidence := site.get_node("RedDustRelocationBoard/PaymentNoticeEvidence") as Node3D
	player.global_position = evidence.global_position + Vector3(0.0,0.0,1.0)
	if not bool(evidence.call("interact_with_player", player)):
		push_error("FAIL: The altered relocation notices must reveal the Red Dust payment trail.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M02_CANOPY_FIRE"):
		push_error("FAIL: Identifying the group that paid for the notices must complete M02.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("get_mission_choice", "M02_CANOPY_FIRE", "village_records_preserved", false)) or not bool(progression.call("get_mission_choice", "M02_CANOPY_FIRE", "red_dust_payment_traced", false)) or int(progression.call("get_mission_choice", "M02_CANOPY_FIRE", "green_front_trust", 0)) != 1:
		push_error("FAIL: M02 must retain records, payment-trail evidence and community trust outcomes.")
		world.queue_free(); await process_frame; quit(1); return
	if not player.global_position.is_equal_approx(scenario["home_position"]) or site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M02 completion must return Jabari to Kalo and release the forest stream anchor.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_TEMBWE_PLAYTHROUGH_TESTS=PASS (Nalia dialogue, resident evacuation, two fire-response interactions, save/restore, safe-zone gate, Njoroge records, Red Dust payment evidence, trust and Kalo return)")
	world.queue_free(); await process_frame; quit(0)









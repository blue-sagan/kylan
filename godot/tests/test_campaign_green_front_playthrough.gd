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
	var geography_file := FileAccess.open("res://data/geography.json", FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json", FileAccess.READ)
	var geography: Dictionary = JSON.parse_string(geography_file.get_as_text())
	world.landcover = geography.get("landcover_raster", [])
	world.elevation = JSON.parse_string(elevation_file.get_as_text())
	root.add_child(world)
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var site_script := load("res://scripts/campaign_green_front_site.gd") as Script
	var registry: RefCounted = registry_script.new()
	var progression: Node = progression_script.new()
	world.add_child(progression)
	progression.call("configure", registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(540.0, 150.0, -280.0)
	player.rotation.y = 0.42
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	progression.call("start_mission", "M01_BLACKOUT_ATOLL")
	for index in range(4): progression.call("advance_objective", "M01_BLACKOUT_ATOLL", index)
	progression.call("complete_active_mission", "default")
	progression.call("start_mission", "M01B_BANDARI_CROSSING")
	for index in range(4): progression.call("advance_objective", "M01B_BANDARI_CROSSING", index)
	progression.call("complete_active_mission", "default")
	progression.call("set_return_location", home_position, home_yaw)
	var site := Node3D.new()
	site.set_script(site_script)
	site.call("configure", world, progression, player)
	world.add_child(site)
	progression.call("start_mission", "M01C_GREEN_FRONT")
	site.call("begin_campaign_mission", "M01C_GREEN_FRONT", home_position, home_yaw)
	return {"world":world,"progression":progression,"player":player,"site":site,"home_position":home_position,"home_yaw":home_yaw}


func _run_test() -> void:
	var actor_script := load("res://scripts/green_front_objective_actor.gd") as Script
	var group_script := load("res://scripts/green_front_household_group.gd") as Script
	if actor_script == null or group_script == null:
		push_error("FAIL: M01C objective actor or displaced household group script is missing.")
		quit(1); return
	var scenario := _make_scenario()
	var world: TestWorld = scenario["world"]
	var progression: Node = scenario["progression"]
	var player: CharacterBody3D = scenario["player"]
	var site: Node3D = scenario["site"]
	await process_frame
	if str(progression.call("get_current_objective")) != "Locate the missing KWFS register":
		push_error("FAIL: M01C must begin with the canonical KWFS register objective.")
		world.queue_free(); await process_frame; quit(1); return
	var leah := site.get_node("GreenFrontSafehouse/LeahWambui") as Node3D
	player.global_position = leah.global_position + Vector3(0.0, 0.0, 1.0)
	for dialogue_step in range(3):
		if not bool(leah.call("interact_with_player", player)):
			push_error("FAIL: Leah's canonical community-first dialogue step " + str(dialogue_step) + " must be available before the register is delivered.")
			world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("get_mission_choice", "M01C_GREEN_FRONT", "leah_first_contact", false)) or not bool(progression.call("get_mission_choice", "M01C_GREEN_FRONT", "leah_community_test_explained", false)):
		push_error("FAIL: Leah's initial contact must explain the community-first test without advancing the mission.")
		world.queue_free(); await process_frame; quit(1); return
	if int(progression.get("current_objective_index")) != 0:
		push_error("FAIL: Early dialogue with Leah must not skip the KWFS register objective.")
		world.queue_free(); await process_frame; quit(1); return
	var register := site.get_node("MissingKWFSRegisterSite/KWFSRegisterCache") as Node3D
	player.global_position = register.global_position + Vector3(0.0,0.0,1.0)
	if not bool(register.call("interact_with_player", player)) or int(progression.get("current_objective_index")) != 1:
		push_error("FAIL: Recovering the KWFS register must advance the first objective.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(progression.call("get_mission_choice", "M01C_GREEN_FRONT", "kwfs_register_recovered", false)):
		push_error("FAIL: Campaign must record the missing KWFS register as recovered.")
		world.queue_free(); await process_frame; quit(1); return
	var snapshot: Dictionary = progression.call("to_dictionary")
	progression.call("record_mission_choice", "M01C_GREEN_FRONT", "kwfs_register_recovered", false)
	if not bool(progression.call("from_dictionary", snapshot)) or not bool(progression.call("get_mission_choice", "M01C_GREEN_FRONT", "kwfs_register_recovered", false)):
		push_error("FAIL: Loading campaign progress must restore the recovered KWFS register.")
		world.queue_free(); await process_frame; quit(1); return
	var start := site.get_node("DisplacedHouseholdsCamp/StartHouseholdRelocation") as Node3D
	var group := site.get_node("GreenFrontHouseholds") as Node3D
	var safe_zone := site.get_node("GreenFrontSafehouse/HouseholdSafeZone") as Node3D
	player.global_position = start.global_position + Vector3(0.0,0.0,1.0)
	if not bool(start.call("interact_with_player", player)) or not bool(site.call("is_escorting_households")):
		push_error("FAIL: Starting M01C relocation must cause the displaced households to follow Jabari.")
		world.queue_free(); await process_frame; quit(1); return
	if bool(safe_zone.call("is_available_for_player")):
		push_error("FAIL: Safehouse arrival must not be accepted before households reach the relief point.")
		world.queue_free(); await process_frame; quit(1); return
	var safe_world: Vector3 = site.call("_map_position_to_world", Vector2(27.52,11.42))
	group.global_position = safe_world
	group.call("stop_following")
	player.global_position = safe_zone.global_position + Vector3(0.0,0.0,1.0)
	if not bool(site.call("are_households_at_safehouse")) or not bool(safe_zone.call("interact_with_player", player)):
		push_error("FAIL: Relocating households to the Green Front safehouse must complete the second objective.")
		world.queue_free(); await process_frame; quit(1); return
	if int(progression.get("current_objective_index")) != 2 or not bool(progression.call("get_mission_choice", "M01C_GREEN_FRONT", "displaced_households_relocated", false)):
		push_error("FAIL: M01C must persist the household relocation proof and unlock Leah's final handoff.")
		world.queue_free(); await process_frame; quit(1); return
	if not bool(leah.call("is_available_for_player")):
		push_error("FAIL: Leah must not accept the register until both it and the households are safe.")
		world.queue_free(); await process_frame; quit(1); return
	player.global_position = leah.global_position + Vector3(0.0,0.0,1.0)
	if not bool(leah.call("interact_with_player", player)):
		push_error("FAIL: Leah must accept the register after the households are relocated.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M01C_GREEN_FRONT"):
		push_error("FAIL: Leah's final handoff must complete M01C.")
		world.queue_free(); await process_frame; quit(1); return
	if int(progression.call("get_mission_choice", "M01C_GREEN_FRONT", "leah_trust", 0)) != 1 or not bool(progression.call("get_mission_choice", "M01C_GREEN_FRONT", "ndovu_route_unlocked", false)):
		push_error("FAIL: Completing M01C must set Leah trust and unlock the Kivu-Nyika sector.")
		world.queue_free(); await process_frame; quit(1); return
	if not player.global_position.is_equal_approx(scenario["home_position"]) or site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: Completing M01C must return Jabari to Kalo and release its streamed forest anchor.")
		world.queue_free(); await process_frame; quit(1); return
	if not progression.call("get_available_missions").has("M02_CANOPY_FIRE"):
		push_error("FAIL: Completing M01C must unlock the canonical Kivu-Nyika opening mission M02.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_GREEN_FRONT_PLAYTHROUGH_TESTS=PASS (Leah's community-first dialogue, KWFS register, household escort/arrival, register handoff, trust, Kivu-Nyika unlock, save/restore and Kalo return)")
	world.queue_free()
	await process_frame
	quit(0)

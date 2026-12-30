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

func _run_test() -> void:
	var world := TestWorld.new()
	var geo_file := FileAccess.open("res://data/geography.json", FileAccess.READ)
	var elevation_file := FileAccess.open("res://data/elevation.json", FileAccess.READ)
	world.landcover = (JSON.parse_string(geo_file.get_as_text()) as Dictionary).get("landcover_raster", [])
	world.elevation = JSON.parse_string(elevation_file.get_as_text())
	root.add_child(world)
	var progression_script := load("res://scripts/campaign_progression.gd") as Script
	var registry_script := load("res://scripts/campaign_mission_registry.gd") as Script
	var progression: Node = progression_script.new()
	world.add_child(progression)
	var registry: RefCounted = registry_script.new()
	progression.call("configure", registry)
	var player := CharacterBody3D.new()
	player.position = Vector3(540.0,150.0,-280.0)
	player.rotation.y = 0.3
	world.add_child(player)
	var home_position := player.global_position
	var home_yaw := player.global_rotation.y
	for mission_id in ["M01_BLACKOUT_ATOLL","M01B_BANDARI_CROSSING","M01C_GREEN_FRONT","M02_CANOPY_FIRE","M02A_ASH_LINE"]:
		if not bool(progression.call("start_mission",mission_id)):
			push_error("FAIL: Could not complete M02B prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
		var mission: Dictionary = registry.call("get_mission",mission_id)
		var objectives: Array = mission.get("objectives",[])
		for index in range(objectives.size()): progression.call("advance_objective",mission_id,index)
		if not bool(progression.call("complete_active_mission","default")):
			push_error("FAIL: Could not complete M02B prerequisite " + mission_id)
			world.queue_free(); await process_frame; quit(1); return
	progression.call("set_return_location",home_position,home_yaw)
	var site := Node3D.new()
	site.set_script(load("res://scripts/campaign_chain_of_custody_site.gd"))
	site.call("configure",world,progression,player)
	world.add_child(site)
	if not bool(progression.call("start_mission","M02B_BROKEN_BADGE")):
		push_error("FAIL: M02B must unlock after Smoke on the Ridge.")
		world.queue_free(); await process_frame; quit(1); return
	site.call("begin_campaign_mission","M02B_BROKEN_BADGE",home_position,home_yaw)
	await process_frame
	var saboteur := site.get_node("IRGSaboteur") as CharacterBody3D
	saboteur.call("apply_damage",100.0)
	if not bool(progression.call("get_mission_choice","M02B_BROKEN_BADGE","saboteur_neutralized",false)):
		push_error("FAIL: Optional combat resolution must be recorded when the IRG saboteur is neutralized.")
		world.queue_free(); await process_frame; quit(1); return
	var gate := site.get_node("SubstationGate") as Node3D
	player.global_position = gate.global_position + Vector3(0.0,0.0,1.0)
	if not bool(gate.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 1:
		push_error("FAIL: Reaching the abandoned MP substation must unlock K.C.'s manifest objective.")
		world.queue_free(); await process_frame; quit(1); return
	var kc := site.get_node("KCContact") as CharacterBody3D
	player.global_position = kc.global_position + Vector3(0.0,0.0,1.0)
	if not bool(kc.call("interact_with_player",player)) or int(progression.get("current_objective_index")) != 2 or not bool(kc.call("is_following")):
		push_error("FAIL: K.C. must preserve the manifest and join the player as an active companion contact.")
		world.queue_free(); await process_frame; quit(1); return
	var snapshot: Dictionary = progression.call("to_dictionary")
	if not bool(progression.call("from_dictionary",snapshot)) or not bool(progression.call("get_mission_choice","M02B_BROKEN_BADGE","kc_manifest_preserved",false)):
		push_error("FAIL: K.C. manifest evidence and trust must survive campaign save/restore.")
		world.queue_free(); await process_frame; quit(1); return
	var verified := site.get_node("VerifiedManifestCopy") as Node3D
	player.global_position = verified.global_position + Vector3(0.0,0.0,1.0)
	if not bool(verified.call("interact_with_player",player)):
		push_error("FAIL: The verified manifest copy must complete the evidence extraction route.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.get("progression_state")) != "idle" or not progression.call("get_completed_mission_ids").has("M02B_BROKEN_BADGE"):
		push_error("FAIL: M02B completion must be committed to campaign progression.")
		world.queue_free(); await process_frame; quit(1); return
	if str(progression.call("get_mission_choice","M02B_BROKEN_BADGE","manifest_evidence_type","")) != "verified_copy" or int(progression.call("get_mission_choice","M02B_BROKEN_BADGE","kc_trust",0)) != 1:
		push_error("FAIL: M02B must persist the selected evidence path and K.C. trust.")
		world.queue_free(); await process_frame; quit(1); return
	if not is_instance_valid(kc) or kc.get_parent() != world or not kc.is_in_group("campaign_contacts") or not kc.is_in_group("campaign_companions") or not bool(kc.call("is_following")):
		push_error("FAIL: K.C. must remain in the world as an optional companion after mission completion.")
		world.queue_free(); await process_frame; quit(1); return
	if not player.global_position.is_equal_approx(home_position) or site.visible or site.is_in_group("world_stream_anchors"):
		push_error("FAIL: M02B must return the player to Kalo and release the substation stream anchor.")
		world.queue_free(); await process_frame; quit(1); return
	print("CAMPAIGN_CHAIN_OF_CUSTODY_PLAYTHROUGH=PASS (substation access, optional saboteur combat, K.C. rescue, manifest preservation, save/restore, verified-copy extraction, trust and persistent companion)")
	world.queue_free(); await process_frame; quit(0)

extends Node3D
class_name KylanBandariCampaignSite

const DEPLOY_MAP_POSITION := Vector2(28.60, 11.10)
const SITE_MAP_POSITION := Vector2(28.625, 11.125)
const DEPLOY_YAW := 2.03
const SITE_WORLD_POSITION := Vector3(13625.0, 150.0, 3875.0)

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _escort_group: Node3D
var _site_active := false
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _objective_actors: Array[Node3D] = []


func configure(world: Node3D, progression: Node, player: CharacterBody3D) -> void:
	_world = world
	_progression = progression
	_player = player
	position = SITE_WORLD_POSITION
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y


func _ready() -> void:
	name = "BandariCampaignSite"
	visible = false
	_build_port_environment()
	_build_nuru_office()
	_build_cargo_yard()
	_build_family_holding_area()
	_build_safe_district()
	_build_ledger_office()
	_build_manifest_board()
	_build_rescue_group()
	_build_objective_actors()
	_set_site_collisions_enabled(false)
	if is_instance_valid(_progression):
		if not _progression.is_connected("mission_started", _on_mission_started):
			_progression.connect("mission_started", _on_mission_started)
		if not _progression.is_connected("mission_completed", _on_mission_completed):
			_progression.connect("mission_completed", _on_mission_completed)
		if not _progression.is_connected("progression_changed", _sync_site_state):
			_progression.connect("progression_changed", _sync_site_state)
		_sync_site_state()


func get_deployment_world_position() -> Vector3:
	return _map_position_to_world(DEPLOY_MAP_POSITION) + Vector3(0.0, 1.15, 0.0)


func get_deployment_yaw() -> float:
	return DEPLOY_YAW


func get_stream_chunk_key() -> String:
	if not is_instance_valid(_world):
		return "4:11"
	var chunk: Vector2i = _world.call("_world_to_chunk_coords", SITE_WORLD_POSITION)
	return "%d:%d" % [chunk.y, chunk.x]


func is_escorting_civilians() -> bool:
	return is_instance_valid(_escort_group) and bool(_escort_group.call("is_following"))


func are_civilians_at_safe_district() -> bool:
	return is_instance_valid(_escort_group) and bool(_escort_group.call("are_at_safe_district"))


func begin_civilian_escort(player: Node) -> bool:
	if not is_instance_valid(_escort_group) or not is_instance_valid(player) or player != _player:
		return false
	if is_escorting_civilians():
		return false
	_escort_group.call("begin_following", player)
	print("Bandari families are following Jabari toward the safe district.")
	return true


func finish_civilian_escort() -> void:
	if is_instance_valid(_escort_group):
		_escort_group.call("stop_following")


func begin_campaign_mission(mission_id: String, home_position: Vector3, home_yaw: float) -> void:
	if mission_id != "M01B_BANDARI_CROSSING":
		return
	_home_position = home_position
	_home_yaw = home_yaw
	_activate_site()


func _sync_site_state() -> void:
	if not is_instance_valid(_progression):
		return
	if str(_progression.get("active_mission_id")) == "M01B_BANDARI_CROSSING" and str(_progression.get("progression_state")) in ["active", "failed"]:
		var saved_return: Dictionary = _progression.call("get_return_location")
		if bool(saved_return.get("valid", false)):
			_home_position = saved_return.get("position", _home_position)
			_home_yaw = float(saved_return.get("yaw", _home_yaw))
		_activate_site()
	else:
		_deactivate_site()


func _on_mission_started(mission_id: String) -> void:
	if mission_id == "M01B_BANDARI_CROSSING":
		_sync_site_state()


func _on_mission_completed(mission_id: String, _outcome_branch: String) -> void:
	if mission_id != "M01B_BANDARI_CROSSING":
		return
	var saved_return: Dictionary = _progression.call("get_return_location")
	if bool(saved_return.get("valid", false)):
		_home_position = saved_return.get("position", _home_position)
		_home_yaw = float(saved_return.get("yaw", _home_yaw))
	if is_instance_valid(_player):
		_player.global_position = _home_position
		_player.global_rotation = Vector3(0.0, _home_yaw, 0.0)
		_player.velocity = Vector3.ZERO
	finish_civilian_escort()
	_deactivate_site()
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming") and is_instance_valid(_player):
		_world.call("_update_terrain_streaming", _player.global_position)
		var city := _world.get_node_or_null("KaloCity")
		if is_instance_valid(city):
			city.call("update_streaming", _player.global_position, 1)
	print("Bandari records secured. Mainland return complete.")


func _activate_site() -> void:
	if _site_active:
		return
	_site_active = true
	visible = true
	_set_site_collisions_enabled(true)
	if not is_in_group("world_stream_anchors"):
		add_to_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming", _player.global_position if is_instance_valid(_player) else SITE_WORLD_POSITION)


func _deactivate_site() -> void:
	_site_active = false
	visible = false
	_set_site_collisions_enabled(false)
	if is_in_group("world_stream_anchors"):
		remove_from_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming") and is_instance_valid(_player):
		_world.call("_update_terrain_streaming", _player.global_position)


func _set_site_collisions_enabled(enabled: bool) -> void:
	for actor in _objective_actors:
		if is_instance_valid(actor) and actor.has_method("set_interaction_enabled"):
			actor.call("set_interaction_enabled", enabled)


func _map_position_to_world(map_position: Vector2) -> Vector3:
	var row_float := clampf(map_position.y * 4.0, 0.0, 119.999)
	var col_float := clampf(map_position.x * 4.0, 0.0, 119.999)
	var row := floori(row_float)
	var col := floori(col_float)
	var offset_x := col_float - float(col)
	var offset_y := row_float - float(row)
	var height := SITE_WORLD_POSITION.y
	if is_instance_valid(_world) and _world.has_method("_height_at_cell_offset"):
		height = float(_world.call("_height_at_cell_offset", row, col, offset_x, offset_y))
	var x := map_position.x * 1000.0 - 15000.0
	var z := 15000.0 - map_position.y * 1000.0
	return Vector3(x, height, z)


func _local_map_position(map_position: Vector2) -> Vector3:
	return _map_position_to_world(map_position) - SITE_WORLD_POSITION


func get_landcover_at_map_position(map_position: Vector2) -> String:
	if not is_instance_valid(_world):
		return "unknown"
	var raster: Array = _world.get("landcover")
	if raster.is_empty():
		return "unknown"
	var row := clampi(floori(map_position.y * 4.0), 0, raster.size() - 1)
	var row_values: Array = raster[row]
	if row_values.is_empty():
		return "unknown"
	var col := clampi(floori(map_position.x * 4.0), 0, row_values.size() - 1)
	return str(row_values[col])


func _build_port_environment() -> void:
	var quay := _add_box(self, "BandariQuay", Vector3(54.0, 0.7, 9.0), _local_map_position(Vector2(28.69, 11.10)), Color(0.32, 0.34, 0.33), Vector3.ZERO)
	quay.position.y += 0.35
	for index in range(6):
		var bollard := _add_cylinder(self, "QuayBollard_%02d" % index, 0.17, 0.17, 0.8, _local_map_position(Vector2(28.63 + float(index) * 0.012, 11.10)), Color(0.17, 0.19, 0.19))
		bollard.position.y += 0.4
	var canopy_center := _local_map_position(Vector2(28.60, 11.10))
	_add_box(self, "FishMarketCanopy", Vector3(22.0, 0.22, 10.0), canopy_center + Vector3(0.0, 3.4, 0.0), Color(0.53, 0.42, 0.28), Vector3.ZERO)
	for support_index in range(4):
		var support_x := -9.4 if support_index % 2 == 0 else 9.4
		var support_z := -4.1 if support_index < 2 else 4.1
		_add_box(self, "FishCanopySupport_%02d" % support_index, Vector3(0.22, 3.25, 0.22), canopy_center + Vector3(support_x, 1.62, support_z), Color(0.19, 0.20, 0.18), Vector3.ZERO)
	for stall_index in range(4):
		var stall_map := Vector2(28.56 + float(stall_index) * 0.018, 11.11)
		var stall := Node3D.new()
		stall.name = "BandariFishStall_%02d" % stall_index
		stall.position = _local_map_position(stall_map)
		add_child(stall)
		_add_box(stall, "Counter", Vector3(3.2, 1.0, 1.0), Vector3(0.0, 0.5, 0.0), Color(0.35, 0.23, 0.14), Vector3.ZERO)
		_add_box(stall, "Shade", Vector3(3.5, 0.12, 1.5), Vector3(0.0, 2.4, 0.0), [Color(0.58,0.43,0.27),Color(0.24,0.36,0.32),Color(0.56,0.52,0.38),Color(0.31,0.39,0.45)][stall_index], Vector3.ZERO)
		_add_box(stall, "IceCrate", Vector3(0.72, 0.42, 0.62), Vector3(-0.72, 1.2, 0.08), Color(0.61, 0.66, 0.62), Vector3.ZERO)
		_add_box(stall, "FishBasket", Vector3(0.68, 0.32, 0.58), Vector3(0.62, 1.15, -0.08), Color(0.47, 0.34, 0.20), Vector3.ZERO)
		_add_box(stall, "ProduceBasket", Vector3(0.55, 0.38, 0.48), Vector3(1.15, 1.16, 0.08), Color(0.38, 0.43, 0.22), Vector3.ZERO)
	for index in range(5):
		var container := Node3D.new()
		container.name = "IRG_Contract_Container_%02d" % index
		container.position = _local_map_position(Vector2(28.62 + float(index % 3) * 0.012, 11.12 + float(index / 3) * 0.025))
		add_child(container)
		_add_box(container, "ContainerBody", Vector3(6.0, 2.6, 2.5), Vector3(0.0, 1.3, 0.0), Color(0.25, 0.31, 0.29) if index % 2 == 0 else Color(0.36, 0.29, 0.20), Vector3.ZERO)
		for rib in range(5):
			_add_box(container, "Rib_%02d" % rib, Vector3(0.045, 2.35, 2.53), Vector3(-2.45 + float(rib) * 1.2, 1.3, 0.0), Color(0.12, 0.16, 0.15), Vector3.ZERO)
	var gantry := Node3D.new()
	gantry.name = "BandariCargoGantryCrane"
	gantry.position = _local_map_position(Vector2(28.66, 11.19))
	add_child(gantry)
	_add_box(gantry, "CraneLeftLeg", Vector3(0.48, 7.0, 0.55), Vector3(-4.3, 3.5, 0.0), Color(0.18, 0.23, 0.22), Vector3.ZERO)
	_add_box(gantry, "CraneRightLeg", Vector3(0.48, 7.0, 0.55), Vector3(4.3, 3.5, 0.0), Color(0.18, 0.23, 0.22), Vector3.ZERO)
	_add_box(gantry, "CraneGantryBeam", Vector3(9.2, 0.62, 0.72), Vector3(0.0, 7.0, 0.0), Color(0.22, 0.26, 0.24), Vector3.ZERO)
	_add_box(gantry, "CraneCabin", Vector3(1.7, 1.5, 1.5), Vector3(2.8, 6.0, 0.9), Color(0.30, 0.37, 0.35), Vector3.ZERO)
	_add_box(gantry, "CraneHoistCable", Vector3(0.08, 3.1, 0.08), Vector3(-1.2, 5.0, -0.1), Color(0.10, 0.12, 0.12), Vector3.ZERO)
	_add_box(gantry, "CraneHook", Vector3(0.36, 0.32, 0.18), Vector3(-1.2, 3.38, -0.1), Color(0.10, 0.13, 0.12), Vector3.ZERO)
	_add_box(self, "BandariPortGate", Vector3(0.45, 4.2, 22.0), _local_map_position(Vector2(28.70, 11.10)) + Vector3(0.0, 2.1, 0.0), Color(0.18, 0.21, 0.20), Vector3.ZERO)
	var sign := Label3D.new()
	sign.name = "BandariPortSign"
	sign.text = "BANDARI PORT\nFISH MARKET / CARGO OFFICE"
	sign.font_size = 25
	sign.pixel_size = 0.008
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = Color(0.93, 0.83, 0.62)
	sign.position = _local_map_position(Vector2(28.60, 11.07)) + Vector3(0.0, 5.0, 0.0)
	add_child(sign)


func _build_nuru_office() -> void:
	var office := Node3D.new()
	office.name = "PortWorkersAssociationOffice"
	office.position = _local_map_position(Vector2(28.56, 11.08))
	add_child(office)
	_add_box(office, "OfficeShell", Vector3(8.0, 4.2, 6.0), Vector3(0.0, 2.1, 0.0), Color(0.47,0.40,0.30), Vector3.ZERO)
	_add_box(office, "OfficeRoof", Vector3(8.6, 0.25, 6.5), Vector3(0.0, 4.25, 0.0), Color(0.19,0.22,0.21), Vector3.ZERO)
	_add_box(office, "OfficeDoor", Vector3(1.25, 2.2, 0.12), Vector3(0.0, 1.1, 3.05), Color(0.20,0.15,0.11), Vector3.ZERO)
	for side in [-1.0, 1.0]:
		_add_box(office, "OfficeWindowFrame_%s" % str(side), Vector3(1.35, 1.0, 0.16), Vector3(side * 2.35, 2.35, 3.07), Color(0.14, 0.18, 0.17), Vector3.ZERO)
		_add_box(office, "OfficeWindowGlass_%s" % str(side), Vector3(1.08, 0.74, 0.06), Vector3(side * 2.35, 2.35, 3.17), Color(0.20, 0.32, 0.34), Vector3.ZERO)
	_add_box(office, "OfficeEntryStep", Vector3(2.2, 0.24, 0.9), Vector3(0.0, 0.12, 3.4), Color(0.36, 0.34, 0.29), Vector3.ZERO)
	var nuru_visual := Node3D.new()
	nuru_visual.name = "NuruBakariVisual"
	nuru_visual.position = Vector3(1.65, 0.0, 3.8)
	office.add_child(nuru_visual)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.32, 0.19, 0.13)
	skin.roughness = 0.94
	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = Color(0.21, 0.29, 0.25)
	shirt.roughness = 0.92
	var trousers := StandardMaterial3D.new()
	trousers.albedo_color = Color(0.16, 0.18, 0.16)
	trousers.roughness = 0.96
	var torso := MeshInstance3D.new()
	torso.name = "PortWorkersShirt"
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.34
	torso_mesh.height = 1.05
	torso_mesh.radial_segments = 8
	torso.mesh = torso_mesh
	torso.material_override = shirt
	torso.position.y = 1.18
	nuru_visual.add_child(torso)
	var head := MeshInstance3D.new()
	head.name = "Head"
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head_mesh.radial_segments = 10
	head.mesh = head_mesh
	head.material_override = skin
	head.position.y = 1.95
	nuru_visual.add_child(head)
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		arm.name = "Arm_%s" % str(side)
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.11
		arm_mesh.height = 0.7
		arm_mesh.radial_segments = 8
		arm.mesh = arm_mesh
		arm.material_override = skin
		arm.position = Vector3(side * 0.39, 1.17, 0.02)
		arm.rotation.z = side * deg_to_rad(12.0)
		nuru_visual.add_child(arm)
		var leg := MeshInstance3D.new()
		leg.name = "Leg_%s" % str(side)
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.14
		leg_mesh.height = 0.9
		leg_mesh.radial_segments = 8
		leg.mesh = leg_mesh
		leg.material_override = trousers
		leg.position = Vector3(side * 0.16, 0.47, 0.0)
		nuru_visual.add_child(leg)
	var sign := Label3D.new()
	sign.name = "WorkersAssociationSign"
	sign.text = "BANDARI PORT WORKERS' ASSOCIATION"
	sign.font_size = 19
	sign.pixel_size = 0.007
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = Vector3(0.0, 3.45, 3.25)
	sign.modulate = Color(0.94,0.86,0.70)
	office.add_child(sign)
	var nuru := Node3D.new()
	nuru.name = "NuruBakari"
	nuru.set_script(load("res://scripts/bandari_objective_actor.gd"))
	nuru.call("configure", _progression, self, "nuru", 0, "Speak to Nuru Bakari", Vector3(0.0, 0.0, 4.2))
	office.add_child(nuru)


func _build_cargo_yard() -> void:
	var yard := Node3D.new()
	yard.name = "BandariCargoYard"
	yard.position = _local_map_position(Vector2(28.69, 11.20))
	add_child(yard)
	_add_box(yard, "CargoYardGround", Vector3(35.0, 0.18, 24.0), Vector3(0.0, 0.09, 0.0), Color(0.39,0.36,0.29), Vector3.ZERO)
	_add_box(yard, "LoadingCanopy", Vector3(17.0,0.18,8.0), Vector3(0.0,5.5,0.0), Color(0.21,0.25,0.24), Vector3.ZERO)
	_add_box(yard, "CanopyPostA", Vector3(0.22,5.4,0.22), Vector3(-8.0,2.7,0.0), Color(0.18,0.20,0.19), Vector3.ZERO)
	_add_box(yard, "CanopyPostB", Vector3(0.22,5.4,0.22), Vector3(8.0,2.7,0.0), Color(0.18,0.20,0.19), Vector3.ZERO)


func _build_family_holding_area() -> void:
	var holding := Node3D.new()
	holding.name = "StrandedFamiliesHoldingArea"
	holding.position = _local_map_position(Vector2(28.69,11.18))
	add_child(holding)
	_add_box(holding,"BusShelterRoof",Vector3(10.0,0.18,3.2),Vector3(0.0,2.8,0.0),Color(0.36,0.35,0.29),Vector3.ZERO)
	for index in range(3):
		_add_box(holding,"Bench_%02d" % index,Vector3(2.4,0.35,0.55),Vector3(-2.4 + float(index)*2.4,0.65,0.6),Color(0.31,0.22,0.14),Vector3.ZERO)
	_add_box(holding,"ReliefNoticeBoard",Vector3(1.8,2.1,0.12),Vector3(-4.8,1.5,-1.1),Color(0.44,0.40,0.31),Vector3.ZERO)
	var skip := Node3D.new()
	skip.name = "ProceedWithoutRescue"
	skip.set_script(load("res://scripts/bandari_objective_actor.gd"))
	skip.call("configure", _progression, self, "skip_rescue", 1, "Proceed to the ledger without helping", Vector3(3.0,0.0,1.5))
	holding.add_child(skip)
	var start := Node3D.new()
	start.name = "StartCivilianEscort"
	start.set_script(load("res://scripts/bandari_objective_actor.gd"))
	start.call("configure", _progression, self, "escort_start", 1, "Help the stranded families", Vector3(-3.0,0.0,1.5))
	holding.add_child(start)


func _build_safe_district() -> void:
	var district := Node3D.new()
	district.name = "BandariSafeDistrict"
	district.position = _local_map_position(Vector2(28.24,11.10))
	add_child(district)
	_add_box(district,"ReliefShelter",Vector3(10.0,3.2,6.0),Vector3(0.0,1.6,0.0),Color(0.58,0.52,0.39),Vector3.ZERO)
	_add_box(district,"ReliefRoof",Vector3(10.5,0.2,6.4),Vector3(0.0,3.3,0.0),Color(0.23,0.31,0.29),Vector3.ZERO)
	_add_box(district,"WaterPoint",Vector3(1.3,1.0,1.3),Vector3(7.0,0.5,2.0),Color(0.28,0.42,0.47),Vector3.ZERO)
	var sign := Label3D.new()
	sign.name = "SafeDistrictSign"
	sign.text = "BANDARI SAFE DISTRICT\nCIVILIAN RELIEF POINT"
	sign.font_size = 24
	sign.pixel_size = 0.008
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = Color(0.74,0.92,0.79)
	sign.position = Vector3(0.0,4.6,3.2)
	district.add_child(sign)
	var safe := Node3D.new()
	safe.name = "CivilianSafeDistrictObjective"
	safe.set_script(load("res://scripts/bandari_objective_actor.gd"))
	safe.call("configure",_progression,self,"safe_zone",1,"Confirm families reached the safe district",Vector3(0.0,0.0,6.0))
	district.add_child(safe)


func _build_ledger_office() -> void:
	var office := Node3D.new()
	office.name = "BandariPortLedgerOffice"
	office.position = _local_map_position(Vector2(28.70,11.14))
	add_child(office)
	_add_box(office,"LedgerOffice",Vector3(6.0,3.4,5.0),Vector3(0.0,1.7,0.0),Color(0.42,0.39,0.30),Vector3.ZERO)
	_add_box(office,"LedgerRoof",Vector3(6.4,0.2,5.4),Vector3(0.0,3.5,0.0),Color(0.19,0.22,0.22),Vector3.ZERO)
	_add_box(office,"LedgerDesk",Vector3(2.2,0.9,0.8),Vector3(0.0,0.65,1.2),Color(0.31,0.20,0.13),Vector3.ZERO)
	var actor := Node3D.new()
	actor.name = "PortLedgerCopy"
	actor.set_script(load("res://scripts/bandari_objective_actor.gd"))
	actor.call("configure",_progression,self,"ledger",2,"Recover a copy of the port ledger",Vector3(0.0,0.0,3.3))
	office.add_child(actor)


func _build_manifest_board() -> void:
	var board := Node3D.new()
	board.name = "IRGCargoManifestBoard"
	board.position = _local_map_position(Vector2(28.68,11.17)) + Vector3(10.0,0.0,7.0)
	add_child(board)
	_add_box(board,"ManifestBoard",Vector3(4.2,2.8,0.16),Vector3(0.0,1.5,0.0),Color(0.18,0.20,0.19),Vector3.ZERO)
	var sheet := Label3D.new()
	sheet.name = "ManifestSheet"
	sheet.text = "BANDARI CARGO MANIFEST\nCONTRACT: IRONCLAD RISK GROUP\nPUBLIC COVER: SECURITY & INFRASTRUCTURE CONTINUITY\nEQUIPMENT MOVED UNDER PORT RESTRICTIONS"
	sheet.font_size = 15
	sheet.pixel_size = 0.009
	sheet.modulate = Color(0.96,0.85,0.65)
	sheet.position = Vector3(0.0,1.55,0.12)
	board.add_child(sheet)
	var actor := Node3D.new()
	actor.name = "CargoContractorEvidence"
	actor.set_script(load("res://scripts/bandari_objective_actor.gd"))
	actor.call("configure",_progression,self,"manifest",3,"Inspect the cargo contractor manifest",Vector3(0.0,0.0,2.6))
	board.add_child(actor)


func _build_rescue_group() -> void:
	var escort_script := load("res://scripts/bandari_civilian_escort_group.gd") as Script
	if escort_script == null:
		push_error("Bandari civilian escort group script could not be loaded.")
		return
	_escort_group = Node3D.new()
	_escort_group.name = "BandariStrandedCivilianGroup"
	_escort_group.set_script(escort_script)
	_escort_group.position = _local_map_position(Vector2(28.69,11.18))
	_escort_group.call("configure", _map_position_to_world(Vector2(28.24,11.10)))
	add_child(_escort_group)


func _build_objective_actors() -> void:
	_objective_actors.clear()
	for node in find_children("*", "Node", true, false):
		if node.is_in_group("campaign_objectives"):
			_objective_actors.append(node as Node3D)


func _add_box(parent: Node3D, node_name: String, size: Vector3, local_position: Vector3, color: Color, local_rotation: Vector3) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	mesh_node.material_override = material
	mesh_node.position = local_position
	mesh_node.rotation = local_rotation
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh_node)
	return mesh_node


func _add_cylinder(parent: Node3D, node_name: String, top_radius: float, bottom_radius: float, height: float, local_position: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 10
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	node.material_override = material
	node.position = local_position
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node



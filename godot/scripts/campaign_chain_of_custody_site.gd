extends Node3D
class_name KylanChainOfCustodyCampaignSite

const MISSION_ID := "M02B_BROKEN_BADGE"
const DEPLOY_MAP_POSITION := Vector2(17.0,20.125)
const SITE_MAP_POSITION := Vector2(17.0,20.125)
const DEPLOY_YAW := -0.35

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _site_active := false
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _objective_actors: Array[Node3D] = []
var _kc: CharacterBody3D
var _saboteur: CharacterBody3D

func configure(world: Node3D, progression: Node, player: CharacterBody3D) -> void:
	_world = world
	_progression = progression
	_player = player
	position = _map_position_to_world(SITE_MAP_POSITION)
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y

func _ready() -> void:
	name = "ChainOfCustodyCampaignSite"
	visible = false
	_build_substation()
	_build_generator()
	_build_characters()
	_build_manifest_options()
	_set_collisions_enabled(false)
	if is_instance_valid(_progression):
		if not _progression.is_connected("mission_started", _on_mission_started):
			_progression.connect("mission_started", _on_mission_started)
		if not _progression.is_connected("mission_completed", _on_mission_completed):
			_progression.connect("mission_completed", _on_mission_completed)
		if not _progression.is_connected("progression_changed", _sync_site_state):
			_progression.connect("progression_changed", _sync_site_state)
		_sync_site_state()

func get_deployment_world_position() -> Vector3:
	return _map_position_to_world(DEPLOY_MAP_POSITION) + Vector3.UP

func get_deployment_yaw() -> float:
	return DEPLOY_YAW

func get_stream_chunk_key() -> String:
	if not is_instance_valid(_world):
		return "8:6"
	var chunk: Vector2i = _world.call("_world_to_chunk_coords", position)
	return "%d:%d" % [chunk.y, chunk.x]

func get_landcover_at_map_position(map_position: Vector2) -> String:
	if not is_instance_valid(_world):
		return "unknown"
	var raster: Array = _world.get("landcover")
	if raster.is_empty():
		return "unknown"
	var row := clampi(floori(map_position.y * 4.0), 0, raster.size() - 1)
	var col := clampi(floori(map_position.x * 4.0), 0, raster[row].size() - 1)
	return str(raster[row][col])

func begin_campaign_mission(mission_id: String, home_position: Vector3, home_yaw: float) -> void:
	if mission_id != MISSION_ID:
		return
	_home_position = home_position
	_home_yaw = home_yaw
	_activate_site()

func _sync_site_state() -> void:
	if not is_instance_valid(_progression):
		return
	if str(_progression.get("active_mission_id")) == MISSION_ID and str(_progression.get("progression_state")) in ["active","failed"]:
		var saved_return: Dictionary = _progression.call("get_return_location")
		if bool(saved_return.get("valid",false)):
			_home_position = saved_return.get("position",_home_position)
			_home_yaw = float(saved_return.get("yaw",_home_yaw))
		_activate_site()
		if is_instance_valid(_kc) and is_instance_valid(_player) and bool(_progression.call("get_mission_choice", MISSION_ID, "kc_manifest_preserved", false)):
			_kc.call("begin_following", _player)
	else:
		_deactivate_site()

func _on_mission_started(mission_id: String) -> void:
	if mission_id == MISSION_ID: _sync_site_state()

func _on_mission_completed(mission_id: String, _branch: String) -> void:
	if mission_id != MISSION_ID: return
	if is_instance_valid(_player):
		_player.global_position = _home_position
		_player.global_rotation = Vector3(0.0,_home_yaw,0.0)
		_player.velocity = Vector3.ZERO
	if is_instance_valid(_kc) and _kc.has_method("promote_to_companion"):
		_kc.call("promote_to_companion", _world, _player)
	_deactivate_site()
	if is_instance_valid(_world) and is_instance_valid(_player) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position)
		var city := _world.get_node_or_null("KaloCity")
		if is_instance_valid(city): city.call("update_streaming",_player.global_position,1)
	print("K.C. contact established. Arms-transfer evidence secured.")

func _activate_site() -> void:
	if _site_active: return
	_site_active = true
	visible = true
	_set_collisions_enabled(true)
	if is_instance_valid(_saboteur):
		_saboteur.set_physics_process(true)
		_saboteur.call("set_target",_player)
	if not is_in_group("world_stream_anchors"): add_to_group("world_stream_anchors")
	if is_instance_valid(_world) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position if is_instance_valid(_player) else position)

func _deactivate_site() -> void:
	_site_active = false
	visible = false
	_set_collisions_enabled(false)
	if is_instance_valid(_saboteur):
		_saboteur.call("set_target",null)
		_saboteur.set_physics_process(false)
	if is_in_group("world_stream_anchors"): remove_from_group("world_stream_anchors")
	if is_instance_valid(_world) and is_instance_valid(_player) and _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming",_player.global_position)

func _set_collisions_enabled(enabled: bool) -> void:
	for actor in _objective_actors:
		if actor == _kc and is_instance_valid(_kc) and _kc.get_parent() != self:
			continue
		if is_instance_valid(actor) and actor.has_method("set_interaction_enabled"):
			actor.call("set_interaction_enabled",enabled)
	if is_instance_valid(_kc) and _kc.get_parent() == self: _kc.set("collision_layer",1 if enabled else 0)

func _build_substation() -> void:
	var compound := Node3D.new()
	compound.name = "KirinyagaSubstation"
	add_child(compound)
	_add_box(compound,"ControlBuilding",Vector3(15.0,5.0,11.0),Vector3(0.0,2.5,0.0),Color(0.38,0.42,0.4))
	_add_box(compound,"FlatRoof",Vector3(15.8,0.35,11.8),Vector3(0.0,5.15,0.0),Color(0.16,0.2,0.19))
	_add_box(compound,"RollerDoor",Vector3(3.2,3.1,0.16),Vector3(0.0,1.55,5.58),Color(0.12,0.15,0.15))
	_add_box(compound,"MPInsigniaPanel",Vector3(2.1,1.3,0.12),Vector3(5.0,3.1,5.6),Color(0.12,0.22,0.32))
	_add_box(compound,"PerimeterFenceNorth",Vector3(44.0,2.0,0.22),Vector3(0.0,1.0,-19.0),Color(0.2,0.23,0.22))
	_add_box(compound,"PerimeterFenceSouth",Vector3(44.0,2.0,0.22),Vector3(0.0,1.0,19.0),Color(0.2,0.23,0.22))
	_add_box(compound,"PerimeterFenceEast",Vector3(0.22,2.0,38.0),Vector3(22.0,1.0,0.0),Color(0.2,0.23,0.22))
	_add_box(compound,"PerimeterFenceWest",Vector3(0.22,2.0,38.0),Vector3(-22.0,1.0,0.0),Color(0.2,0.23,0.22))

func _build_generator() -> void:
	var generator := Node3D.new()
	generator.name = "SubstationGenerator"
	generator.position = Vector3(-12.0,0.0,-7.0)
	add_child(generator)
	_add_box(generator,"GeneratorBody",Vector3(3.2,1.8,1.8),Vector3(0.0,1.0,0.0),Color(0.22,0.27,0.25))
	_add_box(generator,"FuelTank",Vector3(1.2,0.6,1.0),Vector3(0.0,2.0,0.0),Color(0.4,0.32,0.16))
	_add_box(generator,"Exhaust",Vector3(0.18,1.1,0.18),Vector3(0.9,2.25,0.0),Color(0.1,0.1,0.1))

func _build_characters() -> void:
	var kc_script := load("res://scripts/kc_companion_contact.gd") as Script
	var enemy_script := load("res://scripts/enemy_ai.gd") as Script
	if kc_script == null or enemy_script == null:
		push_error("M02B K.C. contact or enemy AI script unavailable.")
		return
	_kc = CharacterBody3D.new()
	_kc.name = "KCContact"
	_kc.position = Vector3(-5.0,0.0,-4.0)
	_kc.set_script(kc_script)
	_kc.call("configure",_progression)
	add_child(_kc)
	_objective_actors.append(_kc)
	_saboteur = CharacterBody3D.new()
	_saboteur.name = "IRGSaboteur"
	_saboteur.position = Vector3(10.0,0.0,-8.0)
	_saboteur.set_script(enemy_script)
	_saboteur.set("max_health",60.0)
	_saboteur.set("detection_range",35.0)
	_saboteur.set("attack_damage",6.0)
	add_child(_saboteur)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	_saboteur.add_child(shape)
	var mesh := MeshInstance3D.new()
	mesh.name = "IRGContractor"
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.4
	capsule_mesh.height = 1.8
	mesh.mesh = capsule_mesh
	mesh.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22,0.18,0.16)
	mesh.material_override = mat
	_saboteur.add_child(mesh)
	_saboteur.set_physics_process(false)
	_saboteur.connect("died",_on_saboteur_died)

func _build_manifest_options() -> void:
	var objective_script := load("res://scripts/campaign_objective_interactable.gd") as Script
	var manifest_script := load("res://scripts/chain_of_custody_manifest.gd") as Script
	if objective_script == null or manifest_script == null:
		push_error("M02B objective or manifest interaction script unavailable.")
		return
	var gate := Node3D.new()
	gate.name = "SubstationGate"
	gate.position = Vector3(0.0,0.2,8.0)
	gate.set_script(objective_script)
	gate.call("configure",_progression,MISSION_ID,0,"Reach the abandoned MP substation")
	add_child(gate)
	_objective_actors.append(gate)
	if is_instance_valid(_kc):
		_kc.set("position",Vector3(-5.0,0.0,-4.0))
	var original := Node3D.new()
	original.name = "OriginalArmsManifest"
	original.position = Vector3(0.0,0.25,-1.0)
	original.set_script(manifest_script)
	original.call("configure",_progression,"original")
	add_child(original)
	_objective_actors.append(original)
	var verified := Node3D.new()
	verified.name = "VerifiedManifestCopy"
	verified.position = Vector3(4.0,0.25,-1.0)
	verified.set_script(manifest_script)
	verified.call("configure",_progression,"verified_copy")
	add_child(verified)
	_objective_actors.append(verified)

func _on_saboteur_died(_enemy: Node) -> void:
	if is_instance_valid(_progression) and str(_progression.get("active_mission_id")) == MISSION_ID:
		_progression.call("record_mission_choice",MISSION_ID,"saboteur_neutralized",true)

func _add_box(parent: Node3D, node_name: String, size: Vector3, local_position: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = local_position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance

func _map_position_to_world(map_position: Vector2) -> Vector3:
	var row_float := clampf(map_position.y*4.0,0.0,119.999)
	var col_float := clampf(map_position.x*4.0,0.0,119.999)
	var row := floori(row_float)
	var col := floori(col_float)
	var height := 1500.0
	if is_instance_valid(_world) and _world.has_method("_height_at_cell_offset"):
		height = float(_world.call("_height_at_cell_offset",row,col,col_float-float(col),row_float-float(row)))
	return Vector3(map_position.x*1000.0-15000.0,height,15000.0-map_position.y*1000.0)

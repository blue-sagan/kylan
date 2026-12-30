extends Node3D
class_name KylanCampaignDeploymentTerminal

@export var interaction_radius := 5.5

var _world: Node3D
var _progression: Node
var _player: CharacterBody3D
var _destination := Vector3.ZERO
var _destination_yaw := 0.0
var _home_position := Vector3.ZERO
var _home_yaw := 0.0
var _mission_id := "M01_BLACKOUT_ATOLL"
var _mission_routes: Dictionary = {}
var _terminal_label: Label3D


func configure(
	world: Node3D,
	progression: Node,
	player: CharacterBody3D,
	destination: Vector3,
	destination_yaw: float = 0.0,
	mission_id: String = "M01_BLACKOUT_ATOLL",
	destination_site: Node3D = null
) -> void:
	_world = world
	_progression = progression
	_player = player
	_destination = destination
	_destination_yaw = destination_yaw
	_mission_id = mission_id
	if is_instance_valid(player):
		_home_position = player.global_position if player.is_inside_tree() else player.position
		_home_yaw = player.global_rotation.y if player.is_inside_tree() else player.rotation.y
	var site := destination_site
	if site == null and is_instance_valid(world):
		site = world.get_node_or_null("KylanAtollSite") as Node3D
	_mission_routes[mission_id] = {
		"destination": destination,
		"yaw": destination_yaw,
		"site": site,
	}


func _ready() -> void:
	add_to_group("campaign_deployment_terminals")
	_build_visuals()
	if is_instance_valid(_progression) and _progression.has_signal("mission_completed"):
		if not _progression.is_connected("mission_completed", _on_mission_completed):
			_progression.connect("mission_completed", _on_mission_completed)
	_update_terminal_label()


func register_route(mission_id: String, destination: Vector3, destination_yaw: float, destination_site: Node3D) -> bool:
	if not is_instance_valid(_progression) or not _progression.has_method("is_known_mission"):
		return false
	if not bool(_progression.call("is_known_mission", mission_id)) or not is_instance_valid(destination_site):
		return false
	if not destination.is_finite() or absf(destination.x) > 30000.0 or absf(destination.y) > 30000.0 or absf(destination.z) > 30000.0:
		return false
	if not is_finite(destination_yaw) or absf(destination_yaw) > 100.0:
		return false
	_mission_routes[mission_id] = {
		"destination": destination,
		"yaw": destination_yaw,
		"site": destination_site,
	}
	_update_terminal_label()
	return true


func get_next_mission_id() -> String:
	if not is_instance_valid(_progression):
		return ""
	var available: Array = _progression.call("get_available_missions")
	for mission_id in available:
		if _mission_routes.has(str(mission_id)):
			return str(mission_id)
	return ""


func _update_terminal_label() -> void:
	if not is_instance_valid(_terminal_label):
		return
	var next_id := get_next_mission_id()
	if next_id.is_empty():
		_terminal_label.text = "FIELD OPERATIONS\nNO AVAILABLE DEPLOYMENT"
	else:
		var title := str(_progression.call("get_mission_title", next_id)) if _progression.has_method("get_mission_title") else next_id
		_terminal_label.text = "FIELD OPERATIONS\n%s\n[E] DEPLOY" % title.to_upper()


func _on_mission_completed(_mission_id: String, _outcome_branch: String) -> void:
	_update_terminal_label()


func interact_with_player(player: Node) -> bool:
	if not is_instance_valid(player) or player != _player or not player is CharacterBody3D:
		return false
	if not is_instance_valid(_progression) or not is_instance_valid(_world):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > interaction_radius:
		return false
	var selected_mission_id := get_next_mission_id()
	if selected_mission_id.is_empty() or not _mission_routes.has(selected_mission_id):
		return false
	var route: Dictionary = _mission_routes[selected_mission_id]
	var destination: Vector3 = route.get("destination", Vector3.ZERO)
	var destination_yaw := float(route.get("yaw", 0.0))
	var destination_site := route.get("site") as Node3D
	var home_position := (player as Node3D).global_position
	var home_yaw := (player as Node3D).global_rotation.y
	if not bool(_progression.call("set_return_location", home_position, home_yaw)):
		return false
	if not bool(_progression.call("start_mission", selected_mission_id)):
		return false
	player.set("velocity", Vector3.ZERO)
	player.set("global_position", destination)
	player.set("global_rotation", Vector3(0.0, destination_yaw, 0.0))
	if _world.has_method("_update_terrain_streaming"):
		_world.call("_update_terrain_streaming", destination)
	var city := _world.get_node_or_null("KaloCity")
	if is_instance_valid(city):
		city.call("update_streaming", destination, 1)
	if is_instance_valid(destination_site) and destination_site.has_method("begin_campaign_mission"):
		destination_site.call("begin_campaign_mission", selected_mission_id, home_position, home_yaw)
	_update_terminal_label()
	print("Campaign deployment complete: %s." % selected_mission_id)
	return true


func _build_visuals() -> void:
	var desk := MeshInstance3D.new()
	desk.name = "OperationsConsole"
	var desk_mesh := BoxMesh.new()
	desk_mesh.size = Vector3(1.7, 0.95, 0.8)
	desk.mesh = desk_mesh
	var desk_material := StandardMaterial3D.new()
	desk_material.albedo_color = Color(0.11, 0.17, 0.20)
	desk_material.metallic = 0.28
	desk_material.roughness = 0.62
	desk.material_override = desk_material
	desk.position.y = 0.48
	add_child(desk)
	var screen := MeshInstance3D.new()
	screen.name = "DeploymentScreen"
	var screen_mesh := BoxMesh.new()
	screen_mesh.size = Vector3(1.35, 0.55, 0.055)
	screen.mesh = screen_mesh
	var screen_material := StandardMaterial3D.new()
	screen_material.albedo_color = Color(0.025, 0.12, 0.16)
	screen_material.emission_enabled = true
	screen_material.emission = Color(0.015, 0.22, 0.32)
	screen_material.emission_energy_multiplier = 0.8
	screen.material_override = screen_material
	screen.position = Vector3(0.0, 1.12, -0.18)
	add_child(screen)
	_terminal_label = Label3D.new()
	_terminal_label.name = "TerminalLabel"
	_terminal_label.text = "FIELD OPERATIONS\nSELECTING NEXT OPERATION"
	_terminal_label.font_size = 27
	_terminal_label.pixel_size = 0.006
	_terminal_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_terminal_label.modulate = Color(0.95, 0.73, 0.37)
	_terminal_label.outline_size = 5
	_terminal_label.position = Vector3(0.0, 2.05, 0.0)
	add_child(_terminal_label)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position = Vector3(0.0, 1.0, 0.0)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 2.3, 0.9)
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

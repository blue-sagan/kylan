extends Node3D
class_name KylanLakeKivoFerryServiceControl

const MISSION_ID := "M04B_DEAD_CURRENT"
var _progression: Node
var _boat: Node3D
var _interaction_enabled := true
var _boarding_cooldown := false

func configure(progression: Node, boat: Node3D) -> void:
	_progression = progression
	_boat = boat

func _ready() -> void:
	add_to_group("campaign_objectives")
	_build_console()

func set_interaction_enabled(enabled: bool) -> void:
	_interaction_enabled = enabled
	var body := get_node_or_null("InteractionCollider") as StaticBody3D
	if body != null:
		body.collision_layer = 1 if enabled else 0
		body.collision_mask = 1 if enabled else 0

func interact_with_player(player: Node) -> bool:
	if not _interaction_enabled or not is_instance_valid(player) or not player is CharacterBody3D or not is_instance_valid(_progression) or not is_instance_valid(_boat):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 4.0:
		return false
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 2:
		return false
	if not bool(_progression.call("get_mission_choice",MISSION_ID,"shipping_record_traced",false)) or not bool(_progression.call("get_mission_choice",MISSION_ID,"damaged_equipment_log_recovered",false)):
		return false
	if _boat.has_method("is_crossing_active") and bool(_boat.call("is_crossing_active")):
		return false
	return bool(_boat.call("start_crossing",player))

func _build_console() -> void:
	var pedestal := MeshInstance3D.new()
	pedestal.name = "FerryControlPedestal"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.8,1.2,1.2)
	pedestal.mesh = mesh
	pedestal.position.y = 0.6
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.22,0.29,0.27)
	pedestal.material_override = material
	add_child(pedestal)
	var lever := MeshInstance3D.new()
	lever.name = "ServiceLever"
	var lever_mesh := CylinderMesh.new()
	lever_mesh.top_radius = 0.06
	lever_mesh.bottom_radius = 0.08
	lever_mesh.height = 0.8
	lever.mesh = lever_mesh
	lever.position = Vector3(0.0,1.5,0.0)
	var lever_material := StandardMaterial3D.new()
	lever_material.albedo_color = Color(0.72,0.58,0.24)
	lever.material_override = lever_material
	add_child(lever)
	var label := Label3D.new()
	label.name = "FerryServiceLabel"
	label.text = "CIVILIAN FERRY SERVICE"
	label.font_size = 19
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.0
	label.outline_size = 5
	add_child(label)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position.y = 1.0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.3
	shape.shape = sphere
	body.add_child(shape)
	add_child(body)

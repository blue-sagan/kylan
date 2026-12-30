extends Node3D
class_name KylanLastTransmissionAminaInteractable

const MISSION_ID := "M04D_THE_LAST_TRANSMISSION"
var _progression: Node
var route_type := "archive"

func configure(progression: Node, type: String) -> void:
	_progression = progression
	route_type = type

func _ready() -> void:
	add_to_group("campaign_objectives")
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.32
	body_mesh.height = 1.5
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.position.y = 0.95
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.23,0.34,0.38) if route_type == "archive" else Color(0.4,0.32,0.24)
	body.material_override = material
	add_child(body)
	var label := Label3D.new()
	label.text = "AMINA // VERIFIED ENGINEERING ARCHIVE" if route_type == "archive" else "AMINA // RESCUE CONTACT"
	label.font_size = 19
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.2
	label.outline_size = 5
	add_child(label)
	var collider := StaticBody3D.new()
	collider.name = "InteractionCollider"
	collider.position.y = 0.9
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	shape.shape = sphere
	collider.add_child(shape)
	add_child(collider)

func set_interaction_enabled(enabled: bool) -> void:
	var body := get_node_or_null("InteractionCollider") as StaticBody3D
	if body != null:
		body.collision_layer = 1 if enabled else 0
		body.collision_mask = 1 if enabled else 0

func interact_with_player(player: Node) -> bool:
	if not is_instance_valid(player) or not player is Node3D or not is_instance_valid(_progression):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 3.5 or str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 0:
		return false
	var was_saved := bool(_progression.call("get_mission_choice","M04_SPLIT_FREQUENCY","amina_saved",false))
	if (route_type == "archive") != was_saved:
		return false
	_progression.call("record_mission_choice",MISSION_ID,"amina_saved",true)
	_progression.call("record_mission_choice",MISSION_ID,"amina_contact_mode","verified_archive" if route_type == "archive" else "rescued")
	_progression.call("record_mission_choice",MISSION_ID,"amina_location","engineering_annex" if route_type == "archive" else "safe_handover")
	return bool(_progression.call("advance_objective",MISSION_ID,0))

extends Node3D
class_name KylanSupplyRecipientChoice

const MISSION_ID := "M05B_FUEL_FOR_THE_FIRE"
var _progression: Node
var recipient := "green_front_relief"

func configure(progression: Node,recipient_id: String) -> void:
	_progression = progression
	recipient = recipient_id

func _ready() -> void:
	add_to_group("campaign_objectives")
	var marker := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.2
	mesh.bottom_radius = 0.32
	mesh.height = 1.3
	marker.mesh = mesh
	marker.position.y = 0.65
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18,0.42,0.3) if recipient == "green_front_relief" else Color(0.32,0.36,0.48)
	marker.material_override = material
	add_child(marker)
	var label := Label3D.new()
	label.text = "GREEN FRONT RELIEF" if recipient == "green_front_relief" else "LOYALTY GUARD CLINIC ROUTE"
	label.font_size = 18
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.8
	label.outline_size = 5
	add_child(label)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position.y = 0.85
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	shape.shape = sphere
	body.add_child(shape)
	add_child(body)

func set_interaction_enabled(enabled: bool) -> void:
	var body := get_node_or_null("InteractionCollider") as StaticBody3D
	if body != null:
		body.collision_layer = 1 if enabled else 0
		body.collision_mask = 1 if enabled else 0

func interact_with_player(player: Node) -> bool:
	if not is_instance_valid(player) or not player is Node3D or not is_instance_valid(_progression):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 3.5 or str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 1:
		return false
	_progression.call("record_mission_choice",MISSION_ID,"recipient",recipient)
	_progression.call("record_mission_choice",MISSION_ID,"greenfront_support",1 if recipient == "green_front_relief" else 0)
	_progression.call("record_mission_choice",MISSION_ID,"loyalty_guard_support",1 if recipient == "loyalty_guard_clinic_route" else 0)
	return bool(_progression.call("advance_objective",MISSION_ID,1))

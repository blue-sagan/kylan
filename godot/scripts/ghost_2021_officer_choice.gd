extends Node3D
class_name KylanGhost2021OfficerChoice

const MISSION_ID := "M03_FATHERS_LEDGER"
var _progression: Node
var handling := "release"

func configure(progression: Node, handling_choice: String) -> void:
	_progression = progression
	handling = handling_choice

func _ready() -> void:
	add_to_group("campaign_objectives")
	var marker := MeshInstance3D.new()
	marker.name = "OfficerChoiceMarker"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.2
	mesh.bottom_radius = 0.32
	mesh.height = 1.4
	marker.mesh = mesh
	marker.position.y = 0.7
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24,0.48,0.38) if handling == "release" else Color(0.5,0.34,0.2)
	marker.material_override = mat
	add_child(marker)
	var label := Label3D.new()
	label.text = "RELEASE AFTER STATEMENT" if handling == "release" else "FORMAL REVIEW"
	label.font_size = 19
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.85
	label.outline_size = 5
	add_child(label)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position.y = 0.9
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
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
	if (player as Node3D).global_position.distance_to(global_position) > 3.5:
		return false
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 2:
		return false
	if not bool(_progression.call("record_mission_choice", MISSION_ID, "officer_handling", handling)):
		return false
	_progression.call("record_mission_choice", MISSION_ID, "grace_trust", 1 if handling == "release" else 0)
	if not bool(_progression.call("advance_objective", MISSION_ID, 2)):
		return false
	return bool(_progression.call("complete_active_mission", "default"))

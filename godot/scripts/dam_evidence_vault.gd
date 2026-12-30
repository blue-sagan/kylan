extends Node3D
class_name KylanDamEvidenceVault

const MISSION_ID := "M04D_THE_LAST_TRANSMISSION"
var _progression: Node

func configure(progression: Node) -> void:
	_progression = progression

func _ready() -> void:
	add_to_group("campaign_objectives")
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.0,2.3,1.1)
	mesh.mesh = box
	mesh.position.y = 1.15
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.22,0.28,0.3)
	mesh.material_override = material
	add_child(mesh)
	var label := Label3D.new()
	label.text = "DAM EVIDENCE VAULT"
	label.font_size = 19
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.7
	label.outline_size = 5
	add_child(label)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position.y = 1.0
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
	_progression.call("record_mission_choice",MISSION_ID,"dam_evidence_verified",true)
	return bool(_progression.call("advance_objective",MISSION_ID,1))

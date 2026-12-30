extends Node3D
class_name KylanHardChoiceBranchInteractable

const MISSION_ID := "M04_SPLIT_FREQUENCY"
var _progression: Node
var branch := "A"

func configure(progression: Node, branch_choice: String) -> void:
	_progression = progression
	branch = branch_choice

func _ready() -> void:
	add_to_group("campaign_objectives")
	var marker := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.22
	mesh.bottom_radius = 0.34
	mesh.height = 1.35
	marker.mesh = mesh
	marker.position.y = 0.68
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18,0.45,0.34) if branch == "A" else Color(0.38,0.32,0.52)
	marker.material_override = material
	add_child(marker)
	var label := Label3D.new()
	label.text = "RESCUE AMINA FIRST" if branch == "A" else "PROTECT THE BROADCAST FIRST"
	label.font_size = 19
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.9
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
	if (player as Node3D).global_position.distance_to(global_position) > 3.5 or str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 0:
		return false
	if not bool(_progression.call("record_mission_choice",MISSION_ID,"priority",branch)):
		return false
	if branch == "A":
		_progression.call("record_mission_choice",MISSION_ID,"amina_saved",false)
		_progression.call("record_mission_choice",MISSION_ID,"broadcast_live",false)
	else:
		_progression.call("record_mission_choice",MISSION_ID,"amina_saved",false)
		_progression.call("record_mission_choice",MISSION_ID,"broadcast_live",true)
		_progression.call("record_mission_choice",MISSION_ID,"amina_location","moved")
		_progression.call("record_mission_choice",MISSION_ID,"m04d_unlocked",true)
	return bool(_progression.call("advance_objective",MISSION_ID,0))

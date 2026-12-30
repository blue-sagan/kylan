extends Node3D
class_name KylanWitnessProtectionChoice

const MISSION_ID := "M03A_THE_WITNESS"
var _progression: Node
var _clerk: CharacterBody3D
var _choice := "protect"

func configure(progression: Node, clerk: CharacterBody3D, choice: String) -> void:
	_progression = progression
	_clerk = clerk
	_choice = choice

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
	material.albedo_color = Color(0.18,0.48,0.34) if _choice == "protect" else Color(0.52,0.3,0.2)
	marker.material_override = material
	add_child(marker)
	var label := Label3D.new()
	label.text = "PROTECT TESTIMONY" if _choice == "protect" else "LEAVE CLERK UNPROTECTED"
	label.font_size = 19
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
	if _choice == "protect":
		_progression.call("record_mission_choice",MISSION_ID,"witness_protected",true)
		_progression.call("record_mission_choice",MISSION_ID,"witness_protection",1)
		_progression.call("record_mission_choice",MISSION_ID,"evidence_strength",2)
		if is_instance_valid(_clerk):
			_clerk.call("begin_following",player as Node3D)
		return bool(_progression.call("advance_objective",MISSION_ID,2))
	_progression.call("record_mission_choice",MISSION_ID,"witness_protected",false)
	_progression.call("record_mission_choice",MISSION_ID,"witness_protection",0)
	_progression.call("record_mission_choice",MISSION_ID,"evidence_strength",1)
	_progression.call("record_mission_choice",MISSION_ID,"clerk_withdrew",true)
	_progression.call("record_mission_choice",MISSION_ID,"second_copy_preserved",false)
	if is_instance_valid(_clerk): _clerk.call("set_withdrawn",true)
	if not bool(_progression.call("advance_objective",MISSION_ID,2)):
		return false
	if not bool(_progression.call("advance_objective",MISSION_ID,3)):
		return false
	return bool(_progression.call("complete_active_mission","default"))

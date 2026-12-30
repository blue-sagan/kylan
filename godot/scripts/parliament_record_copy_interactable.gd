extends Node3D
class_name KylanParliamentRecordCopy

const MISSION_ID := "M04A_MISSING_VOTES"
var _progression: Node
var copy_id := "copy_a"

func configure(progression: Node, stable_copy_id: String) -> void:
	_progression = progression
	copy_id = stable_copy_id

func _ready() -> void:
	add_to_group("campaign_objectives")
	var folder := MeshInstance3D.new()
	folder.name = "EvidenceFolder"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.7,0.12,0.95)
	folder.mesh = mesh
	folder.position.y = 0.82
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72,0.62,0.39) if copy_id == "copy_a" else Color(0.34,0.56,0.68)
	folder.material_override = material
	add_child(folder)
	var label := Label3D.new()
	label.text = "INDEPENDENT COUNCIL RECORD A" if copy_id == "copy_a" else "INDEPENDENT COUNCIL RECORD B"
	label.font_size = 19
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.8
	label.outline_size = 5
	add_child(label)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position.y = 0.9
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.05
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
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 0:
		return false
	var key := "independent_record_" + copy_id + "_recovered"
	if bool(_progression.call("get_mission_choice",MISSION_ID,key,false)):
		return false
	if not bool(_progression.call("record_mission_choice",MISSION_ID,key,true)):
		return false
	var both_recovered := bool(_progression.call("get_mission_choice",MISSION_ID,"independent_record_copy_a_recovered",false)) and bool(_progression.call("get_mission_choice",MISSION_ID,"independent_record_copy_b_recovered",false))
	if both_recovered:
		_progression.call("record_mission_choice",MISSION_ID,"independent_records_verified",true)
		_progression.call("advance_objective",MISSION_ID,0)
	print("Independent parliamentary record recovered: " + copy_id)
	return true

extends Node3D
class_name KylanAmaraRecordsDeliveryDesk

const MISSION_ID := "M04A_MISSING_VOTES"
var _progression: Node

func configure(progression: Node) -> void:
	_progression = progression

func _ready() -> void:
	add_to_group("campaign_objectives")
	var desk := MeshInstance3D.new()
	desk.name = "AmaraEvidenceDesk"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(3.4,1.0,1.5)
	desk.mesh = mesh
	desk.position.y = 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.37,0.29,0.2)
	desk.material_override = material
	add_child(desk)
	var case_mesh := MeshInstance3D.new()
	case_mesh.name = "EvidenceCase"
	var case_box := BoxMesh.new()
	case_box.size = Vector3(1.2,0.24,0.8)
	case_mesh.mesh = case_box
	case_mesh.position = Vector3(0.0,1.12,0.0)
	var case_material := StandardMaterial3D.new()
	case_material.albedo_color = Color(0.16,0.28,0.32)
	case_mesh.material_override = case_material
	add_child(case_mesh)
	var label := Label3D.new()
	label.text = "AMARA DUBE — VERIFIED COPIES"
	label.font_size = 20
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.0
	label.outline_size = 5
	add_child(label)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position.y = 0.9
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	shape.shape = sphere
	sphere.radius = 1.2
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
	if not bool(_progression.call("get_mission_choice",MISSION_ID,"independent_records_verified",false)) or not bool(_progression.call("get_mission_choice",MISSION_ID,"clerk_protected",false)):
		return false
	_progression.call("record_mission_choice",MISSION_ID,"verified_copies_delivered",true)
	_progression.call("record_mission_choice",MISSION_ID,"constitutional_evidence",true)
	_progression.call("record_mission_choice",MISSION_ID,"civic_trust_delta",1)
	_progression.call("record_mission_choice",MISSION_ID,"evidence_strength_delta",1)
	if not bool(_progression.call("advance_objective",MISSION_ID,2)):
		return false
	return bool(_progression.call("complete_active_mission","default"))

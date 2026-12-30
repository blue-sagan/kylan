extends Node3D
class_name KylanLakeKivoEquipmentLogInteractable

const MISSION_ID := "M04B_DEAD_CURRENT"
var _progression: Node
var _interaction_enabled := true

func configure(progression: Node) -> void:
	_progression = progression

func _ready() -> void:
	add_to_group("campaign_objectives")
	_build_evidence()

func set_interaction_enabled(enabled: bool) -> void:
	_interaction_enabled = enabled
	var body := get_node_or_null("InteractionCollider") as StaticBody3D
	if body != null:
		body.collision_layer = 1 if enabled else 0
		body.collision_mask = 1 if enabled else 0

func interact_with_player(player: Node) -> bool:
	if not _interaction_enabled or not is_instance_valid(player) or not player is Node3D or not is_instance_valid(_progression):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 3.5:
		return false
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 1:
		return false
	if not bool(_progression.call("get_mission_choice",MISSION_ID,"shipping_record_traced",false)):
		return false
	if not bool(_progression.call("record_mission_choice",MISSION_ID,"damaged_equipment_log_recovered",true)):
		return false
	_progression.call("record_mission_choice",MISSION_ID,"evidence_strength_delta",1)
	return bool(_progression.call("advance_objective",MISSION_ID,1))

func _build_evidence() -> void:
	var crate := MeshInstance3D.new()
	crate.name = "DamagedEquipmentCrate"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.4,0.7,1.0)
	crate.mesh = mesh
	crate.position.y = 0.35
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3,0.29,0.24)
	crate.material_override = material
	add_child(crate)
	var log_mesh := MeshInstance3D.new()
	log_mesh.name = "DamagedLogFolder"
	var folder := BoxMesh.new()
	folder.size = Vector3(0.75,0.1,0.95)
	log_mesh.mesh = folder
	log_mesh.position = Vector3(0.0,0.76,0.0)
	var folder_material := StandardMaterial3D.new()
	folder_material.albedo_color = Color(0.62,0.45,0.26)
	log_mesh.material_override = folder_material
	add_child(log_mesh)
	var label := Label3D.new()
	label.text = "DAMAGED EQUIPMENT LOG"
	label.font_size = 18
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.65
	label.outline_size = 5
	add_child(label)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position.y = 0.8
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.2
	shape.shape = sphere
	body.add_child(shape)
	add_child(body)

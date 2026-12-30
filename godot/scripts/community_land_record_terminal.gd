extends Node3D
class_name KylanCommunityLandRecordTerminal

const MISSION_ID := "M03B_STATION_FOUR"
var _progression: Node

func configure(progression: Node) -> void:
	_progression = progression

func _ready() -> void:
	add_to_group("campaign_objectives")
	var screen := MeshInstance3D.new()
	screen.name = "LandRecordScreen"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.2,0.9,0.12)
	screen.mesh = mesh
	screen.position = Vector3(0.0,1.35,0.45)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12,0.35,0.4)
	material.emission_enabled = true
	material.emission = Color(0.04,0.14,0.18)
	screen.material_override = material
	add_child(screen)
	var pedestal := MeshInstance3D.new()
	var pedestal_mesh := BoxMesh.new()
	pedestal_mesh.size = Vector3(1.5,1.1,0.7)
	pedestal.mesh = pedestal_mesh
	pedestal.position.y = 0.55
	add_child(pedestal)
	var label := Label3D.new()
	label.text = "COMMUNITY LAND RECORDS"
	label.font_size = 19
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.1
	label.outline_size = 5
	add_child(label)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position.y = 1.0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.1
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
	if not bool(_progression.call("get_mission_choice",MISSION_ID,"monitoring_drives_recovered",false)):
		return false
	var prior_strength := int(_progression.call("get_mission_choice","M03A_THE_WITNESS","evidence_strength",1))
	var second_copy := bool(_progression.call("get_mission_choice","M03A_THE_WITNESS","second_copy_preserved",false))
	_progression.call("record_mission_choice",MISSION_ID,"community_land_records_compared",true)
	_progression.call("record_mission_choice",MISSION_ID,"corroborating_evidence_strength",2 if second_copy else mini(prior_strength,1))
	return bool(_progression.call("advance_objective",MISSION_ID,1))

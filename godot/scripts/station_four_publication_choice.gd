extends Node3D
class_name KylanStationFourPublicationChoice

const MISSION_ID := "M03B_STATION_FOUR"
var _progression: Node
var _timing := "wait"

func configure(progression: Node, timing: String) -> void:
	_progression = progression
	_timing = timing

func _ready() -> void:
	add_to_group("campaign_objectives")
	var marker := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.2
	mesh.bottom_radius = 0.32
	mesh.height = 1.4
	marker.mesh = mesh
	marker.position.y = 0.7
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18,0.42,0.3) if _timing == "publish_now" else Color(0.35,0.39,0.48)
	marker.material_override = material
	add_child(marker)
	var label := Label3D.new()
	label.text = "PUBLISH VERIFIED EVIDENCE NOW" if _timing == "publish_now" else "WAIT FOR CORROBORATION"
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
	if (player as Node3D).global_position.distance_to(global_position) > 3.5 or str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 2:
		return false
	if not bool(_progression.call("get_mission_choice",MISSION_ID,"community_land_records_compared",false)):
		return false
	_progression.call("record_mission_choice",MISSION_ID,"publication_timing",_timing)
	_progression.call("record_mission_choice",MISSION_ID,"leah_trust",1 if _timing == "wait" else 0)
	_progression.call("record_mission_choice",MISSION_ID,"tariq_trust",1 if _timing == "publish_now" else 0)
	_progression.call("record_mission_choice",MISSION_ID,"public_release",_timing == "publish_now")
	if not bool(_progression.call("advance_objective",MISSION_ID,2)):
		return false
	return bool(_progression.call("complete_active_mission","default"))

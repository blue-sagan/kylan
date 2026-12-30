extends Node3D
class_name KylanEssentialServicesSafeguardsConsole

const MISSION_ID := "M04D_THE_LAST_TRANSMISSION"
var _progression: Node

func configure(progression: Node) -> void:
	_progression = progression

func _ready() -> void:
	add_to_group("campaign_objectives")
	var console := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.5,1.5,0.55)
	console.mesh = mesh
	console.position.y = 0.75
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.15,0.34,0.38)
	material.emission_enabled = true
	material.emission = Color(0.03,0.12,0.15)
	console.material_override = material
	add_child(console)
	var label := Label3D.new()
	label.text = "ESSENTIAL SERVICES SAFEGUARDS"
	label.font_size = 18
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
	if not bool(_progression.call("get_mission_choice",MISSION_ID,"dam_evidence_verified",false)):
		return false
	_progression.call("record_mission_choice",MISSION_ID,"critical_service_safeguards","water_power_continuity")
	_progression.call("record_mission_choice",MISSION_ID,"independent_engineer_handover",true)
	if not bool(_progression.call("advance_objective",MISSION_ID,2)):
		return false
	return bool(_progression.call("complete_active_mission","default"))

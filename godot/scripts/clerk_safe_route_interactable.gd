extends Node3D
class_name KylanClerkSafeRouteInteractable

const MISSION_ID := "M04A_MISSING_VOTES"
var _progression: Node
var _clerk: CharacterBody3D

func configure(progression: Node, clerk: CharacterBody3D) -> void:
	_progression = progression
	_clerk = clerk

func _ready() -> void:
	add_to_group("campaign_objectives")
	var marker := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.15
	mesh.bottom_radius = 0.35
	mesh.height = 1.3
	marker.mesh = mesh
	marker.position.y = 0.65
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.16,0.43,0.32)
	marker.material_override = material
	add_child(marker)
	var label := Label3D.new()
	label.text = "SECURE CIVIC SAFE ROUTE"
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
	if not is_instance_valid(player) or not player is Node3D or not is_instance_valid(_progression) or not is_instance_valid(_clerk):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 3.5 or _clerk.global_position.distance_to(global_position) > 6.0:
		return false
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 1:
		return false
	if not bool(_progression.call("get_mission_choice",MISSION_ID,"clerk_protection_started",false)):
		return false
	if not bool(_progression.call("record_mission_choice",MISSION_ID,"clerk_protected",true)):
		return false
	_progression.call("record_mission_choice",MISSION_ID,"witness_protection",true)
	_clerk.call("stop_following")
	return bool(_progression.call("advance_objective",MISSION_ID,1))

extends Node3D
class_name KylanChainOfCustodyManifest

const MISSION_ID := "M02B_BROKEN_BADGE"
var _progression: Node
var evidence_type := "verified_copy"

func configure(progression: Node, selected_type: String) -> void:
	_progression = progression
	evidence_type = selected_type

func _ready() -> void:
	add_to_group("campaign_objectives")
	var marker := MeshInstance3D.new()
	marker.name = "ManifestMarker"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.7,0.12,0.95)
	marker.mesh = mesh
	marker.position.y = 0.8
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72,0.64,0.39) if evidence_type == "original" else Color(0.32,0.68,0.76)
	marker.material_override = material
	add_child(marker)
	var label := Label3D.new()
	label.text = "ORIGINAL ARMS MANIFEST" if evidence_type == "original" else "VERIFIED MANIFEST COPY"
	label.font_size = 20
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.8
	label.outline_size = 5
	add_child(label)
	var interaction_body := StaticBody3D.new()
	interaction_body.name = "InteractionCollider"
	interaction_body.position.y = 0.9
	var interaction_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	interaction_shape.shape = sphere
	interaction_body.add_child(interaction_shape)
	add_child(interaction_body)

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
	if not bool(_progression.call("record_mission_choice", MISSION_ID, "manifest_evidence_type", evidence_type)):
		return false
	if not bool(_progression.call("advance_objective", MISSION_ID, 2)):
		return false
	return bool(_progression.call("complete_active_mission", "default"))

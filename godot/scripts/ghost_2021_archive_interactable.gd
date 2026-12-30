extends Node3D
class_name KylanGhost2021ArchiveInteractable

const MISSION_ID := "M03_FATHERS_LEDGER"
var _progression: Node

func configure(progression: Node) -> void:
	_progression = progression

func _ready() -> void:
	add_to_group("campaign_objectives")
	var marker := MeshInstance3D.new()
	marker.name = "RailLedgerMarker"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.75,0.12,0.9)
	marker.mesh = mesh
	marker.position.y = 0.85
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.52,0.4,0.23)
	marker.material_override = mat
	add_child(marker)
	var label := Label3D.new()
	label.text = "RAIL SURVEY LEDGER ARCHIVE"
	label.font_size = 20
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
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 0:
		return false
	if not bool(_progression.call("get_mission_choice", MISSION_ID, "kc_transfer_discrepancy_verified", false)):
		return false
	_progression.call("record_mission_choice", MISSION_ID, "correct_archive_located", true)
	return bool(_progression.call("advance_objective", MISSION_ID, 0))

extends Node3D
class_name KylanAshLineHouseholdInterview

const MISSION_ID := "M02A_ASH_LINE"

var _progression: Node
var household_id := "household_north"
var household_name := "Affected household"
var _interviewed := false

func configure(progression: Node, stable_id: String, display_name: String) -> void:
	_progression = progression
	household_id = stable_id
	household_name = display_name

func _ready() -> void:
	add_to_group("campaign_objectives")
	_build_visuals()
	_sync_from_progression()

func _sync_from_progression() -> void:
	if is_instance_valid(_progression):
		_interviewed = bool(_progression.call("get_mission_choice", MISSION_ID, "interview_" + household_id, false))

func set_interaction_enabled(enabled: bool) -> void:
	var body := get_node_or_null("InteractionCollider") as StaticBody3D
	if body != null:
		body.collision_layer = 1 if enabled else 0
		body.collision_mask = 1 if enabled else 0

func has_been_interviewed() -> bool:
	_sync_from_progression()
	return _interviewed

func interact_with_player(player: Node) -> bool:
	if not is_instance_valid(player) or not player is Node3D or not is_instance_valid(_progression):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 4.0:
		return false
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 1:
		return false
	_sync_from_progression()
	if _interviewed:
		return false
	if not bool(_progression.call("record_mission_choice", MISSION_ID, "interview_" + household_id, true)):
		return false
	_interviewed = true
	var both_interviewed := bool(_progression.call("get_mission_choice", MISSION_ID, "interview_household_north", false)) and bool(_progression.call("get_mission_choice", MISSION_ID, "interview_household_south", false))
	if both_interviewed:
		_progression.call("advance_objective", MISSION_ID, 1)
	print("Household testimony secured: " + household_name)
	return true

func _build_visuals() -> void:
	var marker := MeshInstance3D.new()
	marker.name = "InterviewMarker"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.18
	mesh.bottom_radius = 0.28
	mesh.height = 1.5
	marker.mesh = mesh
	marker.position.y = 0.75
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.62, 0.43, 0.19)
	material.emission_enabled = true
	material.emission = Color(0.25, 0.12, 0.035)
	material.emission_energy_multiplier = 0.35
	marker.material_override = material
	add_child(marker)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position.y = 1.0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	shape.shape = sphere
	body.add_child(shape)
	add_child(body)
	var label := Label3D.new()
	label.name = "HouseholdLabel"
	label.text = household_name
	label.font_size = 22
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.95, 0.87, 0.72)
	label.outline_size = 5
	label.position.y = 2.0
	add_child(label)

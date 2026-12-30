extends Node3D
class_name KylanCampaignObjectiveInteractable

signal objective_completed(mission_id: String, objective_index: int)

@export var mission_id := "M01_BLACKOUT_ATOLL"
@export_range(0, 100, 1) var objective_index := 0
@export var interaction_label := "FIELD OBJECTIVE"
@export_range(1.0, 8.0, 0.25) var interaction_radius := 3.5
@export var completion_outcome_branch := ""

var _campaign_progression: Node
var _interaction_enabled := true


func configure(
	progression: Node,
	campaign_mission_id: String,
	step_index: int,
	label_text: String,
	outcome_branch: String = ""
) -> void:
	_campaign_progression = progression
	mission_id = campaign_mission_id
	objective_index = step_index
	interaction_label = label_text
	completion_outcome_branch = outcome_branch


func _ready() -> void:
	add_to_group("campaign_objectives")
	_build_visuals()


func set_interaction_enabled(enabled: bool) -> void:
	_interaction_enabled = enabled
	var body := get_node_or_null("InteractionCollider") as StaticBody3D
	if body != null:
		body.collision_layer = 1 if enabled else 0
		body.collision_mask = 1 if enabled else 0


func is_available_for_player() -> bool:
	return _interaction_enabled and is_instance_valid(_campaign_progression) \
		and str(_campaign_progression.get("progression_state")) == "active" \
		and str(_campaign_progression.get("active_mission_id")) == mission_id \
		and int(_campaign_progression.get("current_objective_index")) == objective_index


func interact_with_player(player: Node) -> bool:
	if not is_available_for_player() or not is_instance_valid(player) or not player is Node3D:
		return false
	if (player as Node3D).global_position.distance_to(global_position) > interaction_radius:
		return false
	if not bool(_campaign_progression.call("advance_objective", mission_id, objective_index)):
		return false
	objective_completed.emit(mission_id, objective_index)
	print("Campaign objective completed: %s / %s." % [mission_id, interaction_label])
	if not completion_outcome_branch.is_empty():
		return bool(_campaign_progression.call("complete_active_mission", completion_outcome_branch))
	return true


func _build_visuals() -> void:
	var marker := MeshInstance3D.new()
	marker.name = "ObjectiveMarker"
	var pillar := CylinderMesh.new()
	pillar.top_radius = 0.22
	pillar.bottom_radius = 0.34
	pillar.height = 1.8
	marker.mesh = pillar
	var marker_material := StandardMaterial3D.new()
	marker_material.albedo_color = Color(0.12, 0.48, 0.62)
	marker_material.emission_enabled = true
	marker_material.emission = Color(0.035, 0.22, 0.34)
	marker_material.emission_energy_multiplier = 0.65
	marker_material.roughness = 0.48
	marker.material_override = marker_material
	marker.position.y = 0.9
	add_child(marker)
	var interaction_body := StaticBody3D.new()
	interaction_body.name = "InteractionCollider"
	interaction_body.position.y = 1.0
	var interaction_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	interaction_shape.shape = sphere
	interaction_body.add_child(interaction_shape)
	add_child(interaction_body)
	var sign := Label3D.new()
	sign.name = "ObjectiveLabel"
	sign.text = interaction_label
	sign.font_size = 24
	sign.pixel_size = 0.007
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = Color(0.86, 0.94, 0.98)
	sign.outline_size = 5
	sign.position = Vector3(0.0, 2.35, 0.0)
	add_child(sign)

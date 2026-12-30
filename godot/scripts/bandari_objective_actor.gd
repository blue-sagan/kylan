extends Node3D
class_name KylanBandariObjectiveActor

signal objective_interaction(mission_id: String, action: String)

@export var actor_kind := "nuru"
@export var interaction_label := "FIELD CONTACT"
@export var interaction_radius := 3.5

var mission_id := "M01B_BANDARI_CROSSING"
var objective_index := 0
var _progression: Node
var _site: Node3D
var _interaction_body: StaticBody3D
var _label: Label3D
var _dialogue_label: Label3D


func configure(
	progression: Node,
	site: Node3D,
	kind: String,
	index: int,
	label_text: String,
	local_position: Vector3
) -> void:
	_progression = progression
	_site = site
	actor_kind = kind
	objective_index = index
	interaction_label = label_text
	position = local_position


func _ready() -> void:
	add_to_group("campaign_objectives")
	_build_visuals()


func is_available_for_player() -> bool:
	if not is_instance_valid(_progression):
		return false
	if str(_progression.get("active_mission_id")) != mission_id or str(_progression.get("progression_state")) != "active":
		return false
	if int(_progression.get("current_objective_index")) != objective_index:
		return false
	match actor_kind:
		"escort_start":
			return not bool(_site.call("is_escorting_civilians"))
		"safe_zone":
			# Arrival is persistent; the group intentionally stops following once safe.
			return bool(_site.call("are_civilians_at_safe_district"))
		"skip_rescue":
			return not bool(_site.call("is_escorting_civilians"))
	return true


func interact_with_player(player: Node) -> bool:
	if not is_available_for_player() or not is_instance_valid(player) or not player is Node3D:
		return false
	if (player as Node3D).global_position.distance_to(global_position) > interaction_radius:
		return false
	match actor_kind:
		"nuru":
			if not bool(_progression.call("advance_objective", mission_id, objective_index)):
				return false
			_progression.call("record_mission_choice", mission_id, "nuru_met", true)
			_progression.call("record_mission_choice", mission_id, "port_contact", "Nuru Bakari")
			objective_interaction.emit(mission_id, actor_kind)
			if _dialogue_label != null:
				_dialogue_label.visible = true
			print("Nuru Bakari: The port is closed, Jabari. Families are stranded, but the cargo ledger still moves.")
			return true
		"escort_start":
			if not bool(_site.call("begin_civilian_escort", player)):
				return false
			objective_interaction.emit(mission_id, actor_kind)
			return true
		"safe_zone":
			if not bool(_site.call("are_civilians_at_safe_district")):
				return false
			if not bool(_progression.call("record_mission_choice", mission_id, "civilian_rescue", "escorted")):
				return false
			_progression.call("record_mission_choice", mission_id, "civilian_trust", 1)
			_progression.call("advance_objective", mission_id, objective_index)
			_site.call("finish_civilian_escort")
			objective_interaction.emit(mission_id, actor_kind)
			print("Stranded Bandari families have reached the safe district.")
			return true
		"skip_rescue":
			if not bool(_progression.call("record_mission_choice", mission_id, "civilian_rescue", "skipped")):
				return false
			_progression.call("record_mission_choice", mission_id, "civilian_trust", -1)
			_progression.call("advance_objective", mission_id, objective_index)
			objective_interaction.emit(mission_id, actor_kind)
			print("Jabari leaves the stranded families behind and follows the cargo lead.")
			return true
		"ledger":
			if not bool(_progression.call("record_mission_choice", mission_id, "port_ledger_recovered", true)):
				return false
			_progression.call("advance_objective", mission_id, objective_index)
			objective_interaction.emit(mission_id, actor_kind)
			print("Port ledger copy recovered. The cargo entries can be traced to their contractor.")
			return true
		"manifest":
			if not bool(_progression.call("record_mission_choice", mission_id, "cargo_contractor", "IRG")):
				return false
			_progression.call("record_mission_choice", mission_id, "contractor_public_cover", "Security and infrastructure continuity contractor")
			_progression.call("record_mission_choice", mission_id, "green_front_contact_revealed", true)
			_progression.call("advance_objective", mission_id, objective_index)
			objective_interaction.emit(mission_id, actor_kind)
			return bool(_progression.call("complete_active_mission", "default"))
	return false


func set_interaction_enabled(enabled: bool) -> void:
	if _interaction_body != null:
		_interaction_body.collision_layer = 1 if enabled else 0
		_interaction_body.collision_mask = 1 if enabled else 0


func _build_visuals() -> void:
	var post := MeshInstance3D.new()
	post.name = "ObjectiveMarker"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.18
	mesh.bottom_radius = 0.28
	mesh.height = 1.25
	post.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = _marker_color()
	material.emission_enabled = true
	material.emission = _marker_color() * 0.22
	material.emission_energy_multiplier = 0.5
	material.roughness = 0.7
	post.material_override = material
	post.position.y = 0.63
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(post)
	_label = Label3D.new()
	_label.name = "InteractionLabel"
	_label.text = interaction_label
	_label.font_size = 22
	_label.pixel_size = 0.007
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.modulate = Color(0.95, 0.91, 0.78)
	_label.outline_size = 5
	_label.position.y = 1.55
	add_child(_label)
	if actor_kind == "nuru":
		_dialogue_label = Label3D.new()
		_dialogue_label.name = "NuruDialogue"
		_dialogue_label.text = "The port is closed. Families are stranded, but the cargo ledger still moves."
		_dialogue_label.font_size = 18
		_dialogue_label.pixel_size = 0.006
		_dialogue_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_dialogue_label.modulate = Color(0.96, 0.88, 0.73)
		_dialogue_label.outline_size = 5
		_dialogue_label.position = Vector3(0.0, 2.2, 0.0)
		_dialogue_label.visible = false
		add_child(_dialogue_label)
	_interaction_body = StaticBody3D.new()
	_interaction_body.name = "InteractionCollider"
	_interaction_body.position.y = 0.75
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.85
	collision.shape = shape
	_interaction_body.add_child(collision)
	add_child(_interaction_body)


func _marker_color() -> Color:
	match actor_kind:
		"nuru": return Color(0.19, 0.52, 0.62)
		"safe_zone": return Color(0.23, 0.58, 0.38)
		"skip_rescue": return Color(0.68, 0.47, 0.19)
		"ledger": return Color(0.62, 0.53, 0.28)
		"manifest": return Color(0.72, 0.39, 0.20)
	return Color(0.45, 0.48, 0.46)

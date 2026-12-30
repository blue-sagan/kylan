extends Node3D
class_name KylanGreenFrontObjectiveActor

signal objective_interaction(mission_id: String, action: String)

@export var actor_kind := "register"
@export var interaction_label := "FIELD OBJECTIVE"
@export var interaction_radius := 3.5

const MISSION_ID := "M01C_GREEN_FRONT"
var objective_index := 0
var _progression: Node
var _site: Node3D
var _interaction_body: StaticBody3D
var _dialogue_label: Label3D
var _interaction_enabled := true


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
	if not _interaction_enabled or not is_instance_valid(_progression):
		return false
	if str(_progression.get("active_mission_id")) != MISSION_ID or str(_progression.get("progression_state")) != "active":
		return false
	var current_index := int(_progression.get("current_objective_index"))
	match actor_kind:
		"register":
			return current_index == 0
		"household_start":
			return current_index == 1 and not bool(_site.call("is_escorting_households")) and not bool(_site.call("are_households_at_safehouse"))
		"safe_zone":
			return current_index == 1 and bool(_site.call("are_households_at_safehouse"))
		"leah":
			if current_index < 2:
				return true
			return current_index == 2 and bool(_progression.call("get_mission_choice", MISSION_ID, "kwfs_register_recovered", false)) and bool(_progression.call("get_mission_choice", MISSION_ID, "displaced_households_relocated", false))
	return false


func interact_with_player(player: Node) -> bool:
	if not is_available_for_player() or not is_instance_valid(player) or not player is Node3D:
		return false
	if (player as Node3D).global_position.distance_to(global_position) > interaction_radius:
		return false
	match actor_kind:
		"register":
			if not bool(_progression.call("record_mission_choice", MISSION_ID, "kwfs_register_recovered", true)):
				return false
			if not bool(_progression.call("advance_objective", MISSION_ID, 0)):
				return false
			_set_dialogue("KWFS REGISTER RECOVERED\nField records intact. Destination: Green Front safehouse.")
			objective_interaction.emit(MISSION_ID, actor_kind)
			print("Missing KWFS register recovered from the former ranger trail cache.")
			return true
		"household_start":
			if not bool(_site.call("begin_household_relocation", player)):
				return false
			if not bool(_progression.call("record_mission_choice", MISSION_ID, "households_escort_started", true)):
				return false
			_set_dialogue("Stay together.\nThe Green Front safehouse is ahead.")
			objective_interaction.emit(MISSION_ID, actor_kind)
			return true
		"safe_zone":
			if not bool(_site.call("are_households_at_safehouse")):
				return false
			if not bool(_progression.call("record_mission_choice", MISSION_ID, "displaced_households_relocated", true)):
				return false
			if not bool(_progression.call("advance_objective", MISSION_ID, 1)):
				return false
			_site.call("finish_household_relocation")
			_set_dialogue("HOUSEHOLDS RECEIVED\nThe safehouse has room for everyone.")
			objective_interaction.emit(MISSION_ID, actor_kind)
			print("Displaced households reached the Green Front safehouse.")
			return true
		"leah":
			if int(_progression.get("current_objective_index")) < 2:
				return _play_community_first_dialogue()
			return _complete_leah_handoff()
	return false


func _play_community_first_dialogue() -> bool:
	var step := int(_progression.call("get_mission_choice", MISSION_ID, "leah_dialogue_step", 0))
	match step:
		0:
			_set_dialogue("You came back because you need something.")
			print("Leah: You came back because you need something.")
		1:
			_set_dialogue("People need a place to sleep tonight. Roads can wait.")
			print("Jabari: I need a road to Ndovu.\nLeah: People need a place to sleep tonight. Roads can wait.")
		2:
			_set_dialogue("If you help them, you will know why I don't hand strangers a map.")
			print("Jabari: If I help them, will you tell me what you know?\nLeah: No. If you help them, you'll know why I don't hand strangers a map.")
			_progression.call("record_mission_choice", MISSION_ID, "leah_first_contact", true)
			_progression.call("record_mission_choice", MISSION_ID, "leah_community_test_explained", true)
			_progression.call("record_mission_choice", MISSION_ID, "leah_dialogue_step", 3)
			objective_interaction.emit(MISSION_ID, "leah_dialogue")
			return true
		_:
			return false
	_progression.call("record_mission_choice", MISSION_ID, "leah_dialogue_step", step + 1)
	objective_interaction.emit(MISSION_ID, "leah_dialogue")
	return true


func _complete_leah_handoff() -> bool:
	if not bool(_progression.call("get_mission_choice", MISSION_ID, "kwfs_register_recovered", false)) or not bool(_progression.call("get_mission_choice", MISSION_ID, "displaced_households_relocated", false)):
		return false
	if not bool(_progression.call("record_mission_choice", MISSION_ID, "leah_trust", 1)):
		return false
	_progression.call("record_mission_choice", MISSION_ID, "kwfs_register_delivered_to_leah", true)
	_progression.call("record_mission_choice", MISSION_ID, "ndovu_route_unlocked", true)
	if not bool(_progression.call("advance_objective", MISSION_ID, 2)):
		return false
	_set_dialogue("You protected them, and you brought the register. I will show you the road to Ndovu.")
	objective_interaction.emit(MISSION_ID, "leah_handoff")
	print("Leah: You protected them, and you brought the register. The Kivu-Nyika route is open.")
	return bool(_progression.call("complete_active_mission", "default"))


func set_interaction_enabled(enabled: bool) -> void:
	_interaction_enabled = enabled
	if _interaction_body != null:
		_interaction_body.collision_layer = 1 if enabled else 0
		_interaction_body.collision_mask = 1 if enabled else 0


func _set_dialogue(value: String) -> void:
	if _dialogue_label != null:
		_dialogue_label.text = value
		_dialogue_label.visible = true


func _build_visuals() -> void:
	var marker := MeshInstance3D.new()
	marker.name = "ObjectiveMarker"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.18
	mesh.bottom_radius = 0.29
	mesh.height = 1.35
	mesh.radial_segments = 10
	marker.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = _marker_color()
	material.emission_enabled = true
	material.emission = _marker_color() * 0.18
	material.emission_energy_multiplier = 0.55
	marker.material_override = material
	marker.position.y = 0.68
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	var label := Label3D.new()
	label.name = "InteractionLabel"
	label.text = interaction_label
	label.font_size = 22
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.9, 0.94, 0.84)
	label.outline_size = 5
	label.position.y = 1.65
	add_child(label)
	_dialogue_label = Label3D.new()
	_dialogue_label.name = "DialogueLabel"
	_dialogue_label.font_size = 17
	_dialogue_label.pixel_size = 0.006
	_dialogue_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_dialogue_label.modulate = Color(0.97, 0.9, 0.73)
	_dialogue_label.outline_size = 5
	_dialogue_label.position.y = 2.35
	_dialogue_label.visible = false
	add_child(_dialogue_label)
	_interaction_body = StaticBody3D.new()
	_interaction_body.name = "InteractionCollider"
	_interaction_body.position.y = 0.75
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.9
	collision.shape = sphere
	_interaction_body.add_child(collision)
	add_child(_interaction_body)


func _marker_color() -> Color:
	match actor_kind:
		"register": return Color(0.65, 0.54, 0.27)
		"household_start": return Color(0.72, 0.47, 0.24)
		"safe_zone": return Color(0.22, 0.55, 0.38)
		"leah": return Color(0.17, 0.43, 0.32)
	return Color(0.43, 0.49, 0.43)


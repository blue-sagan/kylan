extends Node3D
class_name KylanTembweObjectiveActor

const MISSION_ID := "M02_CANOPY_FIRE"

var actor_kind := "nalia"
var objective_index := 0
var interaction_label := "TEMBWE OBJECTIVE"
var fire_index := 0
var _progression: Node
var _site: Node3D
var _interaction_body: StaticBody3D
var _dialogue_label: Label3D
var _interaction_enabled := true

func configure(progression: Node, site: Node3D, kind: String, index: int, label_text: String, local_position: Vector3) -> void:
	_progression = progression
	_site = site
	actor_kind = kind
	objective_index = index
	interaction_label = label_text
	position = local_position

func _ready() -> void:
	add_to_group("campaign_objectives")
	_build_visuals()

func set_interaction_enabled(enabled: bool) -> void:
	_interaction_enabled = enabled
	if is_instance_valid(_interaction_body):
		_interaction_body.collision_layer = 1 if enabled else 0
		_interaction_body.collision_mask = 1 if enabled else 0

func is_available_for_player() -> bool:
	if not _interaction_enabled or not is_instance_valid(_progression) or not is_instance_valid(_site):
		return false
	if str(_progression.get("active_mission_id")) != MISSION_ID or str(_progression.get("progression_state")) != "active":
		return false
	var current := int(_progression.get("current_objective_index"))
	match actor_kind:
		"nalia": return current == 0 and not bool(_progression.call("get_mission_choice", MISSION_ID, "evacuation_started", false))
		"fire_response": return current == 0 and bool(_progression.call("get_mission_choice", MISSION_ID, "evacuation_started", false)) and bool(_site.call("is_fire_active", fire_index))
		"safe_zone": return current == 0 and bool(_site.call("are_residents_safe"))
		"records": return current == 1
		"payment_evidence": return current == 2
	return false

func interact_with_player(player: Node) -> bool:
	if not is_available_for_player() or not is_instance_valid(player) or not player is Node3D:
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 4.0:
		return false
	match actor_kind:
		"nalia": return _interact_with_nalia(player as Node3D)
		"fire_response": return _interact_with_fire_response()
		"safe_zone": return _confirm_residents_safe()
		"records": return _preserve_village_records()
		"payment_evidence": return _trace_red_dust_payment()
	return false

func _interact_with_nalia(player: Node3D) -> bool:
	var step := int(_progression.call("get_mission_choice", MISSION_ID, "nalia_dialogue_step", 0))
	if step == 0:
		_set_dialogue("The fire reached the grain store. We need to move the families before the wind turns.")
		_progression.call("record_mission_choice", MISSION_ID, "nalia_dialogue_step", 1)
		print("Nalia: The fire reached the grain store. We need to move the families before the wind turns.")
		return true
	if step == 1:
		if not bool(_site.call("begin_resident_evacuation", player)):
			return false
		if not bool(_progression.call("record_mission_choice", MISSION_ID, "evacuation_started", true)):
			return false
		_progression.call("record_mission_choice", MISSION_ID, "nalia_dialogue_step", 2)
		_set_dialogue("Take everyone to the marked clearing. The water points are still working; put out the two fire fronts on your way.")
		print("Nalia: Take everyone to the marked clearing. Put out both fire fronts on your way.")
		return true
	return false

func _interact_with_fire_response() -> bool:
	if not bool(_site.call("suppress_fire", fire_index)):
		return false
	_set_dialogue("WATER LINE OPEN\nFIRE FRONT SUPPRESSED")
	print("Tembwe fire front %d suppressed at the village water point." % fire_index)
	return true

func _confirm_residents_safe() -> bool:
	if not bool(_site.call("are_residents_safe")):
		return false
	if not bool(_progression.call("record_mission_choice", MISSION_ID, "residents_safe", true)):
		return false
	_site.call("finish_resident_evacuation")
	if not bool(_progression.call("advance_objective", MISSION_ID, 0)):
		return false
	_set_dialogue("EVACUATION CONFIRMED\nAll residents are accounted for.")
	print("Tembwe residents reached the protected clearing after both fire fronts were suppressed.")
	return true

func _preserve_village_records() -> bool:
	if not bool(_progression.call("record_mission_choice", MISSION_ID, "village_records_preserved", true)):
		return false
	if not bool(_progression.call("record_mission_choice", MISSION_ID, "elder_njoroge_consulted", true)):
		return false
	if not bool(_progression.call("advance_objective", MISSION_ID, 1)):
		return false
	_set_dialogue("The village register is intact. The evacuation map was changed before the fire.")
	print("Elder Njoroge's Tembwe land and food-store records preserved.")
	return true

func _trace_red_dust_payment() -> bool:
	if not bool(_progression.call("record_mission_choice", MISSION_ID, "red_dust_payment_traced", true)):
		return false
	if not bool(_progression.call("record_mission_choice", MISSION_ID, "relocation_notice_payer", "RED_DUST")):
		return false
	if not bool(_progression.call("record_mission_choice", MISSION_ID, "green_front_trust", 1)):
		return false
	if not bool(_progression.call("advance_objective", MISSION_ID, 2)):
		return false
	_set_dialogue("The altered notices carry a Red Dust payment reference. The fire was used to hide a forced relocation.")
	print("Red Dust payment trail identified in the altered Tembwe relocation notices.")
	return bool(_progression.call("complete_active_mission", "default"))

func _set_dialogue(value: String) -> void:
	if is_instance_valid(_dialogue_label):
		_dialogue_label.text = value
		_dialogue_label.visible = true

func _build_visuals() -> void:
	var marker := MeshInstance3D.new()
	marker.name = "ObjectiveMarker"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.16
	mesh.bottom_radius = 0.27
	mesh.height = 1.2
	mesh.radial_segments = 10
	marker.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = _marker_color()
	material.emission_enabled = true
	material.emission = _marker_color() * 0.18
	material.emission_energy_multiplier = 0.6
	marker.material_override = material
	marker.position.y = 0.62
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	var label := Label3D.new()
	label.name = "InteractionLabel"
	label.text = interaction_label
	label.font_size = 20
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.91,0.94,0.85)
	label.outline_size = 5
	label.position.y = 1.55
	add_child(label)
	_dialogue_label = Label3D.new()
	_dialogue_label.name = "DialogueLabel"
	_dialogue_label.font_size = 16
	_dialogue_label.pixel_size = 0.006
	_dialogue_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_dialogue_label.modulate = Color(0.98,0.89,0.72)
	_dialogue_label.outline_size = 5
	_dialogue_label.position.y = 2.2
	_dialogue_label.visible = false
	add_child(_dialogue_label)
	_interaction_body = StaticBody3D.new()
	_interaction_body.name = "InteractionCollider"
	_interaction_body.position.y = 0.7
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.85
	collision.shape = sphere
	_interaction_body.add_child(collision)
	add_child(_interaction_body)

func _marker_color() -> Color:
	match actor_kind:
		"nalia": return Color(0.32,0.55,0.36)
		"fire_response": return Color(0.28,0.55,0.67)
		"safe_zone": return Color(0.24,0.61,0.42)
		"records": return Color(0.65,0.53,0.29)
		"payment_evidence": return Color(0.66,0.31,0.22)
	return Color(0.43,0.49,0.43)

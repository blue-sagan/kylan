extends CharacterBody3D
class_name KylanKCCompanionContact

const MISSION_ID := "M02B_BROKEN_BADGE"
var _progression: Node
var _follow_target: Node3D
var _following := false
var _interaction_enabled := true

func configure(progression: Node) -> void:
	_progression = progression

func _ready() -> void:
	add_to_group("campaign_objectives")
	_build_character()

func set_interaction_enabled(enabled: bool) -> void:
	_interaction_enabled = enabled

func interact_with_player(player: Node) -> bool:
	if not is_instance_valid(_progression):
		return false
	if str(_progression.get("active_mission_id")) == "M03_FATHERS_LEDGER":
		return interact_for_campaign_mission(player, "M03_FATHERS_LEDGER", "kc_transfer_discrepancy_verified")
	if not _interaction_enabled or not is_instance_valid(player) or not player is Node3D or not is_instance_valid(_progression):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 4.0:
		return false
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 1:
		return false
	if bool(_progression.call("get_mission_choice", MISSION_ID, "kc_manifest_preserved", false)):
		return false
	_progression.call("record_mission_choice", MISSION_ID, "kc_manifest_preserved", true)
	_progression.call("record_mission_choice", MISSION_ID, "kc_trust", 1)
	if not bool(_progression.call("advance_objective", MISSION_ID, 1)):
		return false
	begin_following(player as Node3D)
	print("K.C. contact established. The arms-transfer manifest is secured.")
	return true

func interact_for_campaign_mission(player: Node, mission_id: String, choice_key: String) -> bool:
	if not _interaction_enabled or not is_instance_valid(player) or not player is Node3D or not is_instance_valid(_progression):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 4.0:
		return false
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != mission_id:
		return false
	if bool(_progression.call("get_mission_choice", mission_id, choice_key, false)):
		return false
	if not bool(_progression.call("record_mission_choice", mission_id, choice_key, true)):
		return false
	_progression.call("record_mission_choice", mission_id, "kc_trust", 2)
	print("K.C. verified the rail-transfer discrepancy.")
	return true

func begin_following(target: Node3D) -> void:
	_follow_target = target
	_following = is_instance_valid(target)
	set_physics_process(_following)

func is_following() -> bool:
	return _following and is_instance_valid(_follow_target)

func promote_to_companion(world: Node3D, target: Node3D) -> void:
	if is_instance_valid(world) and get_parent() != world:
		reparent(world, true)
	add_to_group("campaign_contacts")
	add_to_group("campaign_companions")
	begin_following(target)

func _physics_process(delta: float) -> void:
	if not is_following():
		return
	var offset := _follow_target.global_position - global_position
	var planar := Vector3(offset.x, 0.0, offset.z)
	if planar.length() > 3.0:
		var direction := planar.normalized()
		velocity.x = direction.x * 2.4
		velocity.z = direction.z * 2.4
		look_at(global_position + direction, Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 7.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 7.0 * delta)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0
	move_and_slide()

func _build_character() -> void:
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.34
	body_mesh.height = 1.35
	var body := MeshInstance3D.new()
	body.name = "FieldJacket"
	body.mesh = body_mesh
	body.position.y = 0.95
	var jacket := StandardMaterial3D.new()
	jacket.albedo_color = Color(0.17,0.23,0.19)
	jacket.roughness = 0.95
	body.material_override = jacket
	add_child(body)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	var head := MeshInstance3D.new()
	head.name = "Head"
	head.mesh = head_mesh
	head.position = Vector3(0.0,1.82,0.0)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.35,0.22,0.15)
	head.material_override = skin
	add_child(head)
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.24
	hair_mesh.height = 0.25
	var hair := MeshInstance3D.new()
	hair.name = "Hair"
	hair.mesh = hair_mesh
	hair.position = Vector3(0.0,2.0,0.0)
	var hair_material := StandardMaterial3D.new()
	hair_material.albedo_color = Color(0.045,0.04,0.035)
	hair.material_override = hair_material
	add_child(hair)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.7
	collider.shape = capsule
	collider.position.y = 0.95
	add_child(collider)
	var label := Label3D.new()
	label.name = "ContactLabel"
	label.text = "K.C. — THE SILENT BLADE"
	label.font_size = 22
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.35
	label.outline_size = 5
	add_child(label)

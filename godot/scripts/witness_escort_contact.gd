extends CharacterBody3D
class_name KylanWitnessEscortContact

const MISSION_ID := "M03A_THE_WITNESS"
var _progression: Node
var _follow_target: Node3D
var _following := false
var _interaction_enabled := true
var _withdrawn := false

func configure(progression: Node) -> void:
	_progression = progression

func _ready() -> void:
	add_to_group("campaign_objectives")
	_build_character()

func set_interaction_enabled(enabled: bool) -> void:
	_interaction_enabled = enabled

func interact_with_player(player: Node) -> bool:
	if not _interaction_enabled or not is_instance_valid(player) or not player is Node3D or not is_instance_valid(_progression):
		return false
	if _withdrawn or (player as Node3D).global_position.distance_to(global_position) > 4.0:
		return false
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 1:
		return false
	if not bool(_progression.call("get_mission_choice","M03_FATHERS_LEDGER","samuel_journal_recovered",false)):
		return false
	if not bool(_progression.call("record_mission_choice",MISSION_ID,"credibility_established",true)):
		return false
	_progression.call("record_mission_choice",MISSION_ID,"evidence_strength",1)
	if not bool(_progression.call("advance_objective",MISSION_ID,1)):
		return false
	begin_following(player as Node3D)
	print("Former records clerk trusts Jabari with the altered case-file testimony.")
	return true

func begin_following(target: Node3D) -> void:
	_follow_target = target
	_following = is_instance_valid(target) and not _withdrawn
	set_physics_process(_following)

func stop_following() -> void:
	_following = false
	_follow_target = null
	velocity = Vector3.ZERO
	set_physics_process(false)

func is_following() -> bool:
	return _following and is_instance_valid(_follow_target)

func set_withdrawn(value: bool) -> void:
	_withdrawn = value
	if value:
		stop_following()
		visible = false

func _physics_process(delta: float) -> void:
	if not is_following(): return
	var offset := _follow_target.global_position-global_position
	var planar := Vector3(offset.x,0.0,offset.z)
	if planar.length() > 2.8:
		var direction := planar.normalized()
		velocity.x = direction.x*2.0
		velocity.z = direction.z*2.0
		look_at(global_position+direction,Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x,0.0,6.0*delta)
		velocity.z = move_toward(velocity.z,0.0,6.0*delta)
	if not is_on_floor(): velocity.y -= 18.0*delta
	elif velocity.y < 0.0: velocity.y = 0.0
	move_and_slide()

func _build_character() -> void:
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.31
	body_mesh.height = 1.3
	var body := MeshInstance3D.new()
	body.name = "ClerkJacket"
	body.mesh = body_mesh
	body.position.y = 0.92
	var jacket := StandardMaterial3D.new()
	jacket.albedo_color = Color(0.42,0.35,0.25)
	body.material_override = jacket
	add_child(body)
	var head := MeshInstance3D.new()
	head.name = "Head"
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position.y = 1.78
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.36,0.23,0.16)
	head.material_override = skin
	add_child(head)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.7
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)
	var label := Label3D.new()
	label.name = "ClerkLabel"
	label.text = "FORMER RECORDS CLERK"
	label.font_size = 20
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.25
	label.outline_size = 5
	add_child(label)

extends Node3D
class_name KylanTembweResidentGroup

var _player: Node3D
var _following := false
var _safe := false
var _speed := 2.2
var _safe_zone_position := Vector3.ZERO
var _members: Array[Node3D] = []

func configure(safe_zone_position: Vector3) -> void:
	_safe_zone_position = safe_zone_position

func _ready() -> void:
	_build_members()
	set_process(false)

func begin_following(player: Node3D) -> bool:
	if _safe or _following or not is_instance_valid(player):
		return false
	_player = player
	_following = true
	set_process(true)
	return true

func resume_following(player: Node3D) -> void:
	if _safe or not is_instance_valid(player):
		return
	_player = player
	_following = true
	set_process(true)

func stop_following() -> void:
	_following = false
	_safe = true
	set_process(false)

func settle_at_safe_zone() -> void:
	global_position = _safe_zone_position
	stop_following()

func is_following() -> bool:
	return _following

func are_at_safe_zone() -> bool:
	return _safe or global_position.distance_to(_safe_zone_position) <= 7.5

func _process(delta: float) -> void:
	if not _following or not is_instance_valid(_player):
		return
	var target := _player.global_position + _player.global_basis.z * 3.0 + Vector3.UP * 0.05
	global_position = global_position.move_toward(target, minf(_speed * maxf(delta,0.0), 1.1))
	look_at(Vector3(_player.global_position.x,global_position.y,_player.global_position.z),Vector3.UP)
	if global_position.distance_to(_safe_zone_position) <= 7.5:
		settle_at_safe_zone()

func _build_members() -> void:
	var clothing := [Color(0.39,0.31,0.22),Color(0.23,0.34,0.27),Color(0.49,0.40,0.29),Color(0.27,0.31,0.25),Color(0.42,0.33,0.26)]
	var names := ["TembweResidentAdultA","TembweResidentAdultB","TembweResidentChildA","TembweResidentElder","TembweResidentTeacher"]
	for index in range(names.size()):
		var member := Node3D.new()
		member.name = names[index]
		member.position = Vector3(float(index%3)*1.0-1.0,0.0,float(index/3)*1.0)
		add_child(member)
		var body := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.19 if index == 2 else 0.24
		capsule.height = 0.76 if index == 2 else 0.98
		capsule.radial_segments = 8
		capsule.rings = 3
		body.mesh = capsule
		var fabric := StandardMaterial3D.new()
		fabric.albedo_color = clothing[index]
		fabric.roughness = 0.95
		body.material_override = fabric
		body.position.y = 0.58 if index == 2 else 0.73
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		member.add_child(body)
		var head := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.12 if index == 2 else 0.155
		sphere.height = sphere.radius * 2.0
		sphere.radial_segments = 8
		head.mesh = sphere
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color(0.32,0.19,0.13)
		skin.roughness = 0.96
		head.material_override = skin
		head.position.y = 1.02 if index == 2 else 1.30
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		member.add_child(head)
		_members.append(member)

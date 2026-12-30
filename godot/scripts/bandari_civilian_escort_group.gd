extends Node3D
class_name KylanBandariCivilianEscortGroup

var _player: Node3D
var _following := false
var _settled := false
var _speed := 2.4
var _safe_district := Vector3.ZERO
var _members: Array[Node3D] = []


func configure(safe_district: Vector3) -> void:
	_safe_district = safe_district


func _ready() -> void:
	_build_members()
	set_process(false)


func begin_following(player: Node3D) -> void:
	_player = player
	_following = true
	_settled = false
	set_process(true)


func stop_following() -> void:
	_following = false
	_settled = true
	set_process(false)


func is_following() -> bool:
	return _following


func are_at_safe_district() -> bool:
	if _settled:
		return true
	return global_position.distance_to(_safe_district) <= 9.5


func _process(delta: float) -> void:
	if not _following or not is_instance_valid(_player):
		return
	var target := _player.global_position + _player.global_basis.z * 3.2 + Vector3.UP * 0.05
	var distance := global_position.distance_to(target)
	if distance > 0.05:
		global_position = global_position.move_toward(target, minf(_speed * delta, 1.25))
		look_at(Vector3(_player.global_position.x, global_position.y, _player.global_position.z), Vector3.UP)
	if global_position.distance_to(_safe_district) <= 9.5:
		_following = false
		_settled = true
		set_process(false)


func _build_members() -> void:
	var clothing := [Color(0.50, 0.30, 0.18), Color(0.21, 0.32, 0.29), Color(0.57, 0.43, 0.24)]
	for index in range(3):
		var member := Node3D.new()
		member.name = ["StrandedParent", "StrandedElder", "StrandedChild"][index]
		member.position = Vector3(float(index - 1) * 1.25, 0.0, float(index % 2) * 0.85)
		add_child(member)
		var body := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.27 if index < 2 else 0.21
		capsule.height = 1.05 if index < 2 else 0.8
		capsule.radial_segments = 8
		capsule.rings = 3
		body.mesh = capsule
		var material := StandardMaterial3D.new()
		material.albedo_color = clothing[index]
		material.roughness = 0.93
		body.material_override = material
		body.position.y = 0.78 if index < 2 else 0.55
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		member.add_child(body)
		var head := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.17 if index < 2 else 0.135
		sphere.height = sphere.radius * 2.0
		sphere.radial_segments = 8
		head.mesh = sphere
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color(0.34, 0.21, 0.15)
		skin.roughness = 0.94
		head.material_override = skin
		head.position.y = 1.42 if index < 2 else 1.02
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		member.add_child(head)
		_members.append(member)

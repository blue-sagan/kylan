extends Node3D
class_name KylanGreenFrontHouseholdGroup

var _player: Node3D
var _following := false
var _relocated := false
var _speed := 2.25
var _safehouse_position := Vector3.ZERO
var _members: Array[Node3D] = []


func configure(safehouse_position: Vector3) -> void:
	_safehouse_position = safehouse_position


func _ready() -> void:
	_build_members()
	set_process(false)


func begin_following(player: Node3D) -> bool:
	if _relocated or _following or not is_instance_valid(player):
		return false
	_player = player
	_following = true
	set_process(true)
	return true


func resume_following(player: Node3D) -> void:
	if _relocated or not is_instance_valid(player):
		return
	_player = player
	global_position = player.global_position - player.global_basis.z * 3.0
	_following = true
	set_process(true)


func stop_following() -> void:
	_following = false
	_relocated = true
	set_process(false)


func settle_at_safehouse() -> void:
	global_position = _safehouse_position
	stop_following()


func is_following() -> bool:
	return _following


func are_at_safehouse() -> bool:
	return _relocated or global_position.distance_to(_safehouse_position) <= 7.5


func _process(delta: float) -> void:
	if not _following or not is_instance_valid(_player):
		return
	var target := _player.global_position + _player.global_basis.z * 3.3 + Vector3.UP * 0.05
	global_position = global_position.move_toward(target, minf(_speed * delta, 1.1))
	look_at(Vector3(_player.global_position.x, global_position.y, _player.global_position.z), Vector3.UP)
	if global_position.distance_to(_safehouse_position) <= 7.5:
		settle_at_safehouse()


func _build_members() -> void:
	var clothing := [Color(0.39, 0.31, 0.22), Color(0.20, 0.31, 0.28), Color(0.52, 0.43, 0.31), Color(0.27, 0.34, 0.25)]
	for index in range(4):
		var member := Node3D.new()
		member.name = ["DisplacedHouseholdAdultA", "DisplacedHouseholdAdultB", "DisplacedHouseholdChildA", "DisplacedHouseholdElder"][index]
		member.position = Vector3(float(index % 2) * 1.1 - 0.55, 0.0, float(index / 2) * 1.0)
		add_child(member)
		var body := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.24 if index != 2 else 0.19
		capsule.height = 0.96 if index != 2 else 0.74
		capsule.radial_segments = 8
		capsule.rings = 3
		body.mesh = capsule
		var fabric := StandardMaterial3D.new()
		fabric.albedo_color = clothing[index]
		fabric.roughness = 0.94
		body.material_override = fabric
		body.position.y = 0.72 if index != 2 else 0.56
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		member.add_child(body)
		var head := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.155 if index != 2 else 0.12
		sphere.height = sphere.radius * 2.0
		sphere.radial_segments = 8
		head.mesh = sphere
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color(0.33, 0.20, 0.14)
		skin.roughness = 0.96
		head.material_override = skin
		head.position.y = 1.30 if index != 2 else 1.01
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		member.add_child(head)
		_members.append(member)

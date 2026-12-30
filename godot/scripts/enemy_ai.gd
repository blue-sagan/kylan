extends CharacterBody3D
class_name KylanEnemy

signal health_changed(current_health: float, maximum_health: float)
signal died(enemy: Node)

@export_range(1.0, 500.0, 1.0) var max_health: float = 60.0
@export_range(1.0, 100.0, 1.0) var detection_range: float = 38.0
@export_range(0.5, 8.0, 0.1) var move_speed: float = 2.8
@export_range(0.5, 5.0, 0.1) var attack_range: float = 2.0
@export_range(1.0, 100.0, 1.0) var attack_damage: float = 8.0
@export_range(0.25, 5.0, 0.05) var attack_interval: float = 1.25

var current_health: float = 60.0
var is_dead: bool = false
var state: StringName = &"idle"
var target: Node3D
var _attack_cooldown: float = 0.0
var _alive_collision_layer: int = 1
var _alive_collision_mask: int = 1

func _ready() -> void:
	_alive_collision_layer = collision_layer
	_alive_collision_mask = collision_mask
	current_health = max_health
	health_changed.emit(current_health, max_health)

func set_target(value: Node3D) -> void:
	target = value

func apply_damage(amount: float) -> void:
	if is_dead or not is_finite(amount) or amount <= 0.0:
		return
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		is_dead = true
		state = &"dead"
		velocity = Vector3.ZERO
		collision_layer = 0
		collision_mask = 0
		set_physics_process(false)
		hide()
		died.emit(self)

func restore_health(value: float) -> void:
	if not is_finite(value):
		return
	current_health = clampf(value, 0.0, max_health)
	is_dead = current_health <= 0.0
	velocity = Vector3.ZERO
	if is_dead:
		state = &"dead"
		collision_layer = 0
		collision_mask = 0
		set_physics_process(false)
		hide()
	else:
		state = &"idle"
		collision_layer = _alive_collision_layer
		collision_mask = _alive_collision_mask
		set_physics_process(true)
		show()
	health_changed.emit(current_health, max_health)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if not is_instance_valid(target):
		state = &"idle"
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta)
		_apply_gravity(delta)
		move_and_slide()
		return
	var offset := target.global_position - global_position
	var planar_offset := Vector3(offset.x, 0.0, offset.z)
	var distance := planar_offset.length()
	if distance > detection_range:
		state = &"idle"
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta)
	elif distance > attack_range:
		state = &"chasing"
		if distance > 0.0001:
			var direction := planar_offset.normalized()
			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed
			look_at(global_position + direction, Vector3.UP)
	else:
		state = &"attacking"
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta)
		if _attack_cooldown <= 0.0 and target.has_method("apply_damage"):
			target.call("apply_damage", attack_damage)
			_attack_cooldown = attack_interval
	_apply_gravity(delta)
	move_and_slide()

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

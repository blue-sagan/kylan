extends CharacterBody3D

## African lion controller: habitat-bounded movement, stalking, pursuit and defensive retreat.

signal wildlife_state_changed(state_name: String)
signal hunt_attack_requested(target: Node3D)

enum WildlifeState { IDLE, WANDER, STALK, CHASE, FLEE }

@export var habitat_tags: PackedStringArray = ["savannah", "woodland", "open_acacia"]
@export_range(0.2, 3.0, 0.1) var walk_speed: float = 1.25
@export_range(1.0, 5.0, 0.1) var trot_speed: float = 2.7
@export_range(2.0, 8.0, 0.1) var run_speed: float = 5.4
@export_range(3.0, 35.0, 1.0) var wander_radius: float = 24.0
@export_range(1.0, 20.0, 0.5) var idle_duration_min: float = 5.0
@export_range(1.0, 30.0, 0.5) var idle_duration_max: float = 14.0
@export_range(20.0, 150.0, 1.0) var lod_mid_distance: float = 95.0

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var model_root: Node3D = $Model
@onready var animation_player: AnimationPlayer = model_root.find_child("AnimationPlayer", true, false) as AnimationPlayer

var wildlife_state: WildlifeState = WildlifeState.IDLE
var _home_position: Vector3
var _state_time_left: float = 0.0
var _rng := RandomNumberGenerator.new()
var _hunt_target: Node3D
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var _attack_cooldown: float = 0.0


func _ready() -> void:
	_rng.randomize()
	_home_position = global_position
	_configure_lod_ranges()
	navigation_agent.path_desired_distance = 0.5
	navigation_agent.target_desired_distance = 0.8
	navigation_agent.avoidance_enabled = false
	_enter_idle()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)

	match wildlife_state:
		WildlifeState.IDLE:
			_stop_horizontal(delta)
			_state_time_left -= delta
			if _state_time_left <= 0.0:
				_begin_wander()
		WildlifeState.WANDER:
			_follow_navigation(walk_speed, delta)
			if global_position.distance_to(navigation_agent.target_position) <= navigation_agent.target_desired_distance + 0.3:
				_enter_idle()
		WildlifeState.STALK:
			if not is_instance_valid(_hunt_target):
				_hunt_target = null
				_enter_idle()
			else:
				var distance := global_position.distance_to(_hunt_target.global_position)
				navigation_agent.target_position = _hunt_target.global_position
				if distance <= 2.0:
					_request_attack()
				elif distance <= 12.0:
					_set_state(WildlifeState.CHASE)
					_play_animation("Lion_Run")
				else:
					_follow_navigation(walk_speed, delta)
		WildlifeState.CHASE:
			if not is_instance_valid(_hunt_target):
				_hunt_target = null
				_enter_idle()
			else:
				var distance := global_position.distance_to(_hunt_target.global_position)
				navigation_agent.target_position = _hunt_target.global_position
				if distance <= 2.0:
					_request_attack()
				else:
					_follow_navigation(run_speed, delta)
		WildlifeState.FLEE:
			_follow_navigation(run_speed, delta)
			_state_time_left -= delta
			if _state_time_left <= 0.0:
				_hunt_target = null
				_enter_idle()

	move_and_slide()


func set_home_position(position: Vector3) -> void:
	_home_position = position


func start_hunt(target: Node3D) -> void:
	if not is_instance_valid(target):
		return
	_hunt_target = target
	navigation_agent.target_position = target.global_position
	var distance := global_position.distance_to(target.global_position)
	if distance <= 2.0:
		_request_attack()
	elif distance <= 12.0:
		_set_state(WildlifeState.CHASE)
		_play_animation("Lion_Run")
	else:
		_set_state(WildlifeState.STALK)
		_play_animation("Lion_Walk")


func react_to_threat(source_position: Vector3) -> void:
	_hunt_target = null
	var away := global_position - source_position
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = -global_basis.z
	away = away.normalized()
	navigation_agent.target_position = global_position + away * _rng.randf_range(18.0, 32.0)
	_set_state(WildlifeState.FLEE)
	_state_time_left = 8.0
	_play_animation("Lion_Run")


func get_wildlife_state_name() -> String:
	match wildlife_state:
		WildlifeState.IDLE:
			return "idle"
		WildlifeState.WANDER:
			return "wander"
		WildlifeState.STALK:
			return "stalk"
		WildlifeState.CHASE:
			return "chase"
		WildlifeState.FLEE:
			return "flee"
	return "unknown"


func _enter_idle() -> void:
	_set_state(WildlifeState.IDLE)
	_state_time_left = _rng.randf_range(idle_duration_min, maxf(idle_duration_min, idle_duration_max))
	velocity.x = 0.0
	velocity.z = 0.0
	_play_animation("Lion_Idle")


func _begin_wander() -> void:
	var angle := _rng.randf_range(0.0, TAU)
	var distance := _rng.randf_range(5.0, wander_radius)
	navigation_agent.target_position = _home_position + Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
	_set_state(WildlifeState.WANDER)
	_play_animation("Lion_Walk")


func _follow_navigation(speed: float, delta: float) -> void:
	var next_position := navigation_agent.get_next_path_position()
	var direction := next_position - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0025:
		direction = navigation_agent.target_position - global_position
		direction.y = 0.0
	if direction.length_squared() < 0.0025:
		_stop_horizontal(delta)
		return
	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	var target_basis := Basis.looking_at(Vector3(direction.x, 0.0, direction.z), Vector3.UP)
	global_basis = global_basis.slerp(target_basis, clampf(4.5 * delta, 0.0, 1.0))


func _stop_horizontal(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, run_speed * delta)
	velocity.z = move_toward(velocity.z, 0.0, run_speed * delta)


func _request_attack() -> void:
	if _attack_cooldown > 0.0 or not is_instance_valid(_hunt_target):
		return
	_attack_cooldown = 2.5
	velocity.x = 0.0
	velocity.z = 0.0
	_play_animation("Lion_Attack")
	hunt_attack_requested.emit(_hunt_target)
	_set_state(WildlifeState.IDLE)
	_state_time_left = 1.2


func _configure_lod_ranges() -> void:
	for node in model_root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		match geometry.name:
			"African Lion":
				geometry.visibility_range_begin = 0.0
				geometry.visibility_range_end = 40.0
			"African Lion LOD1":
				geometry.visibility_range_begin = 40.0
				geometry.visibility_range_end = lod_mid_distance
			"African Lion LOD2":
				geometry.visibility_range_begin = lod_mid_distance
				geometry.visibility_range_end = 0.0
			_:
				geometry.visibility_range_begin = 0.0
				geometry.visibility_range_end = 40.0


func _play_animation(animation_name: String) -> void:
	if animation_player != null and animation_player.has_animation(animation_name):
		if animation_player.current_animation != animation_name:
			animation_player.play(animation_name)


func _set_state(next_state: WildlifeState) -> void:
	if wildlife_state == next_state:
		return
	wildlife_state = next_state
	wildlife_state_changed.emit(get_wildlife_state_name())

extends CharacterBody3D

## Shared controller for animated African herbivores using the CC BY 4.0 wildlife pack.
## Imported glTF scenes use Godot's automatic mesh LOD generation.

signal wildlife_state_changed(state_name: String)

enum WildlifeState { IDLE, WANDER, FLEE }

@export var species_name: String = "African Wildlife"
@export var habitat_tags: PackedStringArray = ["savannah", "woodland"]
@export var animation_idle: StringName = &"Idle"
@export var animation_walk: StringName = &"Walk"
@export var animation_run: StringName = &"Run"
@export_range(0.2, 4.0, 0.1) var walk_speed: float = 1.4
@export_range(1.0, 8.0, 0.1) var run_speed: float = 4.2
@export_range(3.0, 50.0, 1.0) var wander_radius: float = 18.0
@export_range(1.0, 25.0, 0.5) var idle_duration_min: float = 3.0
@export_range(1.0, 30.0, 0.5) var idle_duration_max: float = 9.0
@export_range(1.0, 30.0, 0.5) var flee_duration: float = 7.0
@export_range(2.0, 20.0, 0.5) var herd_follow_distance: float = 8.0

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var model_root: Node3D = $Model
@onready var animation_player: AnimationPlayer = model_root.find_child("AnimationPlayer", true, false) as AnimationPlayer

var wildlife_state: WildlifeState = WildlifeState.IDLE
var _home_position: Vector3
var _state_time_left: float = 0.0
var _flee_target: Vector3
var herd_leader: Node3D
var _herd_offset: Vector3 = Vector3.ZERO
var _herd_repath_timer: float = 0.0
var _rng := RandomNumberGenerator.new()
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))


func _ready() -> void:
	_rng.randomize()
	_home_position = global_position
	navigation_agent.path_desired_distance = 0.55
	navigation_agent.target_desired_distance = 0.9
	navigation_agent.avoidance_enabled = false
	_configure_imported_lods()
	_enter_idle()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	_update_herd_follow(delta)

	match wildlife_state:
		WildlifeState.IDLE:
			_stop_horizontal(delta)
			if not is_instance_valid(herd_leader):
				_state_time_left -= delta
				if _state_time_left <= 0.0:
					_begin_wander()
		WildlifeState.WANDER:
			_follow_navigation(walk_speed, delta)
			if global_position.distance_to(navigation_agent.target_position) <= navigation_agent.target_desired_distance + 0.3:
				_enter_idle()
		WildlifeState.FLEE:
			_follow_navigation(run_speed, delta)
			_state_time_left -= delta
			if _state_time_left <= 0.0 or global_position.distance_to(_flee_target) <= navigation_agent.target_desired_distance + 0.3:
				_enter_idle()

	move_and_slide()


func set_home_position(position: Vector3) -> void:
	_home_position = position


func set_herd_leader(leader: Node3D, offset: Vector3 = Vector3.ZERO) -> void:
	herd_leader = leader
	_herd_offset = offset
	_herd_repath_timer = 0.0


func _update_herd_follow(delta: float) -> void:
	if not is_instance_valid(herd_leader) or wildlife_state == WildlifeState.FLEE:
		return
	_herd_repath_timer -= delta
	if _herd_repath_timer > 0.0:
		return
	var follow_position := herd_leader.global_position + _herd_offset
	var distance := global_position.distance_to(follow_position)
	if distance > herd_follow_distance:
		navigation_agent.target_position = follow_position
		if wildlife_state == WildlifeState.IDLE:
			_set_state(WildlifeState.WANDER)
			_play_animation(animation_walk)
	elif wildlife_state == WildlifeState.WANDER:
		_enter_idle()
	_herd_repath_timer = 0.8


func react_to_threat(source_position: Vector3) -> void:
	var away := global_position - source_position
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = -global_basis.z
	away = away.normalized()
	_flee_target = global_position + away * _rng.randf_range(16.0, 28.0)
	navigation_agent.target_position = _flee_target
	_set_state(WildlifeState.FLEE)
	_state_time_left = flee_duration
	_play_animation(animation_run)


func get_wildlife_state_name() -> String:
	match wildlife_state:
		WildlifeState.IDLE:
			return "idle"
		WildlifeState.WANDER:
			return "wander"
		WildlifeState.FLEE:
			return "flee"
	return "unknown"


func _enter_idle() -> void:
	_set_state(WildlifeState.IDLE)
	_state_time_left = _rng.randf_range(idle_duration_min, maxf(idle_duration_min, idle_duration_max))
	velocity.x = 0.0
	velocity.z = 0.0
	_play_animation(animation_idle)


func _begin_wander() -> void:
	var angle := _rng.randf_range(0.0, TAU)
	var distance := _rng.randf_range(4.0, wander_radius)
	navigation_agent.target_position = _home_position + Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
	_set_state(WildlifeState.WANDER)
	_play_animation(animation_walk)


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
	global_basis = global_basis.slerp(target_basis, clampf(4.0 * delta, 0.0, 1.0))


func _stop_horizontal(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, run_speed * delta)
	velocity.z = move_toward(velocity.z, 0.0, run_speed * delta)


func _configure_imported_lods() -> void:
	for node in model_root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		geometry.lod_bias = 1.0


func _play_animation(animation_name: StringName) -> void:
	if animation_player != null and animation_player.has_animation(animation_name):
		if animation_player.current_animation != animation_name:
			animation_player.play(animation_name)


func _set_state(next_state: WildlifeState) -> void:
	if wildlife_state == next_state:
		return
	wildlife_state = next_state
	wildlife_state_changed.emit(get_wildlife_state_name())

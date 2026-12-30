extends CharacterBody3D

## Production CC0 African savannah elephant controller.
## Spawn only in compatible savannah, woodland, riverine and lakeside habitat zones.

signal wildlife_state_changed(state_name: String)

enum WildlifeState { IDLE, WANDER, FLEE }

@export var habitat_tags: PackedStringArray = ["savannah", "woodland", "riverine", "lakeside"]
@export_range(0.2, 4.0, 0.1) var walk_speed: float = 1.55
@export_range(1.0, 7.0, 0.1) var run_speed: float = 4.0
@export_range(3.0, 40.0, 1.0) var wander_radius: float = 16.0
@export_range(1.0, 20.0, 0.5) var idle_duration_min: float = 4.0
@export_range(1.0, 25.0, 0.5) var idle_duration_max: float = 10.0
@export_range(2.0, 15.0, 0.5) var flee_duration: float = 7.0
@export var lod_near_distance: float = 45.0
@export var lod_mid_distance: float = 105.0

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var model_root: Node3D = $Model
@onready var animation_player: AnimationPlayer = model_root.find_child("AnimationPlayer", true, false) as AnimationPlayer

var wildlife_state: WildlifeState = WildlifeState.IDLE
var _home_position: Vector3
var _state_time_left: float = 0.0
var _flee_target: Vector3
var _rng := RandomNumberGenerator.new()
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))


func _ready() -> void:
	_rng.randomize()
	_home_position = global_position
	_configure_lod_ranges()
	navigation_agent.path_desired_distance = 0.6
	navigation_agent.target_desired_distance = 1.0
	navigation_agent.avoidance_enabled = false
	_enter_idle()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	match wildlife_state:
		WildlifeState.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, walk_speed * 3.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, walk_speed * 3.0 * delta)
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
	_play_animation("Elephant_Run")


func set_home_position(position: Vector3) -> void:
	_home_position = position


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
	_play_animation("Elephant_Idle")


func _begin_wander() -> void:
	var angle := _rng.randf_range(0.0, TAU)
	var distance := _rng.randf_range(4.0, wander_radius)
	var destination := _home_position + Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
	navigation_agent.target_position = destination
	_set_state(WildlifeState.WANDER)
	_play_animation("Elephant_Walk")


func _follow_navigation(speed: float, delta: float) -> void:
	var next_position := navigation_agent.get_next_path_position()
	var direction := next_position - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0025:
		direction = navigation_agent.target_position - global_position
		direction.y = 0.0
	if direction.length_squared() < 0.0025:
		velocity.x = move_toward(velocity.x, 0.0, speed * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * delta)
		return
	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	var target_basis := Basis.looking_at(Vector3(direction.x, 0.0, direction.z), Vector3.UP)
	global_basis = global_basis.slerp(target_basis, clampf(4.0 * delta, 0.0, 1.0))


func _configure_lod_ranges() -> void:
	for node in model_root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		match geometry.name:
			"African Elephant":
				geometry.visibility_range_begin = 0.0
				geometry.visibility_range_end = lod_near_distance
			"African Elephant LOD1":
				geometry.visibility_range_begin = lod_near_distance
				geometry.visibility_range_end = lod_mid_distance
			"African Elephant LOD2":
				geometry.visibility_range_begin = lod_mid_distance
				geometry.visibility_range_end = 0.0
			_:
				geometry.visibility_range_begin = 0.0
				geometry.visibility_range_end = lod_near_distance


func _play_animation(animation_name: String) -> void:
	if animation_player != null and animation_player.has_animation(animation_name):
		if animation_player.current_animation != animation_name:
			animation_player.play(animation_name)


func _set_state(next_state: WildlifeState) -> void:
	if wildlife_state == next_state:
		return
	wildlife_state = next_state
	wildlife_state_changed.emit(get_wildlife_state_name())

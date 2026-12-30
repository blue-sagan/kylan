extends CharacterBody3D

## Habitat-aware starter controller for the African savannah elephant.
## The population manager is responsible for spawning this scene only in compatible biomes.

enum WildlifeState { IDLE, WANDER, FLEE }

@export var habitat_tags: PackedStringArray = ["savannah", "woodland", "riverine", "lakeside"]
@export_range(0.2, 4.0, 0.1) var walk_speed: float = 1.65
@export_range(1.0, 7.0, 0.1) var flee_speed: float = 4.2
@export_range(3.0, 40.0, 1.0) var wander_radius: float = 14.0
@export_range(1.0, 15.0, 0.5) var idle_duration_min: float = 4.0
@export_range(1.0, 20.0, 0.5) var idle_duration_max: float = 9.0
@export_range(2.0, 15.0, 0.5) var flee_duration: float = 6.0

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var animation_player: AnimationPlayer = $Model/AnimationPlayer
@onready var lod_animation_player: AnimationPlayer = $LOD1/AnimationPlayer

var wildlife_state: WildlifeState = WildlifeState.IDLE
var _home_position: Vector3
var _state_time_left: float = 0.0
var _flee_target: Vector3
var _rng := RandomNumberGenerator.new()
var _gravity: float = 9.8


func _ready() -> void:
	_rng.randomize()
	_home_position = global_position
	_configure_lod_ranges()
	navigation_agent.path_desired_distance = 0.55
	navigation_agent.target_desired_distance = 0.9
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
			if global_position.distance_to(navigation_agent.target_position) <= navigation_agent.target_desired_distance + 0.25:
				_enter_idle()
		WildlifeState.FLEE:
			_follow_navigation(flee_speed, delta)
			_state_time_left -= delta
			if _state_time_left <= 0.0 or global_position.distance_to(_flee_target) <= navigation_agent.target_desired_distance + 0.25:
				_enter_idle()

	move_and_slide()


func react_to_threat(source_position: Vector3) -> void:
	var away := global_position - source_position
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = -global_basis.z
	away = away.normalized()
	_flee_target = global_position + away * _rng.randf_range(12.0, 22.0)
	navigation_agent.target_position = _flee_target
	wildlife_state = WildlifeState.FLEE
	_state_time_left = flee_duration
	_play_animation("Elephant_Walk")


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
	wildlife_state = WildlifeState.IDLE
	_state_time_left = _rng.randf_range(idle_duration_min, maxf(idle_duration_min, idle_duration_max))
	velocity.x = 0.0
	velocity.z = 0.0
	_play_animation("Elephant_Idle")


func _begin_wander() -> void:
	var angle := _rng.randf_range(0.0, TAU)
	var distance := _rng.randf_range(4.0, wander_radius)
	var destination := _home_position + Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
	navigation_agent.target_position = destination
	wildlife_state = WildlifeState.WANDER
	_play_animation("Elephant_Walk")


func _follow_navigation(speed: float, delta: float) -> void:
	var next_position := navigation_agent.get_next_path_position()
	var direction := next_position - global_position
	direction.y = 0.0

	# A local NavigationRegion3D is not yet baked for every habitat. When the
	# navigation query has no usable next point, steer directly toward the
	# bounded target instead of leaving the animal permanently stationary.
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
	var facing := Vector3(direction.x, 0.0, direction.z)
	if facing.length_squared() > 0.001:
		var target_basis := Basis.looking_at(facing, Vector3.UP)
		global_basis = global_basis.slerp(target_basis, clampf(5.0 * delta, 0.0, 1.0))


func _configure_lod_ranges() -> void:
	for node in $Model.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		geometry.visibility_range_end = 45.0
	for node in $LOD1.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		geometry.visibility_range_begin = 45.0
		geometry.visibility_range_end = 0.0


func _play_animation(animation_name: String) -> void:
	for player in [animation_player, lod_animation_player]:
		if player != null and player.has_animation(animation_name):
			if player.current_animation != animation_name:
				player.play(animation_name)

extends CharacterBody3D
class_name CivilianNPC

signal dialogue_started(npc_name: String, dialogue_line: String)

@export var display_name: String = "Kalo Resident"
@export var walk_speed: float = 1.15
@export var wander_radius: float = 9.0
@export var wander_enabled: bool = true
@export var is_hostile: bool = false
@export var dialogue_lines: PackedStringArray = PackedStringArray([
	"Morning. Roads have been tense lately.",
	"The market is busy today. Keep your eyes open.",
	"People here just want the city to be safe again."
])

var _home_position := Vector3.ZERO
var _wander_target := Vector3.ZERO
var _wait_time := 0.0
var _dialogue_index := 0
var _speech_time := 0.0
var _speech_label: Label3D
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("civilian_npcs")
	_home_position = global_position
	_rng.randomize()
	_pick_wander_target()
	_speech_label = Label3D.new()
	_speech_label.name = "DialogueBubble"
	_speech_label.position = Vector3(0.0, 2.25, 0.0)
	_speech_label.font_size = 32
	_speech_label.pixel_size = 0.012
	_speech_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_speech_label.outline_size = 8
	_speech_label.modulate = Color(1.0, 0.94, 0.78)
	_speech_label.visible = false
	add_child(_speech_label)

func _physics_process(delta: float) -> void:
	if _speech_time > 0.0:
		_speech_time = maxf(0.0, _speech_time - delta)
		if _speech_time <= 0.0 and is_instance_valid(_speech_label):
			_speech_label.visible = false
	if not wander_enabled:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * delta * 3.0)
		move_and_slide()
		return
	if _wait_time > 0.0:
		_wait_time = maxf(0.0, _wait_time - delta)
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * delta * 3.0)
	else:
		var flat_direction := _wander_target - global_position
		flat_direction.y = 0.0
		if flat_direction.length() < 0.8:
			_wait_time = _rng.randf_range(1.5, 4.5)
			_pick_wander_target()
		else:
			flat_direction = flat_direction.normalized()
			velocity.x = flat_direction.x * walk_speed
			velocity.z = flat_direction.z * walk_speed
			if flat_direction.length_squared() > 0.0:
				look_at(global_position + flat_direction, Vector3.UP)
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= 9.8 * delta
	move_and_slide()

func interact() -> String:
	if dialogue_lines.is_empty():
		return "..."
	var line := dialogue_lines[_dialogue_index % dialogue_lines.size()]
	_dialogue_index += 1
	if is_instance_valid(_speech_label):
		_speech_label.text = line
		_speech_label.visible = true
		_speech_time = 4.5
	dialogue_started.emit(display_name, line)
	return line

func _pick_wander_target() -> void:
	var angle := _rng.randf_range(0.0, TAU)
	var distance := _rng.randf_range(2.0, maxf(2.0, wander_radius))
	_wander_target = _home_position + Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)



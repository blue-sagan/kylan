extends Node
class_name WeaponController

signal ammo_changed(current: int, reserve: int)
signal weapon_fired
signal target_hit(target: Node, damage: float)
signal reload_started
signal reload_finished

@export_range(1, 60, 1) var magazine_capacity: int = 12
@export_range(0, 300, 1) var starting_reserve_ammo: int = 48
@export_range(1.0, 100.0, 1.0) var damage: float = 25.0
@export_range(0.05, 2.0, 0.01) var fire_interval: float = 0.22
@export_range(0.25, 5.0, 0.05) var reload_duration: float = 1.25
@export_range(10.0, 500.0, 5.0) var range_metres: float = 150.0

var ammo_in_mag: int = 0
var reserve_ammo: int = 0
var is_reloading: bool = false
var _cooldown_remaining: float = 0.0
var _reload_remaining: float = 0.0
var _player: CharacterBody3D
var _camera: Camera3D
var _weapon_view: Node3D

func _ready() -> void:
	_player = get_parent() as CharacterBody3D
	if _player != null:
		_camera = _player.get_node_or_null("Head/Camera3D") as Camera3D
	if _camera != null:
		var view_script := load("res://scripts/first_person_weapon_view.gd") as Script
		if view_script != null:
			_weapon_view = Node3D.new()
			_weapon_view.name = "FirstPersonWeaponView"
			_weapon_view.set_script(view_script)
			_camera.add_child(_weapon_view)
			weapon_fired.connect(Callable(_weapon_view, "play_muzzle_flash"))
		else:
			push_error("First-person weapon view script could not be loaded.")
	ammo_in_mag = magazine_capacity
	reserve_ammo = starting_reserve_ammo
	_ensure_input_actions()
	ammo_changed.emit(ammo_in_mag, reserve_ammo)

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	var safe_delta := maxf(delta, 0.0)
	_cooldown_remaining = maxf(0.0, _cooldown_remaining - safe_delta)
	if not is_reloading:
		return
	_reload_remaining -= safe_delta
	if _reload_remaining <= 0.0:
		_finish_reload()

func fire_at(target: Node = null) -> bool:
	if is_reloading or _cooldown_remaining > 0.0 or ammo_in_mag <= 0:
		return false
	ammo_in_mag -= 1
	_cooldown_remaining = fire_interval
	weapon_fired.emit()
	if is_instance_valid(target) and target.has_method("apply_damage"):
		target.call("apply_damage", damage)
		target_hit.emit(target, damage)
	ammo_changed.emit(ammo_in_mag, reserve_ammo)
	return true

func fire_from_camera() -> bool:
	if _camera == null:
		return fire_at()
	var space_state := _camera.get_world_3d().direct_space_state
	var origin := _camera.global_position
	var endpoint := origin + (-_camera.global_transform.basis.z * range_metres)
	var query := PhysicsRayQueryParameters3D.create(origin, endpoint)
	if _player != null:
		query.exclude = [_player.get_rid()]
	var hit := space_state.intersect_ray(query)
	var target := hit.get("collider") as Node if not hit.is_empty() else null
	return fire_at(target)

func restore_ammo(magazine: int, reserve: int) -> void:
	ammo_in_mag = clampi(magazine, 0, magazine_capacity)
	reserve_ammo = clampi(reserve, 0, starting_reserve_ammo)
	is_reloading = false
	_reload_remaining = 0.0
	_cooldown_remaining = 0.0
	ammo_changed.emit(ammo_in_mag, reserve_ammo)


func start_reload() -> bool:
	if is_reloading or ammo_in_mag >= magazine_capacity or reserve_ammo <= 0:
		return false
	is_reloading = true
	_reload_remaining = reload_duration
	reload_started.emit()
	return true

func _finish_reload() -> void:
	var required := magazine_capacity - ammo_in_mag
	var transferred := mini(required, reserve_ammo)
	ammo_in_mag += transferred
	reserve_ammo -= transferred
	is_reloading = false
	_reload_remaining = 0.0
	ammo_changed.emit(ammo_in_mag, reserve_ammo)
	reload_finished.emit()

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event.is_action_pressed("fire"):
		fire_from_camera()
	elif event.is_action_pressed("reload"):
		start_reload()

func _ensure_input_actions() -> void:
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire", 0.18)
	var has_mouse := false
	var has_trigger := false
	for existing in InputMap.action_get_events("fire"):
		if existing is InputEventMouseButton and existing.button_index == MOUSE_BUTTON_LEFT:
			has_mouse = true
		elif existing is InputEventJoypadMotion and existing.axis == JOY_AXIS_TRIGGER_RIGHT:
			has_trigger = true
	if not has_mouse:
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("fire", mouse_event)
	if not has_trigger:
		var trigger_event := InputEventJoypadMotion.new()
		trigger_event.axis = JOY_AXIS_TRIGGER_RIGHT
		trigger_event.axis_value = 1.0
		InputMap.action_add_event("fire", trigger_event)
	if not InputMap.has_action("reload"):
		InputMap.add_action("reload")
	var has_key := false
	var has_button := false
	for existing in InputMap.action_get_events("reload"):
		if existing is InputEventKey and existing.physical_keycode == KEY_R:
			has_key = true
		elif existing is InputEventJoypadButton and existing.button_index == JOY_BUTTON_X:
			has_button = true
	if not has_key:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = KEY_R
		InputMap.action_add_event("reload", key_event)
	if not has_button:
		var button_event := InputEventJoypadButton.new()
		button_event.button_index = JOY_BUTTON_X
		InputMap.action_add_event("reload", button_event)

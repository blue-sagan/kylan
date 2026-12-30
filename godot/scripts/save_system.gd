extends Node
class_name KylanSaveSystem

signal save_result(success: bool, message: String)

const SAVE_VERSION := 4
const DEFAULT_SAVE_PATH := "user://kylan_savegame.json"

var _player: Node3D
var _weapon: Node
var _enemy: Node
var _mission: Node
var _day_night: Node
var _weather: Node
var _campaign_progression: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func configure(
	player: Node3D,
	weapon: Node,
	enemy: Node,
	mission: Node,
	day_night: Node = null,
	weather: Node = null,
	campaign_progression: Node = null
) -> void:
	_player = player
	_weapon = weapon
	_enemy = enemy
	_mission = mission
	_day_night = day_night
	_weather = weather
	_campaign_progression = campaign_progression


func save_game() -> bool:
	return save_to_path(DEFAULT_SAVE_PATH)


func load_game() -> bool:
	return load_from_path(DEFAULT_SAVE_PATH)


func save_to_path(path: String) -> bool:
	if not _references_are_valid():
		return _fail("Save unavailable: game systems are not ready.")

	var payload := {
		"version": SAVE_VERSION,
		"player_position": [_player.global_position.x, _player.global_position.y, _player.global_position.z],
		"player_rotation_y": _player.rotation.y,
		"player_health": float(_player.call("get_health")),
		"ammo_in_mag": int(_weapon.get("ammo_in_mag")),
		"reserve_ammo": int(_weapon.get("reserve_ammo")),
		"enemy_health": float(_enemy.get("current_health")),
		"mission_state": str(_mission.get("mission_state"))
	}
	if is_instance_valid(_day_night) and _day_night.has_method("get_time_of_day"):
		payload["time_of_day_hours"] = float(_day_night.call("get_time_of_day"))
	elif is_instance_valid(_day_night):
		payload["time_of_day_hours"] = float(_day_night.get("time_of_day_hours"))
	if is_instance_valid(_weather) and _weather.has_method("get_weather_state"):
		payload["weather_state"] = str(_weather.call("get_weather_state"))
	if is_instance_valid(_campaign_progression) and _campaign_progression.has_method("to_dictionary"):
		payload["campaign_progression"] = _campaign_progression.call("to_dictionary")
	var vehicle := _get_drivable_vehicle()
	if vehicle != null:
		payload["vehicle_state"] = {
			"position": [vehicle.global_position.x, vehicle.global_position.y, vehicle.global_position.z],
			"rotation": [vehicle.global_rotation.x, vehicle.global_rotation.y, vehicle.global_rotation.z],
			"linear_velocity": [vehicle.linear_velocity.x, vehicle.linear_velocity.y, vehicle.linear_velocity.z],
			"angular_velocity": [vehicle.angular_velocity.x, vehicle.angular_velocity.y, vehicle.angular_velocity.z],
			"headlights_enabled": bool(vehicle.call("get_headlights_enabled")) if vehicle.has_method("get_headlights_enabled") else false,
			"vehicle_health": float(vehicle.call("get_vehicle_health")) if vehicle.has_method("get_vehicle_health") else 100.0,
			"player_is_driver": vehicle.get("driver") == _player,
		}
	var temporary_path := path + ".tmp"
	var backup_path := path + ".bak"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return _fail("Save failed: could not open the temporary save file.")
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
		return _fail("Save failed while writing the temporary save file.")

	var absolute_path := ProjectSettings.globalize_path(path)
	var absolute_temporary := ProjectSettings.globalize_path(temporary_path)
	var absolute_backup := ProjectSettings.globalize_path(backup_path)
	if FileAccess.file_exists(backup_path):
		var remove_backup_error := DirAccess.remove_absolute(absolute_backup)
		if remove_backup_error != OK:
			DirAccess.remove_absolute(absolute_temporary)
			return _fail("Save failed: could not clear an old backup.")
	var moved_original := false
	if FileAccess.file_exists(path):
		var backup_error := DirAccess.rename_absolute(absolute_path, absolute_backup)
		if backup_error != OK:
			DirAccess.remove_absolute(absolute_temporary)
			return _fail("Save failed: could not protect the previous save.")
		moved_original = true
	var commit_error := DirAccess.rename_absolute(absolute_temporary, absolute_path)
	if commit_error != OK:
		if moved_original:
			DirAccess.rename_absolute(absolute_backup, absolute_path)
		DirAccess.remove_absolute(absolute_temporary)
		return _fail("Save failed: could not replace the previous save.")
	if moved_original and FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(absolute_backup)
	save_result.emit(true, "Game saved.")
	return true


func load_from_path(path: String) -> bool:
	if not _references_are_valid():
		return _fail("Load unavailable: game systems are not ready.")
	if not FileAccess.file_exists(path) and FileAccess.file_exists(path + ".bak"):
		var recovery_error := DirAccess.rename_absolute(
			ProjectSettings.globalize_path(path + ".bak"),
			ProjectSettings.globalize_path(path)
		)
		if recovery_error != OK:
			return _fail("Load failed: could not recover the previous save.")
	if not FileAccess.file_exists(path):
		return _fail("No save file found.")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _fail("Load failed: could not open the save file.")
	var parser := JSON.new()
	var parse_result := parser.parse(file.get_as_text())
	file.close()
	if parse_result != OK:
		return _fail("Load failed: save data is invalid.")
	var parsed: Variant = parser.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return _fail("Load failed: save data is invalid.")
	var payload: Dictionary = parsed
	var save_version := int(payload.get("version", -1))
	if save_version < 1 or save_version > SAVE_VERSION:
		return _fail("Load failed: unsupported save version.")

	var position_data: Variant = payload.get("player_position", null)
	if typeof(position_data) != TYPE_ARRAY or position_data.size() != 3:
		return _fail("Load failed: player position is invalid.")
	if not _is_number(position_data[0]) or not _is_number(position_data[1]) or not _is_number(position_data[2]):
		return _fail("Load failed: player position contains non-numeric values.")
	if not _is_number(payload.get("player_health")) or not _is_number(payload.get("player_rotation_y")) or not _is_number(payload.get("enemy_health")):
		return _fail("Load failed: saved actor state contains non-numeric values.")
	if not _is_number(payload.get("ammo_in_mag")) or not _is_number(payload.get("reserve_ammo")):
		return _fail("Load failed: ammunition values are invalid.")
	var px := float(position_data[0])
	var py := float(position_data[1])
	var pz := float(position_data[2])
	var health := float(payload.get("player_health"))
	var rotation_y := float(payload.get("player_rotation_y"))
	var enemy_health := float(payload.get("enemy_health"))
	var ammo_value := float(payload.get("ammo_in_mag"))
	var reserve_value := float(payload.get("reserve_ammo"))
	if not is_finite(ammo_value) or not is_finite(reserve_value) or ammo_value != floorf(ammo_value) or reserve_value != floorf(reserve_value):
		return _fail("Load failed: ammunition values must be whole numbers.")
	var ammo := roundi(ammo_value)
	var reserve := roundi(reserve_value)
	var mission_value: Variant = payload.get("mission_state")
	if typeof(mission_value) != TYPE_STRING:
		return _fail("Load failed: mission state is invalid.")
	var mission_state := str(mission_value)
	var has_time_of_day := payload.has("time_of_day_hours")
	var has_weather_state := payload.has("weather_state")
	var saved_time_of_day := 0.0
	var saved_weather_state := ""
	if save_version >= 2:
		if has_time_of_day:
			if not _is_number(payload["time_of_day_hours"]):
				return _fail("Load failed: time of day is invalid.")
			saved_time_of_day = float(payload["time_of_day_hours"])
			if not is_finite(saved_time_of_day) or saved_time_of_day < 0.0 or saved_time_of_day >= 24.0:
				return _fail("Load failed: time of day is outside valid bounds.")
			if not is_instance_valid(_day_night) or not _day_night.has_method("set_time_of_day"):
				return _fail("Load failed: this save contains day/night state but the day/night system is unavailable.")
		if has_weather_state:
			if typeof(payload["weather_state"]) != TYPE_STRING:
				return _fail("Load failed: weather state is invalid.")
			saved_weather_state = str(payload["weather_state"])
			if not ["clear", "cloudy", "rain", "storm"].has(saved_weather_state):
				return _fail("Load failed: saved weather state is unsupported.")
			if not is_instance_valid(_weather) or not _weather.has_method("set_weather"):
				return _fail("Load failed: this save contains weather state but the weather system is unavailable.")
	var has_campaign_progression := payload.has("campaign_progression")
	var saved_campaign_progression: Dictionary = {}
	if save_version >= 3 and has_campaign_progression:
		if typeof(payload["campaign_progression"]) != TYPE_DICTIONARY:
			return _fail("Load failed: campaign progression data is invalid.")
		saved_campaign_progression = payload["campaign_progression"]
		if not is_instance_valid(_campaign_progression) or not _campaign_progression.has_method("validate_dictionary") or not bool(_campaign_progression.call("validate_dictionary", saved_campaign_progression)):
			return _fail("Load failed: campaign progression data failed validation.")
	var has_vehicle_state := payload.has("vehicle_state")
	var saved_vehicle_position := Vector3.ZERO
	var saved_vehicle_rotation := Vector3.ZERO
	var saved_vehicle_linear_velocity := Vector3.ZERO
	var saved_vehicle_angular_velocity := Vector3.ZERO
	var saved_vehicle_headlights := false
	var saved_vehicle_health := 100.0
	var saved_player_is_driver := false
	var vehicle: VehicleBody3D
	if save_version >= 3 and has_vehicle_state:
		if typeof(payload["vehicle_state"]) != TYPE_DICTIONARY:
			return _fail("Load failed: vehicle state is invalid.")
		var vehicle_data: Dictionary = payload["vehicle_state"]
		for vector_key in ["position", "rotation", "linear_velocity", "angular_velocity"]:
			if not _is_valid_vector3_array(vehicle_data.get(vector_key, null), 20000.0 if vector_key == "position" else 100.0):
				return _fail("Load failed: vehicle " + vector_key + " values are invalid.")
		if typeof(vehicle_data.get("headlights_enabled", null)) != TYPE_BOOL or typeof(vehicle_data.get("player_is_driver", null)) != TYPE_BOOL:
			return _fail("Load failed: vehicle accessory/driver state is invalid.")
		if save_version >= 4:
			if not _is_number(vehicle_data.get("vehicle_health", null)):
				return _fail("Load failed: vehicle durability is invalid.")
			saved_vehicle_health = float(vehicle_data["vehicle_health"])
			if not is_finite(saved_vehicle_health) or saved_vehicle_health < 0.0 or saved_vehicle_health > 100.0:
				return _fail("Load failed: vehicle durability is outside valid bounds.")
		else:
			# Version-three vehicle snapshots predate durability; migrate to a healthy vehicle.
			saved_vehicle_health = 100.0
		saved_vehicle_position = Vector3(vehicle_data["position"][0], vehicle_data["position"][1], vehicle_data["position"][2])
		saved_vehicle_rotation = Vector3(vehicle_data["rotation"][0], vehicle_data["rotation"][1], vehicle_data["rotation"][2])
		saved_vehicle_linear_velocity = Vector3(vehicle_data["linear_velocity"][0], vehicle_data["linear_velocity"][1], vehicle_data["linear_velocity"][2])
		saved_vehicle_angular_velocity = Vector3(vehicle_data["angular_velocity"][0], vehicle_data["angular_velocity"][1], vehicle_data["angular_velocity"][2])
		saved_vehicle_headlights = bool(vehicle_data["headlights_enabled"])
		saved_player_is_driver = bool(vehicle_data["player_is_driver"])
		vehicle = _get_drivable_vehicle()
		if vehicle == null or not vehicle.has_method("set_headlights_enabled") or not vehicle.has_method("restore_vehicle_state"):
			return _fail("Load failed: saved vehicle state exists but the drivable vehicle is unavailable.")
	var maximum_health := float(_player.call("get_max_health"))
	var maximum_enemy_health := float(_enemy.get("max_health"))
	var maximum_magazine := int(_weapon.get("magazine_capacity"))
	var maximum_reserve := int(_weapon.get("starting_reserve_ammo"))
	if not is_finite(px) or not is_finite(py) or not is_finite(pz):
		return _fail("Load failed: position contains invalid numbers.")
	if not is_finite(health) or health < 0.0 or health > maximum_health:
		return _fail("Load failed: player health is outside valid bounds.")
	if not is_finite(rotation_y) or not is_finite(enemy_health) or enemy_health < 0.0 or enemy_health > maximum_enemy_health:
		return _fail("Load failed: hostile health is outside valid bounds.")
	if ammo < 0 or ammo > maximum_magazine or reserve < 0 or reserve > maximum_reserve:
		return _fail("Load failed: ammunition values are invalid.")
	if mission_state != "active" and mission_state != "completed":
		return _fail("Load failed: mission state is invalid.")

	_player.global_position = Vector3(px, py, pz)
	_player.rotation.y = rotation_y
	_player.call("heal", maximum_health)
	if health < maximum_health:
		_player.call("apply_damage", maximum_health - health)
	_weapon.call("restore_ammo", ammo, reserve)
	_enemy.call("restore_health", enemy_health)
	_mission.call("restore_saved_state", mission_state)
	if save_version >= 2:
		if has_time_of_day:
			_day_night.call("set_time_of_day", saved_time_of_day)
		if has_weather_state:
			_weather.call("set_weather", saved_weather_state)
	if save_version >= 3 and has_campaign_progression:
		_campaign_progression.call("from_dictionary", saved_campaign_progression)
	if save_version >= 3 and has_vehicle_state:
		vehicle.global_position = saved_vehicle_position
		vehicle.global_rotation = saved_vehicle_rotation
		vehicle.linear_velocity = saved_vehicle_linear_velocity
		vehicle.angular_velocity = saved_vehicle_angular_velocity
		vehicle.call("restore_vehicle_state", saved_vehicle_health, saved_vehicle_headlights)
		var current_driver: Node = vehicle.get("driver")
		if saved_player_is_driver and current_driver != _player:
			if is_instance_valid(current_driver) and vehicle.has_method("exit_vehicle"):
				vehicle.call("exit_vehicle")
			if vehicle.has_method("interact_with_player"):
				vehicle.call("interact_with_player", _player)
		elif not saved_player_is_driver and current_driver == _player and vehicle.has_method("exit_vehicle"):
			vehicle.call("exit_vehicle")
	save_result.emit(true, "Game loaded.")
	return true


func _get_drivable_vehicle() -> VehicleBody3D:
	if not is_inside_tree():
		return null
	var candidate := get_tree().get_first_node_in_group("drivable_vehicles")
	return candidate as VehicleBody3D if candidate is VehicleBody3D else null


func _is_valid_vector3_array(value: Variant, maximum_absolute_value: float) -> bool:
	if typeof(value) != TYPE_ARRAY or value.size() != 3:
		return false
	for component in value:
		if not _is_number(component):
			return false
		var numeric := float(component)
		if not is_finite(numeric) or absf(numeric) > maximum_absolute_value:
			return false
	return true


func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


func _references_are_valid() -> bool:
	return (
		is_instance_valid(_player)
		and is_instance_valid(_weapon)
		and is_instance_valid(_enemy)
		and is_instance_valid(_mission)
		and _player.has_method("get_health")
		and _player.has_method("get_max_health")
		and _weapon.has_method("restore_ammo")
		and _enemy.has_method("restore_health")
		and _mission.has_method("restore_saved_state")
	)


func _fail(message: String) -> bool:
	push_warning(message)
	save_result.emit(false, message)
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F5:
		save_game()
	elif event.keycode == KEY_F9:
		load_game()

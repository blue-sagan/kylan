extends Node
class_name KylanDayNightCycle

@export_range(60.0, 7200.0, 30.0) var day_length_seconds: float = 1800.0
@export_range(0.0, 23.99, 0.25) var time_of_day_hours: float = 8.0

var is_golden_hour: bool = false
var _daylight_level: float = 0.0
var _sun: DirectionalLight3D
var _world_environment: WorldEnvironment
var _environment: Environment
var _sky_material: ProceduralSkyMaterial


func configure(
	sun: DirectionalLight3D,
	world_environment: WorldEnvironment,
	starting_hour: float = 8.0,
	day_length: float = 1800.0
) -> void:
	_sun = sun
	_world_environment = world_environment
	_environment = world_environment.environment if is_instance_valid(world_environment) else null
	if _environment != null and _environment.sky != null:
		_sky_material = _environment.sky.sky_material as ProceduralSkyMaterial
	time_of_day_hours = fposmod(starting_hour, 24.0)
	day_length_seconds = maxf(60.0, day_length)
	_apply_lighting()


func set_time_of_day(hour: float) -> void:
	time_of_day_hours = fposmod(hour, 24.0)
	_apply_lighting()


func advance_time(delta_seconds: float) -> void:
	if not is_finite(delta_seconds) or delta_seconds <= 0.0:
		return
	time_of_day_hours = fposmod(time_of_day_hours + (delta_seconds / day_length_seconds) * 24.0, 24.0)
	_apply_lighting()


func get_daylight_level() -> float:
	return _daylight_level


func _process(delta: float) -> void:
	advance_time(delta)


func _apply_lighting() -> void:
	if not is_instance_valid(_sun) or not is_instance_valid(_environment):
		return
	var solar_angle := (time_of_day_hours - 6.0) * PI / 12.0
	_daylight_level = clampf(sin(solar_angle), 0.0, 1.0)
	var sunrise_strength := 1.0 - clampf(abs(time_of_day_hours - 6.5) / 1.5, 0.0, 1.0)
	var sunset_strength := 1.0 - clampf(abs(time_of_day_hours - 17.5) / 1.5, 0.0, 1.0)
	var golden_strength := maxf(sunrise_strength, sunset_strength) * _daylight_level
	is_golden_hour = golden_strength > 0.05
	_sun.rotation_degrees = Vector3(-sin(solar_angle) * 65.0, -32.0, 0.0)
	_sun.light_energy = 1.2 * _daylight_level
	_sun.shadow_enabled = _daylight_level > 0.08
	var neutral_sun := Color(1.0, 0.96, 0.88)
	var golden_sun := Color(1.0, 0.62, 0.34)
	_sun.light_color = neutral_sun.lerp(golden_sun, golden_strength * 0.82)
	_sun.shadow_opacity = 0.82
	var day_ambient := Color(0.50, 0.60, 0.70)
	var night_ambient := Color(0.075, 0.10, 0.19)
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = night_ambient.lerp(day_ambient, _daylight_level)
	_environment.ambient_light_energy = lerpf(0.16, 0.62, _daylight_level)
	if _sky_material != null:
		var night_top := Color(0.012, 0.025, 0.085)
		var day_top := Color(0.20, 0.43, 0.70)
		var night_horizon := Color(0.055, 0.075, 0.15)
		var day_horizon := Color(0.68, 0.74, 0.78)
		var golden_horizon := Color(0.93, 0.50, 0.28)
		_sky_material.sky_top_color = night_top.lerp(day_top, _daylight_level)
		_sky_material.sky_horizon_color = night_horizon.lerp(day_horizon, _daylight_level).lerp(golden_horizon, golden_strength * 0.72)
		_sky_material.ground_bottom_color = night_top.lerp(Color(0.16, 0.20, 0.18), _daylight_level)
		_sky_material.ground_horizon_color = night_horizon.lerp(Color(0.48, 0.52, 0.47), _daylight_level)

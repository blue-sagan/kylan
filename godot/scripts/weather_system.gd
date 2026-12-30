extends Node3D
class_name KylanWeatherSystem

const WEATHER_STATES := ["clear", "cloudy", "rain", "storm"]

@export_range(0.0, 1.0, 0.05) var quality: float = 0.5
@export var rain_particle_cap: int = 360
@export var storm_particle_cap: int = 520

var weather_state: StringName = &"clear"
var wind_direction := Vector3(1.0, 0.0, 0.2)
var wind_strength := 0.0

var _player: Node3D
var _world_environment: WorldEnvironment
var _environment: Environment
var _rain: CPUParticles3D
var _lightning: OmniLight3D
var _rng := RandomNumberGenerator.new()
var _lightning_wait := 0.0
var _lightning_flash_time := 0.0
var _base_fog_density := 0.0015
var _base_sky_top := Color(0.2, 0.43, 0.73)
var _base_sky_horizon := Color(0.72, 0.78, 0.83)
var _base_ground_bottom := Color(0.16, 0.20, 0.18)
var _base_ground_horizon := Color(0.48, 0.52, 0.47)


func configure(player: Node3D, world_environment: WorldEnvironment, quality_value: float = 0.5, seed_value: int = 20261229) -> void:
	_player = player
	_world_environment = world_environment
	_environment = world_environment.environment if is_instance_valid(world_environment) else null
	quality = clampf(quality_value, 0.0, 1.0)
	_rng.seed = seed_value
	if _environment != null:
		_base_fog_density = _environment.fog_density if _environment.fog_enabled else 0.0015
		if _environment.sky != null:
			var source_sky := _environment.sky.sky_material as ProceduralSkyMaterial
			if source_sky != null:
				_base_sky_top = source_sky.sky_top_color
				_base_sky_horizon = source_sky.sky_horizon_color
				_base_ground_bottom = source_sky.ground_bottom_color
				_base_ground_horizon = source_sky.ground_horizon_color
	_ensure_effect_nodes()
	set_weather("clear")


func _ensure_effect_nodes() -> void:
	if _rain == null:
		_rain = CPUParticles3D.new()
		_rain.name = "RainParticles"
		_rain.emitting = false
		_rain.one_shot = false
		_rain.local_coords = true
		_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_rain.emission_box_extents = Vector3(34.0, 10.0, 34.0)
		_rain.direction = Vector3(0.0, -1.0, 0.0)
		_rain.spread = 5.0
		_rain.gravity = Vector3(0.0, -1.0, 0.0)
		_rain.initial_velocity_min = 17.0
		_rain.initial_velocity_max = 24.0
		_rain.lifetime = 1.8
		_rain.explosiveness = 0.0
		_rain.randomness = 0.1
		var streak := BoxMesh.new()
		streak.size = Vector3(0.018, 0.42, 0.018)
		_rain.mesh = streak
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.63, 0.76, 0.9, 0.62)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		streak.material = material
		add_child(_rain)
	if _lightning == null:
		_lightning = OmniLight3D.new()
		_lightning.name = "LightningFlash"
		_lightning.light_color = Color(0.72, 0.82, 1.0)
		_lightning.light_energy = 7.0
		_lightning.omni_range = 85.0
		_lightning.shadow_enabled = false
		_lightning.visible = false
		add_child(_lightning)


func set_quality(value: float) -> void:
	quality = clampf(value, 0.0, 1.0)
	_apply_weather_state()


func set_weather(state: String) -> bool:
	if not WEATHER_STATES.has(state):
		push_warning("Weather state rejected: " + state)
		return false
	weather_state = StringName(state)
	_lightning_flash_time = 0.0
	_lightning_wait = _rng.randf_range(5.0, 14.0)
	if is_instance_valid(_lightning):
		_lightning.visible = false
	_apply_weather_state()
	return true


func get_weather_state() -> StringName:
	return weather_state


func get_weather_quality_cap() -> int:
	if quality <= 0.1:
		return 40
	var baseline := rain_particle_cap if weather_state != &"storm" else storm_particle_cap
	return maxi(40, roundi(lerpf(40.0, float(baseline), quality)))


func _apply_weather_state() -> void:
	if not is_instance_valid(_rain):
		return
	var rain_amount := 0
	match weather_state:
		&"clear":
			wind_strength = 0.5
			rain_amount = 0
			_apply_atmosphere(0.0)
		&"cloudy":
			wind_strength = 2.2
			rain_amount = 0
			_apply_atmosphere(0.45)
		&"rain":
			wind_strength = 5.0
			rain_amount = get_weather_quality_cap()
			_apply_atmosphere(0.78)
		&"storm":
			wind_strength = 11.0
			rain_amount = get_weather_quality_cap()
			_apply_atmosphere(1.0)
	_rain.amount = maxi(1, rain_amount)
	_rain.emitting = rain_amount > 0
	_rain.direction = Vector3(wind_direction.x * 0.14, -1.0, wind_direction.z * 0.14).normalized()
	_rain.initial_velocity_min = 17.0 + wind_strength * 0.35
	_rain.initial_velocity_max = 24.0 + wind_strength * 0.5
	_rain.rotation_degrees = Vector3(0.0, rad_to_deg(_rng.randf_range(-0.04, 0.04)), 0.0)


func _apply_atmosphere(intensity: float) -> void:
	if not is_instance_valid(_environment):
		return
	_environment.fog_enabled = intensity > 0.05
	_environment.fog_density = _base_fog_density + intensity * 0.0022
	_environment.fog_light_color = Color(0.48, 0.56, 0.64).lerp(Color(0.31, 0.38, 0.46), intensity)
	_environment.fog_sky_affect = lerpf(0.08, 0.18, intensity)
	if _environment.sky != null:
		var sky_material := _environment.sky.sky_material as ProceduralSkyMaterial
		if sky_material != null:
			var cloud_tint := Color(0.2, 0.24, 0.3).lerp(Color(0.52, 0.58, 0.64), 1.0 - intensity)
			sky_material.sky_top_color = _base_sky_top.lerp(cloud_tint, intensity * 0.25)
			sky_material.sky_horizon_color = _base_sky_horizon.lerp(cloud_tint, intensity * 0.35)
			sky_material.ground_bottom_color = _base_ground_bottom.lerp(cloud_tint.darkened(0.25), intensity * 0.25)
			sky_material.ground_horizon_color = _base_ground_horizon.lerp(cloud_tint, intensity * 0.3)


func _process(delta: float) -> void:
	if is_instance_valid(_player):
		global_position = _player.global_position + Vector3(0.0, 18.0, 0.0)
	if weather_state != &"storm" or quality <= 0.0:
		return
	if _lightning_flash_time > 0.0:
		_lightning_flash_time = maxf(0.0, _lightning_flash_time - delta)
		if _lightning_flash_time <= 0.0:
			_lightning.visible = false
		return
	_lightning_wait -= delta
	if _lightning_wait <= 0.0:
		_lightning.position = Vector3(_rng.randf_range(-42.0, 42.0), -7.0, _rng.randf_range(-42.0, 42.0))
		_lightning.visible = true
		_lightning_flash_time = _rng.randf_range(0.06, 0.18)
		_lightning_wait = _rng.randf_range(5.0, 14.0)

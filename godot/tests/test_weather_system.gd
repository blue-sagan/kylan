extends SceneTree

func _initialize() -> void:
	var script := load("res://scripts/weather_system.gd")
	if script == null:
		push_error("FAIL: Weather system script is missing.")
		quit(1)
		return
	var weather: Node = script.new()
	var player := Node3D.new()
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky.sky_material = sky_material
	env.sky = sky
	environment.environment = env
	root.add_child(player)
	root.add_child(environment)
	root.add_child(weather)
	await process_frame
	if not weather.has_method("configure") or not weather.has_method("set_weather") or not weather.has_method("get_weather_state"):
		push_error("FAIL: Weather system must expose configure, set_weather and get_weather_state.")
		quit(1)
		return
	weather.call("configure", player, environment, 0.5, 20261229)
	var original_sky_top := sky_material.sky_top_color
	weather.call("set_weather", "clear")
	if str(weather.call("get_weather_state")) != "clear":
		push_error("FAIL: Clear weather state must apply.")
		quit(1)
		return
	if env.fog_enabled:
		push_error("FAIL: Clear daylight must keep ordinary fog disabled or visually clear.")
		quit(1)
		return
	weather.call("set_weather", "rain")
	var rain := weather.get_node_or_null("RainParticles") as CPUParticles3D
	if rain == null or not rain.emitting or rain.amount > 220:
		push_error("FAIL: Rain must emit a bounded CPU particle system at the selected quality.")
		quit(1)
		return
	player.global_position = Vector3(450.0, 0.0, 620.0)
	await process_frame
	if weather.global_position.distance_to(player.global_position + Vector3(0.0, 18.0, 0.0)) > 0.1:
		push_error("FAIL: Weather volume must follow the active player.")
		quit(1)
		return
	weather.call("set_weather", "storm")
	weather.call("set_weather", "clear")
	if not sky_material.sky_top_color.is_equal_approx(original_sky_top):
		push_error("FAIL: Repeated weather transitions must restore the base sky instead of accumulating tint changes.")
		quit(1)
		return
	weather.call("set_weather", "storm")
	var lightning := weather.get_node_or_null("LightningFlash") as OmniLight3D
	if lightning == null:
		push_error("FAIL: Storm must provide a pooled lightning light node.")
		quit(1)
		return
	weather.call("set_quality", 0.0)
	if rain.amount > 40:
		push_error("FAIL: Lowest weather quality must cap rain particles to 40.")
		quit(1)
		return
	weather.call("set_weather", "invalid")
	if str(weather.call("get_weather_state")) != "storm":
		push_error("FAIL: Invalid weather values must not overwrite the last valid state.")
		quit(1)
		return
	weather.queue_free()
	player.queue_free()
	environment.queue_free()
	print("WEATHER_SYSTEM_TESTS=PASS (states, rain particles, player following, storm lightning, quality cap, invalid-state rejection)")
	quit(0)




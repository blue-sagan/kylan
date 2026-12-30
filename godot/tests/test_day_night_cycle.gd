extends SceneTree

func _initialize() -> void:
	var script := load("res://scripts/day_night_cycle.gd")
	if script == null:
		push_error("FAIL: Day/night cycle script is missing.")
		quit(1)
		return
	var cycle: Node = script.new()
	var sun := DirectionalLight3D.new()
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky.sky_material = sky_material
	env.sky = sky
	environment.environment = env
	root.add_child(sun)
	root.add_child(environment)
	root.add_child(cycle)
	if not cycle.has_method("configure") or not cycle.has_method("set_time_of_day") or not cycle.has_method("advance_time"):
		push_error("FAIL: Day/night cycle must expose configure, set_time_of_day and advance_time APIs.")
		quit(1)
		return
	cycle.call("configure", sun, environment, 12.0, 1200.0)
	var noon_level := float(cycle.call("get_daylight_level"))
	if noon_level < 0.9 or sun.light_energy <= 0.5 or not sun.shadow_enabled:
		push_error("FAIL: Noon must produce strong sunlight and enabled daylight shadows.")
		quit(1)
		return
	cycle.call("set_time_of_day", 6.5)
	var golden := bool(cycle.get("is_golden_hour"))
	var sunrise_color := sun.light_color
	if not golden or sunrise_color.r <= sunrise_color.b:
		push_error("FAIL: Sunrise golden hour must produce a warm sunlight tint.")
		quit(1)
		return
	cycle.call("set_time_of_day", 0.0)
	var night_level := float(cycle.call("get_daylight_level"))
	if night_level > 0.02 or sun.light_energy > 0.05 or sun.shadow_enabled:
		push_error("FAIL: Night must reduce direct sunlight and disable its shadows.")
		quit(1)
		return
	cycle.call("set_time_of_day", 23.5)
	cycle.call("advance_time", 100.0)
	if float(cycle.get("time_of_day_hours")) < 0.0 or float(cycle.get("time_of_day_hours")) >= 24.0:
		push_error("FAIL: Day/night time progression must wrap within a 24-hour day.")
		quit(1)
		return
	cycle.free()
	sun.free()
	environment.free()
	print("DAY_NIGHT_CYCLE_TESTS=PASS (noon lighting, sunrise golden hour, night darkness, 24-hour wrap)")
	quit(0)

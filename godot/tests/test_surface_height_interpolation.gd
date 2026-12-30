extends SceneTree

func _initialize() -> void:
	var script := load("res://scripts/kivala_world_builder.gd")
	if script == null:
		push_error("FAIL: Kivala world builder missing.")
		quit(1)
		return
	var builder: Node = script.new()
	if not builder.has_method("_height_at_cell_offset"):
		push_error("FAIL: Terrain and vegetation need triangle-consistent cell height interpolation.")
		builder.free()
		quit(1)
		return
	if not builder.call("load_world_data"):
		push_error("FAIL: Kivala elevation data could not load.")
		builder.free()
		quit(1)
		return
	var row := 32
	var col := 47
	var h00 := float(builder.call("_height_at_grid", row, col))
	var h01 := float(builder.call("_height_at_grid", row, col + 1))
	var h10 := float(builder.call("_height_at_grid", row + 1, col))
	var h11 := float(builder.call("_height_at_grid", row + 1, col + 1))
	var samples := [
		[0.0, 0.0, h00],
		[1.0, 0.0, h01],
		[0.0, 1.0, h10],
		[1.0, 1.0, h11],
		[0.25, 0.25, h00 * 0.5 + h01 * 0.25 + h10 * 0.25],
		[0.75, 0.75, h01 * 0.25 + h10 * 0.25 + h11 * 0.5]
	]
	for sample in samples:
		var result := float(builder.call("_height_at_cell_offset", row, col, sample[0], sample[1]))
		if absf(result - sample[2]) > 0.01:
			push_error("FAIL: Cell height interpolation disagrees with the terrain's split-triangle surface. Expected=" + str(sample[2]) + " Actual=" + str(result))
			builder.free()
			quit(1)
			return
	builder.free()
	print("SURFACE_HEIGHT_INTERPOLATION_TESTS=PASS (four corners and two triangle interior regions)")
	quit(0)

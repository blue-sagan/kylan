extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	assert(packed != null)
	var world := packed.instantiate() as Node3D
	root.add_child(world)
	for _frame in range(5):
		await process_frame
	var landcover: Array = world.get("landcover")
	var candidates: Array[Dictionary] = []
	for row in range(1, 119):
		for col in range(1, 119):
			if str(landcover[row][col]) != "savanna":
				continue
			var map_x := (float(col) + 0.5) / 4.0
			var map_y := (float(row) + 0.5) / 4.0
			var distance_from_elephant := Vector2(map_x - 11.875, map_y - 8.125).length()
			if distance_from_elephant < 2.5:
				continue
			var center_height := float(world.call("_height_at_cell_offset", row, col, 0.5, 0.5))
			var min_h := center_height
			var max_h := center_height
			for ox in [-0.06, 0.06]:
				for oy in [-0.06, 0.06]:
					var h := float(world.call("_height_at_cell_offset", row, col, 0.5 + ox, 0.5 + oy))
					min_h = minf(min_h, h)
					max_h = maxf(max_h, h)
			if max_h - min_h <= 2.0:
				candidates.append({"x": map_x, "y": map_y, "height": center_height, "slope": max_h - min_h, "distance": distance_from_elephant})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["distance"]) < float(b["distance"]))
	for i in range(mini(15, candidates.size())):
		print("LION_SAVANNAH_CANDIDATE ", candidates[i])
	print("LION_SAVANNAH_CANDIDATES=", candidates.size())
	world.queue_free()
	await process_frame
	quit(0)

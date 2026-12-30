extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var world := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	for _frame in range(5): await process_frame
	var counts := {}
	var grid: Array = world.get("landcover")
	for row in range(grid.size()):
		for col in range(grid[row].size()):
			var key := str(grid[row][col])
			counts[key] = int(counts.get(key, 0)) + 1
	print("LANDCOVER_COUNTS=", counts)
	for key in counts.keys():
		if str(key).to_lower().contains("water") or str(key).to_lower().contains("river") or str(key).to_lower().contains("lake") or str(key).to_lower().contains("wet"):
			var printed := 0
			for row in range(1, 119):
				for col in range(1, 119):
					if str(grid[row][col]) != str(key): continue
					var x := (float(col)+0.5)/4.0
					var y := (float(row)+0.5)/4.0
					var h := float(world.call("_height_at_cell_offset",row,col,0.5,0.5))
					print("WATER_CANDIDATE",key,"MAP",x,y,"HEIGHT",h)
					printed += 1
					if printed >= 12: break
				if printed >= 12: break
	world.queue_free()
	await process_frame
	quit(0)

extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var world := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	for _frame in range(5): await process_frame
	var grid: Array = world.get("landcover")
	var candidates: Array[Dictionary] = []
	for row in range(2,118):
		for col in range(2,118):
			if str(grid[row][col]) != "wetland": continue
			var water_neighbors := 0
			for dy in range(-1,2):
				for dx in range(-1,2):
					if str(grid[row+dy][col+dx]) in ["lake","river"]: water_neighbors += 1
			if water_neighbors == 0: continue
			var x := (float(col)+0.5)/4.0
			var y := (float(row)+0.5)/4.0
			var h := float(world.call("_height_at_cell_offset",row,col,0.5,0.5))
			var lo := h; var hi := h
			for ox in [-0.04,0.04]:
				for oy in [-0.04,0.04]:
					var sample := float(world.call("_height_at_cell_offset",row,col,0.5+ox,0.5+oy))
					lo=minf(lo,sample); hi=maxf(hi,sample)
			if hi-lo <= 2.0:
				candidates.append({"x":x,"y":y,"height":h,"slope":hi-lo,"water_neighbors":water_neighbors})
	candidates.sort_custom(func(a:Dictionary,b:Dictionary)->bool: return float(a["slope"]) < float(b["slope"]))
	for i in range(mini(25,candidates.size())): print("HIPPO_CANDIDATE ",candidates[i])
	print("HIPPO_CANDIDATES=",candidates.size())
	world.queue_free(); await process_frame; quit(0)

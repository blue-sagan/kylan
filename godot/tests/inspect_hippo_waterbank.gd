extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var world := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	for _frame in range(5): await process_frame
	var grid: Array = world.get("landcover")
	for center in [Vector2(9.125,4.625),Vector2(17.375,3.875),Vector2(15.375,0.625)]:
		var col := floori(center.x*4.0)
		var row := floori(center.y*4.0)
		print("WATERBANK_CENTER",center,"CELL",row,col)
		for dy in range(-2,3):
			var labels := []
			for dx in range(-2,3):
				labels.append(str(grid[row+dy][col+dx]))
			print("  ",labels)
		var h := float(world.call("_height_at_cell_offset",row,col,0.5,0.5))
		print("  HEIGHT",h)
	world.queue_free()
	await process_frame
	quit(0)

extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var world := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	for _frame in range(5): await process_frame
	var grid: Array = world.get("landcover")
	var counts := {}
	for row in range(grid.size()):
		for col in range(grid[row].size()):
			var key := str(grid[row][col]); counts[key] = int(counts.get(key,0))+1
	print("LANDCOVER_COUNTS=",counts)
	for p in [Vector2(18.217,15.163),Vector2(18.2,15.146),Vector2(18.25,15.15),Vector2(18.25,15.2),Vector2(18.15,15.2),Vector2(18.3,15.1)]:
		var col := floori(p.x*4.0); var row := floori(p.y*4.0)
		var h := float(world.call("_height_at_cell_offset",row,col,p.x*4.0-float(col),p.y*4.0-float(row)))
		print("KALO_SAMPLE",p,"BIOME",grid[row][col],"HEIGHT",h)
	for biome in ["scrub","semi_arid","dry_scrub","desert","arid","savanna"]:
		var printed := 0
		for row in range(2,118):
			for col in range(2,118):
				if str(grid[row][col]) != biome: continue
				var x := (float(col)+0.5)/4.0; var y := (float(row)+0.5)/4.0
				var h := float(world.call("_height_at_cell_offset",row,col,0.5,0.5))
				var lo := h; var hi := h
				for ox in [-0.04,0.04]:
					for oy in [-0.04,0.04]:
						var sample := float(world.call("_height_at_cell_offset",row,col,0.5+ox,0.5+oy)); lo=minf(lo,sample); hi=maxf(hi,sample)
				if hi-lo <= 2.0:
					print("CAMEL_CANDIDATE",biome,"MAP",x,y,"HEIGHT",h,"SLOPE",hi-lo)
					printed += 1
					if printed >= 8: break
			if printed >= 8: break
	world.queue_free(); await process_frame; quit(0)

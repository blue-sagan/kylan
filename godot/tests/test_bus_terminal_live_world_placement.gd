extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main := load("res://scenes/main.tscn") as PackedScene
	assert(main != null,"Main world must load")
	var world := main.instantiate() as Node3D
	assert(world != null,"Main world must instantiate")
	root.add_child(world)
	var placement := world.get_node_or_null("BusTerminalPlacement")
	assert(placement != null,"Main world must include bus terminal placement")
	var terminal: Node3D
	for _frame in range(360):
		await process_frame
		terminal=placement.get_node_or_null("Kalo_RegionalBusTerminal") as Node3D
		if terminal != null:break
	assert(terminal != null,"Regional bus terminal must be placed in Kalo")
	assert(terminal.get_node_or_null("Visual/LOD0") != null,"Placed terminal needs LOD0")
	assert(terminal.get_node_or_null("Visual/LOD1") != null,"Placed terminal needs LOD1")
	assert(terminal.get_node_or_null("Collision") is StaticBody3D,"Placed terminal needs collision")
	var city := world.get_node_or_null("KaloCity")
	assert(city != null,"Kalo city must exist")
	var map_point := Vector2((terminal.global_position.x+15000.0)/1000.0,(15000.0-terminal.global_position.z)/1000.0)
	assert(bool(city.call("_is_inside_city",map_point)),"Terminal must be within Kalo city")
	for other_name in ["Kalo_CommunityHealthCentre","Kalo_CommunityPrimarySchool","Kalo_AgriculturalProduceDepot"]:
		for parent_name in ["HealthCentrePlacement","PrimarySchoolPlacement","ProduceDepotPlacement"]:
			var parent := world.get_node_or_null(parent_name)
			var other := parent.get_node_or_null(other_name) if parent != null else null
			if other is Node3D:
				assert(terminal.global_position.distance_to(other.global_position)>=65.0,"Terminal must maintain clearance from %s" % other_name)
	print("KIVALA_BUS_TERMINAL_LIVE_PLACEMENT=PASS map=%.3f,%.3f LOD0=%d LOD1=%d" % [map_point.x,map_point.y,_count_meshes(terminal.get_node("Visual/LOD0")),_count_meshes(terminal.get_node("Visual/LOD1"))])
	world.queue_free()
	await process_frame
	quit(0)

func _count_meshes(node: Node) -> int:
	var total := 1 if node is MeshInstance3D else 0
	for child in node.get_children():total += _count_meshes(child)
	return total

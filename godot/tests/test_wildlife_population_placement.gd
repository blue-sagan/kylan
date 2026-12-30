extends SceneTree

const EXPECTED := [
	{"node": "Kivala_Savannah_Giraffe_Lead", "map": Vector2(11.825, 8.125), "biome": "savanna", "scene": "res://scenes/assets/wildlife/african_giraffe_vinish.tscn"},
	{"node": "Kivala_Plains_Zebra_Lead", "map": Vector2(11.925, 8.125), "biome": "savanna", "scene": "res://scenes/assets/wildlife/plains_zebra_vinish.tscn"},
	{"node": "Kivala_African_Rhinoceros", "map": Vector2(11.875, 8.225), "biome": "savanna", "scene": "res://scenes/assets/wildlife/white_rhinoceros_vinish.tscn"},
	{"node": "Kivala_Wetland_Hippopotamus_Lead", "map": Vector2(18.375, 4.875), "biome": "wetland", "scene": "res://scenes/assets/wildlife/hippopotamus_vinish.tscn"},
	{"node": "Kivala_Dromedary_Camel_Lead", "map": Vector2(15.625, 7.625), "biome": "scrub", "group": "wildlife_animals", "scene": "res://scenes/assets/wildlife/dromedary_camel_vinish.tscn"},
	{"node": "Kalo_Domestic_Dog", "map": Vector2(18.18, 15.16), "biome": "urban", "group": "domestic_animals", "scene": "res://scenes/assets/wildlife/domestic_dog_vinish.tscn"},
	{"node": "Kalo_Domestic_Cat", "map": Vector2(18.25, 15.15), "biome": "urban", "group": "domestic_animals", "scene": "res://scenes/assets/wildlife/domestic_cat_vinish.tscn"}
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var world := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	assert(world != null, "Main world must instantiate")
	root.add_child(world)
	for _frame in range(5): await process_frame
	var placement := world.get_node_or_null("WildlifePlacement") as Node3D
	assert(placement != null, "Wildlife placement node must exist")
	var landcover: Array = world.get("landcover")
	for spec in EXPECTED:
		var animal := placement.get_node_or_null(spec["node"]) as CharacterBody3D
		assert(animal != null, "Missing live-world animal: " + spec["node"])
		var expected_group: String = str(spec.get("group", "wildlife_animals"))
		assert(animal.is_in_group(expected_group), "Animal must register in " + expected_group)
		assert(animal.is_in_group("world_stream_anchors"), "Animal must retain its remote terrain chunk")
		var map_position := Vector2((animal.global_position.x + 15000.0) / 1000.0, (15000.0 - animal.global_position.z) / 1000.0)
		assert(map_position.distance_to(spec["map"]) < 0.01, "Animal must use its validated biome anchor")
		var col := clampi(floori(map_position.x * 4.0), 0, 119)
		var row := clampi(floori(map_position.y * 4.0), 0, 119)
		assert(str(landcover[row][col]) == spec["biome"], "Animal must spawn in its native biome")
		if spec["biome"] == "wetland":
			var water_neighbors := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var neighbor := str(landcover[row + dy][col + dx])
					if neighbor == "lake" or neighbor == "river":
						water_neighbors += 1
			assert(water_neighbors > 0, "Hippo must spawn beside a river or lake cell")
		var expected_height := float(world.call("_height_at_cell_offset", row, col, map_position.x * 4.0 - float(col), map_position.y * 4.0 - float(row)))
		assert(absf(animal.global_position.y - expected_height) < 0.25, "Animal must align with sampled terrain height")
		var animation_player := animal.find_child("AnimationPlayer", true, false) as AnimationPlayer
		assert(animation_player != null and animation_player.has_animation("Idle") and animation_player.has_animation("Walk") and animation_player.has_animation("Run"), "Live-world animal must retain its locomotion animations")
		print("PASS: live-world placement ", spec["node"], " biome=", spec["biome"], " position=", map_position)

	var herd_pairs := [
		{"leader": "Kivala_Savannah_Giraffe_Lead", "follower": "Kivala_Savannah_Giraffe_Follower"},
		{"leader": "Kivala_Plains_Zebra_Lead", "follower": "Kivala_Plains_Zebra_01"},
		{"leader": "Kivala_Wetland_Hippopotamus_Lead", "follower": "Kivala_Wetland_Hippopotamus_Follower"},
		{"leader": "Kivala_Dromedary_Camel_Lead", "follower": "Kivala_Dromedary_Camel_Follower"}
	]
	for pair in herd_pairs:
		var leader := placement.get_node_or_null(pair["leader"]) as Node3D
		var follower := placement.get_node_or_null(pair["follower"]) as CharacterBody3D
		assert(leader != null and follower != null, "Herd leader and follower must both spawn")
		assert(follower.get("herd_leader") == leader, "Herd follower must retain its leader reference")
		assert(follower.get_wildlife_state_name() == "wander", "Distant herd follower must begin following its leader")
	for i in range(1, 4):
		var zebra_follower := placement.get_node_or_null("Kivala_Plains_Zebra_%02d" % i) as CharacterBody3D
		assert(zebra_follower != null and zebra_follower.get("herd_leader") == placement.get_node("Kivala_Plains_Zebra_Lead"), "All zebra herd members must follow the lead zebra")
	print("PASS: giraffe, zebra, hippo and camel herds follow their leaders")
	print("PASS: seven additional wildlife and domestic animal species are placed in validated habitat cells")
	world.queue_free()
	await process_frame
	quit(0)

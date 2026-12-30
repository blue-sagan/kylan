extends SceneTree

const ANIMALS := [
	{
		"scene": "res://scenes/assets/wildlife/african_giraffe_vinish.tscn",
		"name": "Giraffe", "height": 4.9, "habitat": "savannah", "import": "res://assets/wildlife/large_mammals/giraffe/giraffe_vinish_ccby4.glb.import"
	},
	{
		"scene": "res://scenes/assets/wildlife/plains_zebra_vinish.tscn",
		"name": "Zebra", "height": 1.95, "habitat": "grassland", "import": "res://assets/wildlife/large_mammals/zebra/zebra_vinish_ccby4.glb.import"
	},
	{
		"scene": "res://scenes/assets/wildlife/white_rhinoceros_vinish.tscn",
		"name": "Rhino", "height": 1.8, "habitat": "savannah", "import": "res://assets/wildlife/large_mammals/rhino/rhino_vinish_ccby4.glb.import"
	},
	{
		"scene": "res://scenes/assets/wildlife/hippopotamus_vinish.tscn",
		"name": "Hippo", "height": 1.5, "habitat": "riverine", "import": "res://assets/wildlife/aquatic_mammals/hippo/hippo_vinish_ccby4.glb.import"
	},
	{
		"scene": "res://scenes/assets/wildlife/dromedary_camel_vinish.tscn",
		"name": "Camel", "height": 2.3, "habitat": "semi_arid", "import": "res://assets/wildlife/large_mammals/dromedary_camel/dromedary_camel_vinish_ccby4.glb.import"
	},
	{
		"scene": "res://scenes/assets/wildlife/domestic_dog_vinish.tscn",
		"name": "Dog", "height": 0.8, "habitat": "village", "import": "res://assets/wildlife/domestic/dog/domestic_dog_vinish_ccby4.glb.import"
	},
	{
		"scene": "res://scenes/assets/wildlife/domestic_cat_vinish.tscn",
		"name": "Cat", "height": 0.55, "habitat": "village", "import": "res://assets/wildlife/domestic/cat/domestic_cat_vinish_ccby4.glb.import"
	}
]

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for spec in ANIMALS:
		var packed := load(spec["scene"]) as PackedScene
		if packed == null:
			_fail("Could not load scene for " + spec["name"])
			return
		var animal := packed.instantiate() as CharacterBody3D
		if animal == null:
			_fail(spec["name"] + " root must be CharacterBody3D")
			return
		root.add_child(animal)
		await process_frame

		var collision := animal.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if collision == null or not collision.shape is CapsuleShape3D:
			_fail(spec["name"] + " must have a capsule collision shape")
			return
		var nav := animal.get_node_or_null("NavigationAgent3D") as NavigationAgent3D
		if nav == null:
			_fail(spec["name"] + " must have a NavigationAgent3D")
			return
		var model := animal.get_node_or_null("Model")
		if model == null:
			_fail(spec["name"] + " must instance its imported GLB")
			return
		var animation_player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if animation_player == null:
			_fail(spec["name"] + " must import AnimationPlayer")
			return
		for clip in ["Idle", "Walk", "Run"]:
			if not animation_player.has_animation(clip):
				_fail(spec["name"] + " is missing " + clip + " animation")
				return
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		if meshes.size() != 11:
			_fail(spec["name"] + " must import its 11 animated mesh parts; got " + str(meshes.size()))
			return
		var hero_mesh := model.find_child(spec["name"], true, false) as MeshInstance3D
		if hero_mesh == null or hero_mesh.mesh == null or hero_mesh.mesh.get_surface_count() == 0:
			_fail(spec["name"] + " hero mesh must be renderable")
			return
		var material := hero_mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if material == null or material.albedo_texture == null or not material.normal_enabled or material.normal_texture == null:
			_fail(spec["name"] + " must import textured colour and normal materials")
			return
		var import_file := FileAccess.open(spec["import"], FileAccess.READ)
		if import_file == null or not import_file.get_as_text().contains("meshes/generate_lods=true"):
			_fail(spec["name"] + " must have automatic Godot mesh LOD generation enabled")
			return
		var model_rotation := (model as Node3D).rotation_degrees.y
		if absf(absf(model_rotation) - 180.0) > 0.1:
			_fail(spec["name"] + " model must be rotated to the Godot forward axis")
			return

		animation_player.play("Walk")
		await process_frame
		if animation_player.current_animation != "Walk":
			_fail(spec["name"] + " walking animation must play")
			return
		animal.react_to_threat(animal.global_position + Vector3(0.0, 0.0, 5.0))
		if animal.get_wildlife_state_name() != "flee" or animation_player.current_animation != "Run":
			_fail(spec["name"] + " must switch to run animation on threat")
			return
		if not animal.habitat_tags.has(spec["habitat"]):
			_fail(spec["name"] + " must advertise its correct native habitat")
			return

		print("PASS: ", spec["name"], " 11 animated parts, Idle/Walk/Run, PBR, auto-LODs, collision, navigation and threat response")
		animal.queue_free()
		await process_frame

	print("PASS: all seven CC BY 4.0 animal models imported and passed Godot checks")
	quit(0)


func _fail(message: String) -> void:
	push_error("FAIL: " + message)
	quit(1)

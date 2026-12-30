extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var builder_script := load("res://scripts/kivala_world_builder.gd")
	var builder: Node = builder_script.new()
	if not builder.call("load_world_data"):
		quit(1)
		return
	builder.call("_build_grass_chunks")
	var grass_mesh := builder.call("_make_grass_mesh") as ArrayMesh
	var root3d := Node3D.new()
	root.add_child(root3d)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40.0,40.0)
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.32,0.36,0.18)
	ground_mat.roughness=1.0
	plane.material=ground_mat
	ground.mesh=plane
	root3d.add_child(ground)
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=grass_mesh
	mm.instance_count=400
	var rng:=RandomNumberGenerator.new();rng.seed=4
	for i in range(mm.instance_count):
		var x:=rng.randf_range(-18,18);var z:=rng.randf_range(-18,18)
		var scale:=rng.randf_range(0.8,1.5)
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(scale,scale,scale)),Vector3(x,0.02,z)))
		mm.set_instance_color(i,Color(0.3,1.0,0.35))
	var grass:=MultiMeshInstance3D.new();grass.multimesh=mm;grass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;grass.visibility_range_end=100.0;root3d.add_child(grass)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45,-25,0);root3d.add_child(sun)
	var camera:=Camera3D.new();camera.position=Vector3(0,8,12);root3d.add_child(camera);camera.look_at(Vector3.ZERO,Vector3.UP);camera.current=true
	var env:=WorldEnvironment.new();var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color(0.4,0.6,0.85);e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color(0.7,0.7,0.7);env.environment=e;root3d.add_child(env)
	for i in range(20): await process_frame
	var image:=root.get_texture().get_image()
	var error:=image.save_png("C:/KYLAN/qa-grass-isolated.png")
	print("ISOLATED_GRASS_CAPTURE=",error," INSTANCES=",mm.instance_count," MM_AABB=",mm.get_aabb()," T0=",mm.get_instance_transform(0)," RENDER_OBJECTS=",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	quit(0)

extends SceneTree

func _initialize() -> void:
	var mesh_a := BoxMesh.new()
	var mesh_b := BoxMesh.new()
	var a := MultiMesh.new()
	a.transform_format = MultiMesh.TRANSFORM_3D
	a.use_colors = true
	a.mesh = mesh_a
	a.instance_count = 2
	a.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(10,20,30)))
	var b := MultiMesh.new()
	b.transform_format = MultiMesh.TRANSFORM_3D
	b.instance_count = 2
	b.mesh = mesh_b
	b.use_colors = true
	b.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(10,20,30)))
	var c := MultiMesh.new()
	c.mesh = mesh_a
	c.transform_format = MultiMesh.TRANSFORM_3D
	c.use_colors = true
	c.instance_count = 2
	c.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(10,20,30)))
	print("A count=",a.instance_count," buffer=",a.get_buffer().size()," t=",a.get_instance_transform(0))
	print("B count=",b.instance_count," buffer=",b.get_buffer().size()," t=",b.get_instance_transform(0))
	print("C count=",c.instance_count," buffer=",c.get_buffer().size()," t=",c.get_instance_transform(0))
	quit(0)

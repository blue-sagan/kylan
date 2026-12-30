extends Node3D
class_name KylanVehicleRepairStation

@export var interaction_radius := 5.5
@export var service_radius := 9.0
@export var maximum_repair_speed := 1.5

var last_repaired_vehicle: VehicleBody3D


func _ready() -> void:
	add_to_group("vehicle_repair_stations")
	_build_visuals()


func interact_with_player(player: Node) -> bool:
	if not is_instance_valid(player) or not player is CharacterBody3D:
		return false
	if (player as Node3D).global_position.distance_to(global_position) > interaction_radius:
		return false
	var nearest_vehicle: VehicleBody3D
	var nearest_distance := service_radius
	for candidate in get_tree().get_nodes_in_group("drivable_vehicles"):
		if not candidate is VehicleBody3D:
			continue
		var vehicle := candidate as VehicleBody3D
		var distance := global_position.distance_to(vehicle.global_position)
		if distance < nearest_distance:
			nearest_vehicle = vehicle
			nearest_distance = distance
	if nearest_vehicle == null:
		return false
	if is_instance_valid(nearest_vehicle.get("driver")):
		return false
	if nearest_vehicle.linear_velocity.length() > maximum_repair_speed or nearest_vehicle.angular_velocity.length() > 0.8:
		return false
	if not nearest_vehicle.has_method("repair_vehicle") or not nearest_vehicle.has_method("get_vehicle_health"):
		return false
	var missing_health := float(nearest_vehicle.call("get_maximum_vehicle_health")) - float(nearest_vehicle.call("get_vehicle_health"))
	if missing_health <= 0.0:
		return false
	if not bool(nearest_vehicle.call("repair_vehicle", missing_health)):
		return false
	last_repaired_vehicle = nearest_vehicle
	print("Kivala service bay repaired the Ranger to full durability.")
	return true


func _build_visuals() -> void:
	var pad := MeshInstance3D.new()
	pad.name = "ServicePad"
	var pad_mesh := BoxMesh.new()
	pad_mesh.size = Vector3(5.8, 0.12, 5.0)
	var pad_material := StandardMaterial3D.new()
	pad_material.albedo_color = Color(0.12, 0.16, 0.17)
	pad_material.roughness = 0.92
	pad.mesh = pad_mesh
	pad.material_override = pad_material
	pad.position.y = 0.06
	add_child(pad)
	var marker := MeshInstance3D.new()
	marker.name = "ServiceMarker"
	var marker_mesh := BoxMesh.new()
	marker_mesh.size = Vector3(5.0, 0.025, 0.22)
	var marker_material := StandardMaterial3D.new()
	marker_material.albedo_color = Color(0.95, 0.62, 0.12)
	marker_material.roughness = 0.8
	marker.mesh = marker_mesh
	marker.material_override = marker_material
	marker.position = Vector3(0.0, 0.13, 1.9)
	add_child(marker)
	var post := MeshInstance3D.new()
	post.name = "ServiceSignPost"
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.12, 2.2, 0.12)
	var post_material := StandardMaterial3D.new()
	post_material.albedo_color = Color(0.22, 0.25, 0.26)
	post.mesh = post_mesh
	post.material_override = post_material
	post.position = Vector3(2.75, 1.1, -2.0)
	add_child(post)
	var interaction_body := StaticBody3D.new()
	interaction_body.name = "InteractionCollider"
	interaction_body.position = Vector3(0.0, 0.9, 0.0)
	var interaction_shape := CollisionShape3D.new()
	var interaction_box := BoxShape3D.new()
	interaction_box.size = Vector3(1.2, 1.2, 1.2)
	interaction_shape.shape = interaction_box
	interaction_body.add_child(interaction_shape)
	add_child(interaction_body)
	var sign := Label3D.new()
	sign.name = "ServiceSign"
	sign.text = "KIVALA SERVICE\nVEHICLE REPAIR\n[E] SERVICE"
	sign.font_size = 28
	sign.pixel_size = 0.006
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = Color(1.0, 0.78, 0.35)
	sign.outline_size = 6
	sign.position = Vector3(2.75, 2.5, -2.0)
	add_child(sign)


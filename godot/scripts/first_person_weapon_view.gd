extends Node3D
class_name KylanFirstPersonWeaponView

@export_range(0.01, 0.5, 0.01) var muzzle_flash_duration := 0.055
@export_range(10.0, 220.0, 1.0) var recoil_spring_strength := 110.0
@export_range(2.0, 45.0, 0.5) var recoil_damping := 21.0

var recoil_offset := Vector3.ZERO
var recoil_rotation := Vector3.ZERO
var _recoil_velocity := Vector3.ZERO
var _rotation_velocity := Vector3.ZERO
var _flash_remaining := 0.0
var _muzzle_flash: MeshInstance3D
var _muzzle_light: OmniLight3D
var _rest_position := Vector3(0.28, -0.255, -0.46)
var _rest_rotation := Vector3.ZERO


func _ready() -> void:
	position = _rest_position
	rotation = _rest_rotation
	_build_rifle_model()


func play_muzzle_flash() -> void:
	_flash_remaining = muzzle_flash_duration
	if is_instance_valid(_muzzle_flash):
		_muzzle_flash.visible = true
	if is_instance_valid(_muzzle_light):
		_muzzle_light.visible = true
		_muzzle_light.light_energy = 1.6
	_recoil_velocity += Vector3(0.0, 0.0, 0.9)
	_rotation_velocity += Vector3(-0.36, 0.06, 0.0)


func _process(delta: float) -> void:
	var frame_delta := minf(maxf(delta, 0.0), 0.1)
	var remaining_dt := frame_delta
	while remaining_dt > 0.0:
		# Small integration steps keep the spring stable during slow frames on low-end GPUs.
		var step := minf(remaining_dt, 1.0 / 120.0)
		var spring_force := -recoil_offset * recoil_spring_strength
		var damping_force := -_recoil_velocity * recoil_damping
		_recoil_velocity += (spring_force + damping_force) * step
		recoil_offset += _recoil_velocity * step
		var rotation_spring := -recoil_rotation * recoil_spring_strength * 0.72
		var rotation_damping := -_rotation_velocity * recoil_damping
		_rotation_velocity += (rotation_spring + rotation_damping) * step
		recoil_rotation += _rotation_velocity * step
		remaining_dt -= step
	position = _rest_position + recoil_offset
	rotation = _rest_rotation + recoil_rotation
	if _flash_remaining > 0.0:
		_flash_remaining = maxf(0.0, _flash_remaining - frame_delta)
		if _flash_remaining <= 0.0:
			if is_instance_valid(_muzzle_flash):
				_muzzle_flash.visible = false
			if is_instance_valid(_muzzle_light):
				_muzzle_light.visible = false
				_muzzle_light.light_energy = 0.0


func _build_rifle_model() -> void:
	var receiver_material := _make_material(Color(0.085, 0.105, 0.112), 0.62, 0.32)
	var polymer_material := _make_material(Color(0.105, 0.115, 0.105), 0.12, 0.82)
	var metal_material := _make_material(Color(0.19, 0.215, 0.22), 0.78, 0.36)
	var sight_material := _make_material(Color(0.045, 0.065, 0.07), 0.68, 0.3)
	var sleeve_material := _make_material(Color(0.115, 0.145, 0.135), 0.0, 0.94)
	var glove_material := _make_material(Color(0.035, 0.045, 0.042), 0.05, 0.91)
	var cuff_material := _make_material(Color(0.075, 0.09, 0.085), 0.0, 0.9)

	# Rounded, low-polygon forearms and gloves bring the rifle back to the player's hands.
	_add_capsule_segment("LeftSleeve", Vector3(-0.27, -0.47, -0.16), Vector3(-0.105, -0.22, -0.57), 0.092, sleeve_material)
	_add_capsule_segment("LeftCuff", Vector3(-0.105, -0.22, -0.57), Vector3(-0.055, -0.17, -0.66), 0.084, cuff_material)
	_add_capsule_segment("LeftGlove", Vector3(-0.055, -0.17, -0.66), Vector3(0.015, -0.125, -0.78), 0.073, glove_material)
	_add_capsule_segment("LeftThumb", Vector3(0.015, -0.12, -0.69), Vector3(0.085, -0.11, -0.64), 0.034, glove_material)
	_add_capsule_segment("RightSleeve", Vector3(0.37, -0.48, 0.18), Vector3(0.19, -0.25, -0.18), 0.095, sleeve_material)
	_add_capsule_segment("RightCuff", Vector3(0.19, -0.25, -0.18), Vector3(0.12, -0.19, -0.28), 0.085, cuff_material)
	_add_capsule_segment("RightGlove", Vector3(0.12, -0.19, -0.28), Vector3(0.045, -0.15, -0.39), 0.071, glove_material)
	_add_capsule_segment("RightIndexFinger", Vector3(0.03, -0.13, -0.35), Vector3(-0.005, -0.105, -0.43), 0.026, glove_material)

	_add_box("Stock", Vector3(0.105, 0.115, 0.27), Vector3(0.0, -0.005, -0.12), polymer_material)
	_add_box("Receiver", Vector3(0.125, 0.145, 0.31), Vector3(0.0, 0.0, -0.39), receiver_material)
	_add_box("Handguard", Vector3(0.108, 0.105, 0.245), Vector3(0.0, 0.008, -0.665), polymer_material)
	_add_cylinder("Barrel", 0.022, 0.022, 0.34, Vector3(0.0, 0.0, -0.925), metal_material)
	_add_cylinder("Muzzle", 0.034, 0.034, 0.075, Vector3(0.0, 0.0, -1.105), sight_material)
	_add_box("Magazine", Vector3(0.075, 0.19, 0.105), Vector3(0.0, -0.155, -0.405), polymer_material)
	_add_box("PistolGrip", Vector3(0.075, 0.17, 0.085), Vector3(0.0, -0.145, -0.275), polymer_material, Vector3(deg_to_rad(-12.0), 0.0, 0.0))
	_add_box("OpticRail", Vector3(0.085, 0.028, 0.28), Vector3(0.0, 0.09, -0.47), metal_material)
	_add_box("FrontSight", Vector3(0.025, 0.09, 0.028), Vector3(0.0, 0.075, -0.84), sight_material)
	_add_box("RearSight", Vector3(0.055, 0.07, 0.04), Vector3(0.0, 0.10, -0.30), sight_material)
	_add_box("ChargingHandle", Vector3(0.09, 0.025, 0.045), Vector3(0.0, 0.075, -0.38), metal_material)
	_add_box("TriggerGuard", Vector3(0.095, 0.07, 0.025), Vector3(0.0, -0.078, -0.32), metal_material)
	_add_box("ForegripRail", Vector3(0.075, 0.026, 0.20), Vector3(0.0, -0.065, -0.68), metal_material)

	_muzzle_flash = MeshInstance3D.new()
	_muzzle_flash.name = "MuzzleFlash"
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.065
	flash_mesh.height = 0.20
	_muzzle_flash.mesh = flash_mesh
	_muzzle_flash.position = Vector3(0.0, 0.0, -1.19)
	_muzzle_flash.scale = Vector3(0.7, 0.7, 1.9)
	_muzzle_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flash_material := StandardMaterial3D.new()
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_material.albedo_color = Color(1.0, 0.58, 0.16, 0.94)
	flash_material.emission_enabled = true
	flash_material.emission = Color(1.0, 0.38, 0.06)
	flash_material.emission_energy_multiplier = 4.0
	flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_muzzle_flash.material_override = flash_material
	_muzzle_flash.visible = false
	add_child(_muzzle_flash)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.name = "MuzzleFlashLight"
	_muzzle_light.position = Vector3(0.0, 0.0, -1.22)
	_muzzle_light.light_color = Color(1.0, 0.62, 0.28)
	_muzzle_light.light_energy = 0.0
	_muzzle_light.omni_range = 3.8
	_muzzle_light.shadow_enabled = false
	_muzzle_light.visible = false
	add_child(_muzzle_light)


func _add_box(
	node_name: String,
	dimensions: Vector3,
	local_position: Vector3,
	material: Material,
	local_rotation: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	part.mesh = mesh
	part.material_override = material
	part.position = local_position
	part.rotation = local_rotation
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func _add_capsule_segment(
	node_name: String,
	start: Vector3,
	finish: Vector3,
	radius: float,
	material: Material
) -> MeshInstance3D:
	var direction := finish - start
	var segment_length := direction.length()
	var part := MeshInstance3D.new()
	part.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = segment_length + radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 3
	part.mesh = mesh
	part.material_override = material
	part.position = (start + finish) * 0.5
	part.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func _add_cylinder(
	node_name: String,
	top_radius: float,
	bottom_radius: float,
	height: float,
	local_position: Vector3,
	material: Material
) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 12
	part.mesh = mesh
	part.material_override = material
	part.position = local_position
	part.rotation.x = PI * 0.5
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func _make_material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material



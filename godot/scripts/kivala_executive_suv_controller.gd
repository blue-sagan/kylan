extends VehicleBody3D

@export var max_engine_force := 2500.0
@export var max_brake_force := 45.0
@export var max_steering_angle := 0.48
@export var max_speed_mps := 24.0
@export var lod1_distance := 100.0
@export var max_visibility_distance := 4000.0
@export_range(1.0, 1000.0, 1.0) var maximum_vehicle_health := 100.0
@export_range(0.0, 100.0, 1.0) var severe_damage_smoke_threshold := 35.0

signal vehicle_health_changed(current_health: float, maximum_health: float)
signal vehicle_disabled

var vehicle_health := 100.0
var driver: CharacterBody3D
var _saved_collision_layer := 1
var _saved_collision_mask := 1
var _exit_lock_until_msec := 0
var _headlights_enabled := false
var _damage_smoke: CPUParticles3D
var _speed_before_collision := 0.0
var _last_collision_damage_msec := 0

@onready var vehicle_camera: Camera3D = get_node("CameraRig/Camera3D")


func _ready() -> void:
    add_to_group("drivable_vehicles")
    center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
    center_of_mass = Vector3(0.0, -0.22, 0.0)
    can_sleep = false
    vehicle_health = clampf(vehicle_health, 0.0, maximum_vehicle_health)
    contact_monitor = true
    max_contacts_reported = 6
    if not body_entered.is_connected(_on_vehicle_body_entered):
        body_entered.connect(_on_vehicle_body_entered)
    vehicle_camera.current = false
    _ensure_action("vehicle_brake", KEY_SPACE, JOY_BUTTON_B)
    _ensure_action("vehicle_headlights", KEY_L, JOY_BUTTON_X)
    _configure_lod()
    _set_headlights(_headlights_enabled)
    _set_brake_lights(false)
    _create_damage_smoke()
    _update_damage_feedback()


func _physics_process(_delta: float) -> void:
    _speed_before_collision = linear_velocity.length()
    if driver == null:
        engine_force = 0.0
        brake = 6.0 if linear_velocity.length() > 0.35 else 0.0
        steering = move_toward(steering, 0.0, 0.03)
        _set_brake_lights(brake > 0.5)
        return

    var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
    var steering_input := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    var speed := linear_velocity.length()
    if speed > max_speed_mps and throttle > 0.0:
        throttle = 0.0

    var health_factor := get_engine_health_percent() / 100.0
    if is_vehicle_disabled():
        throttle = 0.0
    engine_force = throttle * max_engine_force * health_factor
    var steering_factor := clampf(1.0 - speed / max_speed_mps, 0.38, 1.0) * maxf(0.25, health_factor)
    steering = steering_input * max_steering_angle * steering_factor
    brake = Input.get_action_strength("vehicle_brake") * max_brake_force
    if absf(throttle) < 0.05 and speed < 0.45:
        brake = maxf(brake, 3.0)
    _set_brake_lights(brake > 0.5)

    if Input.is_action_just_pressed("vehicle_headlights"):
        _headlights_enabled = not _headlights_enabled
        _set_headlights(_headlights_enabled)

    if Time.get_ticks_msec() >= _exit_lock_until_msec and Input.is_action_just_pressed("interact"):
        exit_vehicle()


func interact_with_player(player: Node) -> bool:
    if driver != null or not player is CharacterBody3D:
        return false
    _enter_vehicle(player as CharacterBody3D)
    return true


func _enter_vehicle(player: CharacterBody3D) -> void:
    driver = player
    _saved_collision_layer = player.collision_layer
    _saved_collision_mask = player.collision_mask
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    player.visible = false
    player.collision_layer = 0
    player.collision_mask = 0
    var player_camera := player.get_node_or_null("Head/Camera3D") as Camera3D
    if player_camera != null:
        player_camera.current = false
    vehicle_camera.current = true
    _exit_lock_until_msec = Time.get_ticks_msec() + 400
    engine_force = 0.0
    brake = 3.0
    print("Entered Kivala Executive SUV. WASD/left stick drive, Space brake, L headlights, E exit.")


func exit_vehicle() -> void:
    if driver == null:
        return
    var exiting_player := driver
    vehicle_camera.current = false
    exiting_player.visible = true
    exiting_player.collision_layer = _saved_collision_layer
    exiting_player.collision_mask = _saved_collision_mask
    exiting_player.global_position = global_position + global_basis.x.normalized() * 1.8 + Vector3.UP * 0.55
    exiting_player.velocity = Vector3.ZERO
    exiting_player.set_physics_process(true)
    exiting_player.set_process_unhandled_input(true)
    var player_camera := exiting_player.get_node_or_null("Head/Camera3D") as Camera3D
    if player_camera != null:
        player_camera.current = true
    driver = null
    engine_force = 0.0
    brake = max_brake_force
    print("Exited Kivala Executive SUV.")


func get_headlights_enabled() -> bool:
    return _headlights_enabled


func set_headlights_enabled(enabled: bool) -> void:
    _headlights_enabled = enabled
    _set_headlights(enabled)


func get_vehicle_health() -> float:
    return vehicle_health


func get_maximum_vehicle_health() -> float:
    return maximum_vehicle_health


func get_engine_health_percent() -> int:
    if maximum_vehicle_health <= 0.0:
        return 0
    return roundi(clampf(vehicle_health / maximum_vehicle_health, 0.0, 1.0) * 100.0)


func is_vehicle_disabled() -> bool:
    return vehicle_health <= 0.0


func apply_vehicle_damage(amount: float, _source: String = "impact") -> bool:
    if not is_finite(amount) or amount <= 0.0 or vehicle_health <= 0.0:
        return false
    var previous_health := vehicle_health
    vehicle_health = maxf(0.0, vehicle_health - amount)
    if is_equal_approx(previous_health, vehicle_health):
        return false
    vehicle_health_changed.emit(vehicle_health, maximum_vehicle_health)
    _update_damage_feedback()
    if vehicle_health <= 0.0:
        engine_force = 0.0
        brake = max_brake_force
        vehicle_disabled.emit()
    return true


func repair_vehicle(amount: float) -> bool:
    if not is_finite(amount) or amount <= 0.0 or vehicle_health >= maximum_vehicle_health:
        return false
    var previous_health := vehicle_health
    vehicle_health = minf(maximum_vehicle_health, vehicle_health + amount)
    if is_equal_approx(previous_health, vehicle_health):
        return false
    vehicle_health_changed.emit(vehicle_health, maximum_vehicle_health)
    _update_damage_feedback()
    return true


func restore_vehicle_state(health: float, headlights: bool) -> bool:
    if not is_finite(health) or health < 0.0 or health > maximum_vehicle_health:
        return false
    vehicle_health = health
    set_headlights_enabled(headlights)
    _update_damage_feedback()
    if is_vehicle_disabled():
        engine_force = 0.0
        brake = max_brake_force
    return true


func _on_vehicle_body_entered(body: Node) -> void:
    if not is_instance_valid(body) or body.is_in_group("vehicle_damage_exempt"):
        return
    var now := Time.get_ticks_msec()
    if (_last_collision_damage_msec > 0 and now - _last_collision_damage_msec < 650) or _speed_before_collision < 7.5:
        return
    _last_collision_damage_msec = now
    var damage := clampf((_speed_before_collision - 6.0) * 0.85, 1.0, 35.0)
    apply_vehicle_damage(damage, "collision")


func _create_damage_smoke() -> void:
    _damage_smoke = CPUParticles3D.new()
    _damage_smoke.name = "DamageSmoke"
    _damage_smoke.position = Vector3(0.0, 1.25, -1.0)
    _damage_smoke.amount = 18
    _damage_smoke.lifetime = 1.5
    _damage_smoke.emitting = false
    _damage_smoke.direction = Vector3(0.0, 1.0, 0.0)
    _damage_smoke.spread = 22.0
    _damage_smoke.gravity = Vector3(0.0, -0.25, 0.0)
    _damage_smoke.initial_velocity_min = 0.35
    _damage_smoke.initial_velocity_max = 0.8
    _damage_smoke.scale_amount_min = 0.15
    _damage_smoke.scale_amount_max = 0.45
    _damage_smoke.color = Color(0.19, 0.19, 0.18, 0.28)
    var smoke_mesh := SphereMesh.new()
    smoke_mesh.radius = 0.12
    smoke_mesh.height = 0.24
    var smoke_material := StandardMaterial3D.new()
    smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    smoke_material.albedo_color = Color(0.20, 0.20, 0.19, 0.3)
    smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    smoke_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
    smoke_mesh.material = smoke_material
    _damage_smoke.mesh = smoke_mesh
    _damage_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(_damage_smoke)


func _update_damage_feedback() -> void:
    if is_instance_valid(_damage_smoke):
        _damage_smoke.emitting = vehicle_health > 0.0 and vehicle_health <= severe_damage_smoke_threshold
    if is_vehicle_disabled():
        engine_force = 0.0
        brake = max_brake_force


func _configure_lod() -> void:
    _set_visibility_range(get_node_or_null("BodyVisual"), 0.0, lod1_distance)
    _set_visibility_range(get_node_or_null("BodyVisualLOD1"), lod1_distance, max_visibility_distance)
    for wheel_name in ["FrontLeftWheel", "FrontRightWheel", "RearLeftWheel", "RearRightWheel"]:
        var wheel := get_node_or_null(wheel_name)
        if wheel == null:
            continue
        _set_visibility_range(wheel.get_node_or_null("WheelVisual"), 0.0, lod1_distance)
        _set_visibility_range(wheel.get_node_or_null("WheelVisualLOD1"), lod1_distance, max_visibility_distance)


func _set_visibility_range(root_node: Node, range_begin: float, range_end: float) -> void:
    if root_node == null:
        return
    if root_node is GeometryInstance3D:
        root_node.visibility_range_begin = range_begin
        root_node.visibility_range_end = range_end
        root_node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
    for child in root_node.get_children():
        _set_visibility_range(child, range_begin, range_end)


func _set_headlights(enabled: bool) -> void:
    var group := get_node_or_null("Headlights")
    if group == null:
        return
    for child in group.get_children():
        if child is SpotLight3D:
            child.visible = enabled


func _set_brake_lights(enabled: bool) -> void:
    var group := get_node_or_null("BrakeLights")
    if group == null:
        return
    for child in group.get_children():
        if child is OmniLight3D:
            child.visible = enabled


func _ensure_action(action_name: String, keycode: Key, joy_button: JoyButton) -> void:
    if InputMap.has_action(action_name):
        return
    InputMap.add_action(action_name)
    var key_event := InputEventKey.new()
    key_event.physical_keycode = keycode
    InputMap.action_add_event(action_name, key_event)
    var joy_event := InputEventJoypadButton.new()
    joy_event.button_index = joy_button
    InputMap.action_add_event(action_name, joy_event)




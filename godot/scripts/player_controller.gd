extends KylanPlayer

@onready var head: Node3D = $Head

const LOOK_LIMIT := deg_to_rad(88.0)

@export_range(0.5, 8.0, 0.1) var gamepad_look_sensitivity: float = 3.0
@export_range(0.05, 0.4, 0.01) var gamepad_deadzone: float = 0.18


func _ready() -> void:
    _ensure_key_action("move_left", KEY_A)
    _ensure_key_action("move_right", KEY_D)
    _ensure_key_action("move_forward", KEY_W)
    _ensure_key_action("move_back", KEY_S)
    _ensure_key_action("jump", KEY_SPACE)
    _ensure_key_action("sprint", KEY_SHIFT)
    _ensure_key_action("interact", KEY_E)

    _ensure_joypad_motion_action("move_left", JOY_AXIS_LEFT_X, -1.0)
    _ensure_joypad_motion_action("move_right", JOY_AXIS_LEFT_X, 1.0)
    _ensure_joypad_motion_action("move_forward", JOY_AXIS_LEFT_Y, -1.0)
    _ensure_joypad_motion_action("move_back", JOY_AXIS_LEFT_Y, 1.0)

    _ensure_joypad_motion_action("look_left", JOY_AXIS_RIGHT_X, -1.0)
    _ensure_joypad_motion_action("look_right", JOY_AXIS_RIGHT_X, 1.0)
    _ensure_joypad_motion_action("look_up", JOY_AXIS_RIGHT_Y, -1.0)
    _ensure_joypad_motion_action("look_down", JOY_AXIS_RIGHT_Y, 1.0)

    _ensure_joypad_button_action("jump", JOY_BUTTON_A)
    _ensure_joypad_button_action("sprint", JOY_BUTTON_LEFT_STICK)
    _ensure_joypad_button_action("ui_cancel", JOY_BUTTON_B)

    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    var window := get_window()
    if window != null and not window.focus_exited.is_connected(_on_window_focus_exited):
        window.focus_exited.connect(_on_window_focus_exited)


func _physics_process(delta: float) -> void:
    var direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    update_controller(
        direction,
        Input.is_action_just_pressed("jump"),
        Input.is_action_pressed("sprint"),
        delta
    )

    var look_direction := Input.get_vector("look_left", "look_right", "look_up", "look_down")
    if look_direction.length() >= gamepad_deadzone:
        rotate_y(-look_direction.x * gamepad_look_sensitivity * delta)
        head.rotate_x(-look_direction.y * gamepad_look_sensitivity * delta)
        var camera_rotation := head.rotation
        camera_rotation.x = clampf(camera_rotation.x, -LOOK_LIMIT, LOOK_LIMIT)
        head.rotation = camera_rotation


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity)
        head.rotate_x(-event.relative.y * mouse_sensitivity)
        var camera_rotation := head.rotation
        camera_rotation.x = clampf(camera_rotation.x, -LOOK_LIMIT, LOOK_LIMIT)
        head.rotation = camera_rotation
    elif event.is_action_pressed("interact"):
        interact_with_nearest_civilian()
    elif event.is_action_pressed("ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_window_focus_exited() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _exit_tree() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func rebind_keyboard_action(action: StringName, keycode: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action, gamepad_deadzone)
    for existing in InputMap.action_get_events(action).duplicate():
        if existing is InputEventKey:
            InputMap.action_erase_event(action, existing)
    var key_event := InputEventKey.new()
    key_event.physical_keycode = keycode
    InputMap.action_add_event(action, key_event)


func _ensure_key_action(action: StringName, keycode: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action, gamepad_deadzone)
    for existing in InputMap.action_get_events(action):
        if existing is InputEventKey and existing.physical_keycode == keycode:
            return
    var key_event := InputEventKey.new()
    key_event.physical_keycode = keycode
    InputMap.action_add_event(action, key_event)


func _ensure_joypad_motion_action(action: StringName, axis: int, axis_value: float) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action, gamepad_deadzone)
    for existing in InputMap.action_get_events(action):
        if existing is InputEventJoypadMotion and existing.axis == axis and is_equal_approx(existing.axis_value, axis_value):
            return
    var joypad_event := InputEventJoypadMotion.new()
    joypad_event.axis = axis
    joypad_event.axis_value = axis_value
    InputMap.action_add_event(action, joypad_event)


func _ensure_joypad_button_action(action: StringName, button_index: int) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    for existing in InputMap.action_get_events(action):
        if existing is InputEventJoypadButton and existing.button_index == button_index:
            return
    var joypad_event := InputEventJoypadButton.new()
    joypad_event.button_index = button_index
    InputMap.action_add_event(action, joypad_event)

func interact_with_nearest_civilian(max_distance: float = 3.5) -> bool:
    if _interact_with_nearest_campaign_deployment_terminal(max_distance):
        return true
    if _interact_with_nearest_campaign_objective(max_distance):
        return true
    # Use the service bay before entering a vehicle when both are within range.
    if _interact_with_nearest_vehicle_repair_station(max_distance):
        return true
    # Preserve this public entry point for existing input bindings while supporting
    # nearby drivable vehicles as well as civilian dialogue.
    if _interact_with_nearest_drivable_vehicle(max_distance):
        return true

    var nearest: Node3D = null
    var nearest_distance := max_distance
    for candidate in get_tree().get_nodes_in_group("civilian_npcs"):
        if not candidate is Node3D or not candidate.has_method("interact"):
            continue
        var civilian := candidate as Node3D
        var distance := global_position.distance_to(civilian.global_position)
        if distance <= nearest_distance and _has_clear_interaction_line_of_sight(civilian):
            nearest = civilian
            nearest_distance = distance
    if nearest == null:
        return false
    var dialogue := str(nearest.call("interact"))
    print("%s: %s" % [str(nearest.get("display_name")), dialogue])
    return true


func _interact_with_nearest_campaign_deployment_terminal(max_distance: float) -> bool:
    return _interact_with_nearest_grouped_action("campaign_deployment_terminals", "interact_with_player", max_distance)


func _interact_with_nearest_campaign_objective(max_distance: float) -> bool:
    return _interact_with_nearest_grouped_action("campaign_objectives", "interact_with_player", max_distance)


func _interact_with_nearest_grouped_action(group_name: String, method_name: String, max_distance: float) -> bool:
    var nearest_target: Node3D
    var nearest_distance := max_distance
    for candidate in get_tree().get_nodes_in_group(group_name):
        if not candidate is Node3D or not candidate.has_method(method_name):
            continue
        var target := candidate as Node3D
        if target.has_method("is_available_for_player") and not bool(target.call("is_available_for_player")):
            continue
        if not _is_facing_interaction_target(target):
            continue
        var distance := global_position.distance_to(target.global_position)
        if distance <= nearest_distance and _has_clear_interaction_line_of_sight(target):
            nearest_target = target
            nearest_distance = distance
    if nearest_target == null:
        return false
    return bool(nearest_target.call(method_name, self))


func _interact_with_nearest_vehicle_repair_station(max_distance: float) -> bool:
    var nearest_station: Node3D
    var nearest_distance := max_distance
    for candidate in get_tree().get_nodes_in_group("vehicle_repair_stations"):
        if not candidate is Node3D or not candidate.has_method("interact_with_player"):
            continue
        var station := candidate as Node3D
        var distance := global_position.distance_to(station.global_position)
        if distance <= nearest_distance and _has_clear_interaction_line_of_sight(station):
            nearest_station = station
            nearest_distance = distance
    if nearest_station == null:
        return false
    return bool(nearest_station.call("interact_with_player", self))


func _interact_with_nearest_drivable_vehicle(max_distance: float) -> bool:
    var nearest_vehicle: Node3D = null
    var nearest_distance := max_distance
    for candidate in get_tree().get_nodes_in_group("drivable_vehicles"):
        if not candidate is Node3D or not candidate.has_method("interact_with_player"):
            continue
        var vehicle := candidate as Node3D
        var distance := global_position.distance_to(vehicle.global_position)
        if distance <= nearest_distance and _has_clear_interaction_line_of_sight(vehicle):
            nearest_vehicle = vehicle
            nearest_distance = distance

    if nearest_vehicle == null:
        return false
    return bool(nearest_vehicle.call("interact_with_player", self))


func _is_facing_interaction_target(target: Node3D, minimum_dot: float = 0.25) -> bool:
    var camera := get_node_or_null("Head/Camera3D") as Camera3D
    if camera == null:
        return true
    var direction := target.global_position + Vector3.UP * 0.9 - camera.global_position
    if direction.length_squared() <= 0.0001:
        return true
    var forward := -camera.global_transform.basis.z
    return forward.normalized().dot(direction.normalized()) >= minimum_dot


func _has_clear_interaction_line_of_sight(target: Node3D) -> bool:
    var camera := get_node_or_null("Head/Camera3D") as Camera3D
    var origin := camera.global_position if camera != null else global_position + Vector3.UP
    var endpoint := target.global_position + Vector3.UP * 0.9
    var query := PhysicsRayQueryParameters3D.create(origin, endpoint)
    query.exclude = [get_rid()]
    var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
    var collider: Object = hit.get("collider")
    if collider == target:
        return true
    return collider is Node and target.is_ancestor_of(collider as Node)

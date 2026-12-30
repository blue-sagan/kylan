extends SceneTree

func _initialize() -> void:
    call_deferred("_run_tests")


func _run_tests() -> void:
    var packed_scene := load("res://scenes/player.tscn") as PackedScene
    if packed_scene == null:
        push_error("FAIL: Could not load player scene.")
        quit(1)
        return

    var player := packed_scene.instantiate()
    root.add_child(player)

    var failures := 0
    var motion_bindings := [
        ["move_left", JOY_AXIS_LEFT_X, -1.0],
        ["move_right", JOY_AXIS_LEFT_X, 1.0],
        ["move_forward", JOY_AXIS_LEFT_Y, -1.0],
        ["move_back", JOY_AXIS_LEFT_Y, 1.0],
        ["look_left", JOY_AXIS_RIGHT_X, -1.0],
        ["look_right", JOY_AXIS_RIGHT_X, 1.0],
        ["look_up", JOY_AXIS_RIGHT_Y, -1.0],
        ["look_down", JOY_AXIS_RIGHT_Y, 1.0]
    ]
    for binding in motion_bindings:
        if not _has_motion_binding(binding[0], binding[1], binding[2]):
            push_error("FAIL: Missing joypad axis binding for " + binding[0])
            failures += 1

    var button_bindings := [
        ["jump", JOY_BUTTON_A],
        ["sprint", JOY_BUTTON_LEFT_STICK],
        ["ui_cancel", JOY_BUTTON_B]
    ]
    for binding in button_bindings:
        if not _has_button_binding(binding[0], binding[1]):
            push_error("FAIL: Missing joypad button binding for " + binding[0])
            failures += 1

    if not is_equal_approx(player.gamepad_look_sensitivity, 3.0):
        push_error("FAIL: Gamepad look sensitivity default must be 3.0.")
        failures += 1
    if player.gamepad_deadzone < 0.05 or player.gamepad_deadzone > 0.4:
        push_error("FAIL: Gamepad deadzone is outside the supported range.")
        failures += 1

    if not player.has_method("rebind_keyboard_action"):
        push_error("FAIL: Keyboard remapping API is missing.")
        failures += 1
    else:
        player.rebind_keyboard_action("move_left", KEY_LEFT)
        var has_new_key := false
        var has_old_key := false
        var has_joypad_axis := false
        for event in InputMap.action_get_events("move_left"):
            if event is InputEventKey and event.physical_keycode == KEY_LEFT:
                has_new_key = true
            elif event is InputEventKey and event.physical_keycode == KEY_A:
                has_old_key = true
            elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X and is_equal_approx(event.axis_value, -1.0):
                has_joypad_axis = true
        if not has_new_key or has_old_key or not has_joypad_axis:
            push_error("FAIL: Rebinding a key must replace the old key and preserve gamepad bindings.")
            failures += 1

    var initial_yaw: float = player.rotation.y
    Input.action_press("look_right")
    await physics_frame
    await physics_frame
    Input.action_release("look_right")
    if is_equal_approx(player.rotation.y, initial_yaw):
        push_error("FAIL: Right-stick look action did not rotate the player.")
        failures += 1

    player._on_window_focus_exited()
    if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
        push_error("FAIL: Focus loss handler must release the mouse.")
        failures += 1

    if DisplayServer.get_name() != "headless":
        var click := InputEventMouseButton.new()
        click.button_index = MOUSE_BUTTON_LEFT
        click.pressed = true
        player._unhandled_input(click)
        if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            push_error("FAIL: Left click should recapture the mouse.")
            failures += 1

        var cancel := InputEventAction.new()
        cancel.action = "ui_cancel"
        cancel.pressed = true
        player._unhandled_input(cancel)
        if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
            push_error("FAIL: Cancel action should release the mouse.")
            failures += 1

    player.queue_free()
    if failures == 0:
        print("GAMEPAD_AND_MOUSE_INPUT_TESTS=PASS (17 headless checks; 2 GUI-only checks)")
    quit(1 if failures > 0 else 0)


func _has_motion_binding(action: StringName, axis: int, axis_value: float) -> bool:
    if not InputMap.has_action(action):
        return false
    for event in InputMap.action_get_events(action):
        if event is InputEventJoypadMotion and event.axis == axis and is_equal_approx(event.axis_value, axis_value):
            return true
    return false


func _has_button_binding(action: StringName, button_index: int) -> bool:
    if not InputMap.has_action(action):
        return false
    for event in InputMap.action_get_events(action):
        if event is InputEventJoypadButton and event.button_index == button_index:
            return true
    return false

extends KylanPlayer

@onready var head: Node3D = $Head
const LOOK_LIMIT := deg_to_rad(88.0)

func _ready() -> void:
    _ensure_key_action("move_left", KEY_A)
    _ensure_key_action("move_right", KEY_D)
    _ensure_key_action("move_forward", KEY_W)
    _ensure_key_action("move_back", KEY_S)
    _ensure_key_action("jump", KEY_SPACE)
    _ensure_key_action("sprint", KEY_SHIFT)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    var direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    update_controller(
        direction,
        Input.is_action_just_pressed("jump"),
        Input.is_action_pressed("sprint"),
        delta
    )

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity)
        head.rotate_x(-event.relative.y * mouse_sensitivity)
        var camera_rotation := head.rotation
        camera_rotation.x = clamp(camera_rotation.x, -LOOK_LIMIT, LOOK_LIMIT)
        head.rotation = camera_rotation
    elif event.is_action_pressed("ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _ensure_key_action(action: StringName, keycode: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action, 0.2)
    for existing in InputMap.action_get_events(action):
        if existing is InputEventKey and existing.physical_keycode == keycode:
            return
    var key_event := InputEventKey.new()
    key_event.physical_keycode = keycode
    InputMap.action_add_event(action, key_event)

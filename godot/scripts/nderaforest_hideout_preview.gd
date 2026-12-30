extends Node3D

func _ready() -> void:
    var camera := get_node("Camera3D") as Camera3D
    camera.look_at(Vector3(0.0, 2.2, 0.0), Vector3.UP)

extends Node3D

@export_range(30.0, 250.0, 5.0) var lod1_distance := 100.0
@export_range(500.0, 5000.0, 100.0) var max_visibility_distance := 2300.0


func _ready() -> void:
    var high_detail := get_node_or_null("Visual")
    var low_detail := get_node_or_null("VisualLOD1")
    if high_detail != null:
        _set_visibility_range(high_detail, 0.0, lod1_distance)
    if low_detail != null:
        _set_visibility_range(low_detail, lod1_distance, max_visibility_distance)


func _set_visibility_range(root_node: Node, range_begin: float, range_end: float) -> void:
    if root_node is GeometryInstance3D:
        root_node.visibility_range_begin = range_begin
        root_node.visibility_range_end = range_end
        root_node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
    for child in root_node.get_children():
        _set_visibility_range(child, range_begin, range_end)

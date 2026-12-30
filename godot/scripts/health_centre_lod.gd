extends Node3D

@export var switch_distance_m := 85.0


func _ready() -> void:
	var lod0 := get_node_or_null("LOD0")
	var lod1 := get_node_or_null("LOD1")
	if lod0 == null or lod1 == null:
		push_warning("Health centre LOD controller requires LOD0 and LOD1 children.")
		return
	_apply_range(lod0, 0.0, switch_distance_m)
	_apply_range(lod1, switch_distance_m, 0.0)


func _apply_range(root_node: Node, range_begin: float, range_end: float) -> void:
	if root_node is GeometryInstance3D:
		root_node.visibility_range_begin = range_begin
		root_node.visibility_range_end = range_end
		root_node.visibility_range_begin_margin = 0.0
		root_node.visibility_range_end_margin = 0.0
	for child in root_node.get_children():
		_apply_range(child, range_begin, range_end)

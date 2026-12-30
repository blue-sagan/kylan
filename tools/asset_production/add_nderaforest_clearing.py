from pathlib import Path
p=Path(r"C:\KYLAN\godot\scripts\kivala_world_builder.gd")
text=p.read_bytes().decode("utf-8-sig")
text=text.replace("\r\n","\n")
if "func _is_in_world_clearing(" not in text:
    marker="const CIVILIAN_STREAM_RADIUS_METRES := 650.0\n"
    assert text.count(marker)==1
    text=text.replace(marker, marker+"const BANDIT_HIDEOUT_CLEARING_KM := Vector2(15.375, 10.375)\nconst BANDIT_HIDEOUT_CLEARING_RADIUS_KM := 0.075\n",1)
    tree_marker="\t\t\t\tvar offset_y := chunk_rng.randf_range(0.12, 0.88)\n\t\t\t\tvar height := _height_at_cell_offset(row, col, offset_x, offset_y) + 4.0 * scale_y\n"
    assert text.count(tree_marker)==1, "tree insertion marker mismatch"
    tree_replacement="\t\t\t\tvar offset_y := chunk_rng.randf_range(0.12, 0.88)\n\t\t\t\tvar map_x_km := (float(col) + offset_x) * CELL_METRES / 1000.0\n\t\t\t\tvar map_y_km := (float(row) + offset_y) * CELL_METRES / 1000.0\n\t\t\t\tif _is_in_world_clearing(map_x_km, map_y_km):\n\t\t\t\t\tcontinue\n\t\t\t\tvar height := _height_at_cell_offset(row, col, offset_x, offset_y) + 4.0 * scale_y\n"
    text=text.replace(tree_marker,tree_replacement,1)
    grass_marker="\t\t\t\tvar offset_y := chunk_rng.randf_range(0.08, 0.92)\n\t\t\t\tvar world_position := grid_cell_to_world(row, col, _height_at_cell_offset(row, col, offset_x, offset_y) + 0.035, offset_x, offset_y)\n"
    assert text.count(grass_marker)==1, "grass insertion marker mismatch"
    grass_replacement="\t\t\t\tvar offset_y := chunk_rng.randf_range(0.08, 0.92)\n\t\t\t\tvar map_x_km := (float(col) + offset_x) * CELL_METRES / 1000.0\n\t\t\t\tvar map_y_km := (float(row) + offset_y) * CELL_METRES / 1000.0\n\t\t\t\tif _is_in_world_clearing(map_x_km, map_y_km):\n\t\t\t\t\tcontinue\n\t\t\t\tvar world_position := grid_cell_to_world(row, col, _height_at_cell_offset(row, col, offset_x, offset_y) + 0.035, offset_x, offset_y)\n"
    text=text.replace(grass_marker,grass_replacement,1)
    helper="func _is_in_world_clearing(map_x_km: float, map_y_km: float) -> bool:\n\treturn Vector2(map_x_km, map_y_km).distance_to(BANDIT_HIDEOUT_CLEARING_KM) <= BANDIT_HIDEOUT_CLEARING_RADIUS_KM\n\n\n"
    marker2="func _build_kalo_city() -> void:\n"
    assert text.count(marker2)==1
    text=text.replace(marker2,helper+marker2,1)
else:
    raise SystemExit("Clearing helper already exists; refusing duplicate patch.")
p.write_bytes(text.replace("\n","\r\n").encode("utf-8"))
print("WORLD_CLEARING_PATCH_OK",p)

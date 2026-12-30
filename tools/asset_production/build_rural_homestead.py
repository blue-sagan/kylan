import json
import math
import os
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(r"C:\KYLAN")
SOURCE_BLEND = ROOT / "art_source/architecture/rural_homestead.blend"
SHOP_BLEND = ROOT / "art_source/architecture/rural_market_shop.blend"
ASSET_DIR = ROOT / "godot/assets/architecture/rural_homestead"
GLB_PATH = ASSET_DIR / "rural_homestead.glb"
LOD1_PATH = ASSET_DIR / "rural_homestead_lod1.glb"
PREVIEW_PATH = ASSET_DIR / "rural_homestead_preview.png"
MANIFEST_PATH = ASSET_DIR / "asset_manifest.json"
SCENE_PATH = ROOT / "godot/scenes/assets/rural_homestead.tscn"

allow_rebuild = os.environ.get("KYLAN_ALLOW_RURAL_HOMESTEAD_REBUILD") == "1"
for target in (SOURCE_BLEND, GLB_PATH, LOD1_PATH, PREVIEW_PATH, MANIFEST_PATH, SCENE_PATH):
    if target.exists() and not allow_rebuild:
        raise FileExistsError(f"Refusing to overwrite existing project work: {target}")

ASSET_DIR.mkdir(parents=True, exist_ok=True)
SCENE_PATH.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(SHOP_BLEND))
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

MATERIALS = {
    "plaster": bpy.data.materials["MAT_PLASTER"],
    "concrete": bpy.data.materials["MAT_CONCRETE"],
    "wood": bpy.data.materials["MAT_WOOD"],
    "metal": bpy.data.materials["MAT_METAL"],
    "roof": bpy.data.materials["MAT_ROOF"],
    "glass": bpy.data.materials["MAT_GLASS"],
    "cream": bpy.data.materials["MAT_CREAM"],
    "green": bpy.data.materials["MAT_GREEN"],
    "dark": bpy.data.materials["MAT_DARK"],
    "paint": bpy.data.materials["MAT_PAINT"],
}


def box(name, location, dimensions, material, bevel=0.025):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    if bevel:
        modifier = obj.modifiers.new("Hand softened edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 2
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=1.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def cylinder(name, location, radius, depth, material, vertices=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(material)
    bevel = obj.modifiers.new("Edge wear bevel", "BEVEL")
    bevel.width = min(0.025, radius * 0.12)
    bevel.segments = 2
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(island_margin=0.015)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def sphere(name, location, scale, material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    obj.data.materials.append(material)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return obj


def corrugated_roof(name, side):
    verts, faces = [], []
    x_steps, y_steps = 128, 10
    y_end = side * 4.05
    for row in range(y_steps + 1):
        t = row / y_steps
        y = y_end * t
        z = 5.15 - 1.18 * t
        for column in range(x_steps + 1):
            x = -4.28 + 8.56 * column / x_steps
            ripple = 0.024 * math.sin(column / x_steps * math.tau * 46)
            verts.append((x, y, z + ripple))
    for row in range(y_steps):
        for column in range(x_steps):
            a = row * (x_steps + 1) + column
            b, d = a + 1, a + x_steps + 1
            c = d + 1
            faces.append((a, b, c, d) if side > 0 else (d, c, b, a))
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(MATERIALS["roof"])
    mesh.update()
    roof = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(roof)
    uv = mesh.uv_layers.new(name="UVMap")
    for polygon in mesh.polygons:
        for loop_index in polygon.loop_indices:
            vertex_index = mesh.loops[loop_index].vertex_index
            uv.data[loop_index].uv = (vertex_index % (x_steps + 1) / x_steps, vertex_index // (x_steps + 1) / y_steps)
    solidify = roof.modifiers.new("Corrugated sheet thickness", "SOLIDIFY")
    solidify.thickness = 0.04
    return roof


# Stone plinth, concrete floor and the front veranda.
box("House_concrete_plinth", (0, 0, 0.18), (8.2, 7.4, 0.36), MATERIALS["concrete"], 0.07)
box("Interior_terrazzo_floor", (0, 0, 0.40), (7.92, 7.12, 0.10), MATERIALS["cream"], 0.02)
box("Shaded_front_veranda", (0, -4.48, 0.18), (9.1, 2.0, 0.22), MATERIALS["concrete"], 0.045)

# Exterior shell: front and rear openings remain genuinely open for traversal.
wall_mid_z, wall_height = 1.98, 3.16
box("Rear_wall_left", (-2.46, 3.48, wall_mid_z), (3.08, 0.24, wall_height), MATERIALS["plaster"])
box("Rear_wall_right", (2.46, 3.48, wall_mid_z), (3.08, 0.24, wall_height), MATERIALS["plaster"])
box("Left_exterior_wall", (-3.98, 0, wall_mid_z), (0.24, 7.2, wall_height), MATERIALS["plaster"])
box("Right_exterior_wall", (3.98, 0, wall_mid_z), (0.24, 7.2, wall_height), MATERIALS["plaster"])

# Front facade with two true window apertures and a central walk-in doorway.
front_y = -3.48
for side, sign in (("Left", -1), ("Right", 1)):
    x_center = sign * 2.45
    box(f"{side}_front_pier", (sign * 3.68, front_y, wall_mid_z), (0.62, 0.24, wall_height), MATERIALS["plaster"])
    box(f"{side}_window_sill_wall", (x_center, front_y, 0.86), (1.52, 0.24, 0.92), MATERIALS["plaster"])
    box(f"{side}_window_header_wall", (x_center, front_y, 2.76), (1.52, 0.24, 1.56), MATERIALS["plaster"])
    for jamb_sign in (-1, 1):
        box(f"{side}_window_jamb_{jamb_sign}", (x_center + jamb_sign * 0.72, front_y, 1.90), (0.10, 0.24, 1.16), MATERIALS["plaster"], 0.012)
    box(f"{side}_window_frame", (x_center, front_y - 0.035, 1.90), (1.38, 0.10, 1.08), MATERIALS["wood"], 0.015)
    box(f"{side}_window_glass", (x_center, front_y - 0.094, 1.90), (1.20, 0.035, 0.90), MATERIALS["glass"], 0.004)
    box(f"{side}_window_mid_rail", (x_center, front_y - 0.12, 1.90), (1.24, 0.045, 0.055), MATERIALS["wood"], 0.006)
    box(f"{side}_window_sill", (x_center, front_y - 0.09, 1.30), (1.58, 0.30, 0.12), MATERIALS["concrete"], 0.018)
    box(f"{side}_door_return", (sign * 1.02, front_y, wall_mid_z), (0.24, 0.24, wall_height), MATERIALS["plaster"])
box("Front_door_header", (0, front_y, 3.01), (1.80, 0.24, 0.50), MATERIALS["concrete"], 0.02)
# The front door is deliberately held open against the facade; no mesh crosses the 1.8 m opening.
box("Open_front_door_leaf", (-0.92, -3.12, 1.49), (0.075, 0.92, 2.20), MATERIALS["wood"], 0.02)
box("Open_front_door_inset", (-0.87, -3.12, 1.49), (0.025, 0.66, 1.84), MATERIALS["paint"], 0.012)

# Two interior partitions shape a bedroom and compact cooking area without blocking doorways.
box("Bedroom_partition_west", (-1.20, 1.28, 1.88), (0.16, 4.25, 2.96), MATERIALS["cream"])
box("Bedroom_partition_south_left", (-2.58, -0.83, 1.88), (2.92, 0.16, 2.96), MATERIALS["cream"])
box("Kitchen_partition_east", (2.34, 1.24, 1.88), (0.16, 4.12, 2.96), MATERIALS["cream"])
box("Kitchen_partition_north", (0.57, 3.12, 1.88), (3.55, 0.16, 2.96), MATERIALS["cream"])

# Bedroom: raised bed, woven mattress, bedside table and folded blanket.
box("Bedroom_bed_frame", (-2.55, 1.12, 0.66), (1.65, 2.35, 0.42), MATERIALS["wood"], 0.035)
box("Bedroom_mattress", (-2.55, 1.05, 0.92), (1.52, 2.18, 0.25), MATERIALS["cream"], 0.07)
box("Woven_bed_blanket", (-2.55, 0.48, 1.075), (1.54, 0.88, 0.075), MATERIALS["green"], 0.018)
box("Bedroom_bedside_table", (-3.36, 2.75, 0.78), (0.48, 0.46, 0.70), MATERIALS["wood"], 0.025)
box("Bedroom_shelf", (-3.50, -0.20, 1.55), (0.18, 0.95, 1.65), MATERIALS["wood"], 0.02)

# Kitchen: counter, basin, shelves, cooking hearth and storage tins.
box("Kitchen_counter", (3.05, 0.16, 1.00), (1.42, 2.45, 0.24), MATERIALS["concrete"], 0.035)
box("Kitchen_counter_front", (3.05, 0.18, 0.64), (1.35, 2.30, 0.55), MATERIALS["wood"], 0.02)
box("Kitchen_sink", (3.00, -0.10, 1.14), (0.68, 0.78, 0.08), MATERIALS["metal"], 0.035)
box("Kitchen_wall_shelf", (3.48, 2.24, 2.15), (0.65, 1.25, 0.13), MATERIALS["wood"], 0.02)
for i in range(3):
    cylinder(f"Kitchen_storage_tin_{i}", (3.0 + i * 0.36, 0.72, 1.36), 0.13, 0.36, MATERIALS["metal"], 16)

# Main room: low table, stools, woven basket and water jerrycans.
box("Living_room_low_table", (0.55, -0.82, 0.72), (1.30, 0.82, 0.12), MATERIALS["wood"], 0.025)
for x in (0.05, 1.05):
    for y in (-1.12, -0.52):
        box(f"Living_table_leg_{x}_{y}", (x, y, 0.48), (0.09, 0.09, 0.48), MATERIALS["wood"], 0.012)
for i, x in enumerate((0.05, 1.15)):
    cylinder(f"Woven_stool_{i}", (x, -1.80, 0.46), 0.25, 0.48, MATERIALS["wood"], 16)
for i, x in enumerate((-0.15, 0.37)):
    box(f"Water_jerrycan_{i}", (x, 2.55, 0.72), (0.34, 0.42, 0.60), MATERIALS["green"], 0.045)

# Veranda posts, roof framing and hand-formed corrugated iron roof.
for x in (-4.12, -1.45, 1.45, 4.12):
    for y in (-4.48, -5.26):
        box(f"Veranda_post_{x}_{y}", (x, y, 1.82), (0.14, 0.14, 3.18), MATERIALS["wood"], 0.018)
box("Veranda_front_beam", (0, -5.26, 3.36), (8.45, 0.16, 0.18), MATERIALS["wood"], 0.018)
box("Veranda_wall_beam", (0, -4.42, 3.43), (8.45, 0.14, 0.16), MATERIALS["wood"], 0.018)
corrugated_roof("Corrugated_iron_roof_east", 1)
corrugated_roof("Corrugated_iron_roof_west", -1)
for x in (-3.8, -1.9, 0, 1.9, 3.8):
    box(f"Roof_rafter_{x}", (x, 0, 3.86), (0.11, 8.30, 0.13), MATERIALS["wood"], 0.012)
box("Roof_ridge_cap", (0, 0, 5.18), (8.7, 0.18, 0.13), MATERIALS["metal"], 0.025)
for side in (-1, 1):
    box(f"Roof_fascia_{side}", (0, side * 4.06, 3.96), (8.70, 0.12, 0.22), MATERIALS["wood"], 0.015)

# Gutters and a visible rainwater downpipe.
cylinder("Front_gutter", (0, -4.12, 3.88), 0.08, 8.65, MATERIALS["metal"], 20).rotation_euler[1] = math.pi / 2
cylinder("Rainwater_downpipe", (4.22, -4.00, 2.15), 0.055, 3.30, MATERIALS["metal"], 16)

# Raised water tank and stand set behind the house.
for x in (2.75, 3.65):
    for y in (4.55, 5.45):
        box(f"Tank_stand_leg_{x}_{y}", (x, y, 1.40), (0.11, 0.11, 2.55), MATERIALS["wood"], 0.012)
box("Tank_stand_platform", (3.20, 5.00, 2.62), (1.18, 1.18, 0.14), MATERIALS["wood"], 0.025)
cylinder("Elevated_water_tank", (3.20, 5.00, 3.30), 0.58, 1.10, MATERIALS["green"], 32)
cylinder("Water_tank_lid", (3.20, 5.00, 3.88), 0.20, 0.06, MATERIALS["dark"], 20)

# Courtyard walls and a broad, unobstructed entrance on the front side.
wall_y, wall_z, wall_h = -7.05, 0.88, 1.72
for side in (-1, 1):
    box(f"Courtyard_side_wall_{side}", (side * 8.0, 0, wall_z), (0.22, 14.1, wall_h), MATERIALS["plaster"], 0.025)
box("Courtyard_rear_wall", (0, 7.0, wall_z), (16.1, 0.22, wall_h), MATERIALS["plaster"], 0.025)
for side in (-1, 1):
    box(f"Courtyard_front_wing_{side}", (side * 5.65, wall_y, wall_z), (4.7, 0.22, wall_h), MATERIALS["plaster"], 0.025)
for x in (-3.18, 3.18):
    box(f"Courtyard_gate_post_{x}", (x, wall_y - 0.02, 1.52), (0.26, 0.34, 2.96), MATERIALS["concrete"], 0.035)
for i in range(7):
    x = -2.65 + i * 0.88
    box(f"Open_courtyard_gate_slats_{i}", (x, wall_y - 0.11, 0.94), (0.11, 0.12, 1.60), MATERIALS["wood"], 0.012)
box("Courtyard_gate_top_rail", (0, wall_y - 0.11, 1.70), (5.95, 0.14, 0.12), MATERIALS["wood"], 0.012)

# Outdoor cooking corner, wash basin, firewood and a small shade bench.
box("Outdoor_cooking_hearth", (-5.85, -4.30, 0.28), (1.20, 0.90, 0.42), MATERIALS["concrete"], 0.04)
cylinder("Outdoor_cooking_pot", (-5.85, -4.30, 0.68), 0.31, 0.32, MATERIALS["dark"], 24)
for i in range(4):
    cylinder(f"Stacked_firewood_{i}", (-6.2 + i * 0.32, -5.75, 0.30), 0.09, 1.18, MATERIALS["wood"], 12).rotation_euler[1] = math.pi / 2
box("Courtyard_washstand", (5.95, -4.30, 0.77), (1.05, 0.72, 0.10), MATERIALS["wood"], 0.025)
for x in (5.55, 6.35):
    box(f"Washstand_leg_{x}", (x, -4.3, 0.38), (0.08, 0.08, 0.72), MATERIALS["wood"], 0.012)
cylinder("Courtyard_wash_basin", (5.95, -4.3, 0.90), 0.30, 0.12, MATERIALS["metal"], 24)
box("Veranda_bench_seat", (0, -5.65, 0.66), (2.25, 0.48, 0.14), MATERIALS["wood"], 0.025)
for x in (-0.92, 0.92):
    box(f"Veranda_bench_leg_{x}", (x, -5.65, 0.36), (0.12, 0.38, 0.58), MATERIALS["wood"], 0.018)

# Keep a clean asset-only scene in the .blend and exported GLB; preview-only elements stay out.
asset_meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
asset_triangles = sum(len(poly.vertices) - 2 for obj in asset_meshes for poly in obj.data.polygons)
if len(asset_meshes) < 70 or asset_triangles < 2000:
    raise RuntimeError(f"Unexpectedly sparse homestead: {len(asset_meshes)} meshes / {asset_triangles} triangles")

world = bpy.data.worlds.new("KivalaHomesteadPreviewWorld")
bpy.context.scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.28, 0.34, 0.38, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.45
sun_data = bpy.data.lights.new("KivalaHomesteadPreviewSun", "SUN")
sun = bpy.data.objects.new("KivalaHomesteadPreviewSun", sun_data)
bpy.context.collection.objects.link(sun)
sun.rotation_euler = (math.radians(27), math.radians(-18), math.radians(-28))
sun_data.energy = 2.0
camera_data = bpy.data.cameras.new("KivalaHomesteadPreviewCamera")
camera = bpy.data.objects.new("KivalaHomesteadPreviewCamera", camera_data)
bpy.context.collection.objects.link(camera)
camera.location = (17, -23, 16)
target = Vector((0, -0.2, 1.7))
camera.rotation_euler = (target - Vector(camera.location)).to_track_quat("-Z", "Y").to_euler()
camera_data.lens = 52
scene = bpy.context.scene
scene.camera = camera
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "MATERIAL"
scene.display.shading.show_shadows = True
scene.display.shading.show_cavity = True
scene.render.resolution_x = 1200
scene.render.resolution_y = 900
scene.render.resolution_percentage = 80
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = str(PREVIEW_PATH)

# Pack the PBR image sources so the editable Blender file and GLB are self-contained.
bpy.ops.file.pack_all()
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE_BLEND))
bpy.ops.render.render(write_still=True)
# Merge the detailed source pieces into one material-partitioned mesh for the runtime hero.
bpy.ops.object.select_all(action="DESELECT")
for obj in asset_meshes:
    obj.select_set(True)
bpy.context.view_layer.objects.active = asset_meshes[0]
bpy.ops.object.join()
hero = bpy.context.object
hero.name = "Kivala_Rural_Homestead_LOD0"
hero_triangles = sum(len(poly.vertices) - 2 for poly in hero.data.polygons)

# Create a modestly reduced distant model; material groups and overall silhouette remain intact.
lod1 = hero.copy()
lod1.data = hero.data.copy()
lod1.name = "Kivala_Rural_Homestead_LOD1"
bpy.context.collection.objects.link(lod1)
decimate = lod1.modifiers.new("Distant geometry reduction", "DECIMATE")
decimate.ratio = 0.64
bpy.context.view_layer.objects.active = lod1
bpy.ops.object.modifier_apply(modifier=decimate.name)
lod1_triangles = sum(len(poly.vertices) - 2 for poly in lod1.data.polygons)

export_options = {
    "export_format": "GLB",
    "use_selection": True,
    "export_apply": True,
    "export_materials": "EXPORT",
    "export_texcoords": True,
    "export_normals": True,
    "export_yup": True,
    "export_cameras": False,
    "export_lights": False,
}
bpy.ops.object.select_all(action="DESELECT")
lod1.select_set(True)
bpy.context.view_layer.objects.active = lod1
bpy.ops.export_scene.gltf(filepath=str(LOD1_PATH), **export_options)
bpy.ops.object.select_all(action="DESELECT")
hero.select_set(True)
bpy.context.view_layer.objects.active = hero
bpy.ops.export_scene.gltf(filepath=str(GLB_PATH), **export_options)

# Collision geometry leaves the central front and rear doorways clear.
collision_boxes = [
    ("Foundation", (0, 0.15, 0), (8.2, 0.30, 7.4)),
    ("LeftExteriorWall", (-3.98, 1.98, 0), (0.24, 3.16, 7.2)),
    ("RightExteriorWall", (3.98, 1.98, 0), (0.24, 3.16, 7.2)),
    ("FrontWallLeft", (-2.45, 1.98, -3.48), (3.1, 3.16, 0.24)),
    ("FrontWallRight", (2.45, 1.98, -3.48), (3.1, 3.16, 0.24)),
    ("RearWallLeft", (-2.45, 1.98, 3.48), (3.1, 3.16, 0.24)),
    ("RearWallRight", (2.45, 1.98, 3.48), (3.1, 3.16, 0.24)),
    ("BedroomPartitionWest", (-1.20, 1.88, 1.28), (0.16, 2.96, 4.25)),
    ("KitchenPartitionEast", (2.34, 1.88, 1.24), (0.16, 2.96, 4.12)),
]
scene_lines = [
    "[gd_scene load_steps=12 format=3]",
    "",
    '[ext_resource type="PackedScene" path="res://assets/architecture/rural_homestead/rural_homestead.glb" id="1_model"]',
    "",
]
for index, (name, _position, size) in enumerate(collision_boxes, start=1):
    scene_lines.extend((f'[sub_resource type="BoxShape3D" id="{name}Shape"]', f"size = Vector3({size[0]}, {size[1]}, {size[2]})", ""))
scene_lines.extend((
    '[node name="RuralHomestead" type="Node3D"]',
    'metadata/asset_id = "KYL-ARCH-RURAL-HOMESTEAD-001"',
    'metadata/entrance_clear_width_m = 1.8',
    "",
    '[node name="Visual" parent="." instance=ExtResource("1_model")] ',
    "",
    '[node name="Collision" type="StaticBody3D" parent="."]',
    "",
))
for name, position, _size in collision_boxes:
    scene_lines.extend((f'[node name="{name}" type="CollisionShape3D" parent="Collision"]', f"position = Vector3({position[0]}, {position[1]}, {position[2]})", f'shape = SubResource("{name}Shape")', ""))
SCENE_PATH.write_text("\n".join(scene_lines), encoding="utf-8")

manifest = {
    "asset_id": "KYL-ARCH-RURAL-HOMESTEAD-001",
    "name": "Kivala Rural Courtyard Homestead",
    "category": "architecture/residential/rural_homestead",
    "version": "1.0.0",
    "source_blend": "art_source/architecture/rural_homestead.blend",
    "godot_glb": "godot/assets/architecture/rural_homestead/rural_homestead.glb",
    "godot_scene": "godot/scenes/assets/rural_homestead.tscn",
    "preview": "godot/assets/architecture/rural_homestead/rural_homestead_preview.png",
    "dimensions_m": {"compound_width": 16.1, "compound_depth": 14.1, "house_width": 8.2, "house_depth": 7.4, "house_height": 5.2},
    "mesh_objects": len(asset_meshes),
    "triangles": asset_triangles,
    "materials": sorted(material.name for material in {slot.material for obj in asset_meshes for slot in obj.material_slots}),
    "texture_channels": ["basecolor", "normal", "roughness"],
    "texture_source": "Packed, reusable 256x256 PBR material library from KYL-ARCH-RURAL-MARKET-001",
    "features": ["open front entrance", "open rear service entrance", "entrance-clear courtyard gate", "walkable veranda", "accessible living room", "partitioned bedroom", "compact kitchen", "corrugated pitched roof", "raised rainwater tank", "stone courtyard wall", "outdoor cooking hearth", "washstand", "weathered timber details", "glazed windows", "interior furniture"],
    "collision": {"type": "StaticBody3D with BoxShape3D wall/floor pieces", "shape_count": len(collision_boxes), "doorways_clear": True},
    "lod": "LOD0 only; a reduced distant LOD remains outstanding",
    "rigging": "not applicable",
    "animation": "not applicable",
    "verification": "Source, preview, embedded PBR textures, GLB structure and scene collision contract verified by Blender export and tests/test_rural_homestead_asset.py; Godot runtime import/world placement still requires Godot 4.8 CLI/editor availability.",
    "known_limitations": ["No animated or interactive door", "No reduced LOD asset yet", "No live main-world placement yet", "Manual player traversal and target-hardware profiling remain outstanding", "No final art sign-off"],
}
MANIFEST_PATH.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
print("RURAL_HOMESTEAD_EXPORT_OK", json.dumps({"mesh_objects": len(asset_meshes), "triangles": asset_triangles, "materials": len(manifest["materials"]), "glb_bytes": GLB_PATH.stat().st_size}))

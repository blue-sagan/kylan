import bpy, os
from mathutils import Vector
SRC = r'C:\KYLAN\art_source\wildlife\animated_cc0\african_elephant_animated_cc0.glb'
BLEND = r'C:\KYLAN\art_source\wildlife\animated_cc0\african_elephant_cc0_production.blend'
GLB = r'C:\KYLAN\godot\assets\wildlife\large_mammals\african_elephant\african_elephant_cc0_animated_lods.glb'
PREVIEW = r'C:\KYLAN\godot\assets\wildlife\large_mammals\african_elephant\african_elephant_cc0_production_preview.png'
# Start clean and import the original CC0 rigged/animated GLB.
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=SRC)
armature = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
mesh = next(o for o in bpy.context.scene.objects if o.type == 'MESH' and o.name == 'African Elephant')
# Remove the hidden helper sphere from the published model; the Godot scene supplies its own collision.
for obj in list(bpy.context.scene.objects):
    if obj.type == 'MESH' and obj != mesh:
        bpy.data.objects.remove(obj, do_unlink=True)
# Tint the embedded skin base-colour map to a natural African elephant grey while retaining its detail.
import numpy as np
skin_image = bpy.data.images.get('African Elephant_color')
if skin_image is not None:
    pixels = np.asarray(skin_image.pixels[:], dtype=np.float32).reshape((-1, 4))
    pixels[:, 0] *= 0.56
    pixels[:, 1] *= 0.58
    pixels[:, 2] *= 0.60
    skin_image.pixels[:] = pixels.reshape(-1)
    skin_image.update()
    skin_image.pack()
# The source rig is already in a useful real-world scale: the chest/shoulder bone is about 3 m high.
root = bpy.data.objects.new('AfricanElephant_CC0_Root', None)
bpy.context.collection.objects.link(root)
world_matrix = armature.matrix_world.copy()
armature.parent = root
armature.matrix_world = world_matrix
bpy.context.view_layer.update()
mesh_height = mesh.dimensions.z
chest = armature.data.bones.get('Chest')
shoulder_height = chest.tail_local.z if chest else mesh_height * 0.72
print('SOURCE_MESH_HEIGHT_M', round(mesh_height, 3), 'SHOULDER_REFERENCE_M', round(shoulder_height, 3), 'SCALE', tuple(root.scale))
print('SOURCE_TRIANGLES', sum(max(0, len(p.vertices)-2) for p in mesh.data.polygons), 'BONES', len(armature.data.bones), 'ACTIONS', [a.name for a in bpy.data.actions])
# Create two skinned LOD copies. Decimate is applied before the Armature modifier to retain weights.
def make_lod(source, name, ratio):
    lod = source.copy()
    lod.data = source.data.copy()
    lod.name = name
    lod.data.name = name + '_Mesh'
    bpy.context.collection.objects.link(lod)
    world = source.matrix_world.copy()
    lod.parent = armature
    lod.matrix_world = world
    dec = lod.modifiers.new(name + '_Decimate', 'DECIMATE')
    dec.ratio = ratio
    bpy.context.view_layer.objects.active = lod
    lod.select_set(True)
    # Keep the decimator ahead of the armature modifier.
    while lod.modifiers.find(dec.name) > 0:
        bpy.ops.object.modifier_move_up(modifier=dec.name)
    bpy.ops.object.modifier_apply(modifier=dec.name)
    lod.select_set(False)
    return lod
lod1 = make_lod(mesh, 'African Elephant LOD1', 0.50)
lod2 = make_lod(mesh, 'African Elephant LOD2', 0.22)
tri0 = sum(max(0, len(p.vertices)-2) for p in mesh.data.polygons)
tri1 = sum(max(0, len(p.vertices)-2) for p in lod1.data.polygons)
tri2 = sum(max(0, len(p.vertices)-2) for p in lod2.data.polygons)
print('LOD_TRIANGLES', tri0, tri1, tri2)
# Give the clips stable names that the KYLAN wildlife controller can address.
for action in bpy.data.actions:
    if not action.name.startswith('Elephant_'):
        action.name = 'Elephant_' + action.name
# Remove any import helper meshes not part of the elephant hierarchy.
allowed_meshes = {mesh, lod1, lod2}
for obj in list(bpy.data.objects):
    if obj.type == 'MESH' and obj not in allowed_meshes:
        bpy.data.objects.remove(obj, do_unlink=True)
# Pack every image before export so the GLB is self-contained on another machine.
bpy.ops.file.pack_all()
# Export the model, its skeleton, all three LOD meshes and all 11 actions in one GLB.
for obj in bpy.context.scene.objects:
    obj.select_set(False)
for obj in [root, armature, mesh, lod1, lod2]:
    obj.select_set(True)
bpy.context.view_layer.objects.active = armature
bpy.ops.export_scene.gltf(
    filepath=GLB, export_format='GLB', use_selection=True,
    export_animations=True, export_skins=True, export_morph=True,
    export_animation_mode='ACTIONS', export_nla_strips=False,
    export_keep_originals=False, export_apply=False,
    export_image_format='AUTO'
)
# Hide the LOD copies only for the Blender QA render; they remain in the exported GLB and source.
lod1.hide_render = True
lod2.hide_render = True
# QA ground and soft studio lighting.
bpy.ops.mesh.primitive_plane_add(size=100, location=(0,0,0))
ground = bpy.context.object
ground.name = 'QA_Ground'
gmat = bpy.data.materials.new('QA_Ground_Material')
gmat.use_nodes = True
gmat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.25,0.27,0.23,1)
gmat.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 0.95
ground.data.materials.append(gmat)
points = [mesh.matrix_world @ Vector(corner) for corner in mesh.bound_box]
minimum = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
maximum = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
center = (minimum + maximum) * 0.5
height = max(1.0, maximum.z-minimum.z)
bpy.ops.object.camera_add(location=center + Vector((height*1.35,-height*2.2,height*0.82)))
cam = bpy.context.object
cam.name = 'QA_Camera'
cam.rotation_euler = (center-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.lens = 52
bpy.context.scene.camera = cam
for name, location, power, size in [('Key',(height,-height*1.4,height*2.3),1500,5.0),('Fill',(-height*1.6,-height*0.4,height*1.1),1100,4.0),('Rim',(0,height*1.7,height*2.0),1300,4.0)]:
    bpy.ops.object.light_add(type='AREA', location=location)
    light = bpy.context.object
    light.name = 'QA_'+name
    light.data.energy = power
    light.data.shape = 'DISK'
    light.data.size = size
    light.rotation_euler = (center-light.location).to_track_quat('-Z','Y').to_euler()
world = bpy.data.worlds.new('QA_World') if not bpy.data.worlds else bpy.data.worlds[0]
world.use_nodes = True
world.node_tree.nodes['Background'].inputs['Color'].default_value = (0.32,0.36,0.40,1)
world.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.35
bpy.context.scene.world = world
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 8
scene.cycles.use_denoising = True
scene.render.resolution_x = 900
scene.render.resolution_y = 700
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = PREVIEW
scene.view_settings.view_transform = 'AgX'
scene.frame_set(1)
# Save editable Blender source and render the hero model only.
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
bpy.ops.render.render(write_still=True)
print('PRODUCTION_BLEND', BLEND)
print('PRODUCTION_GLB', GLB)
print('PRODUCTION_PREVIEW', PREVIEW)
print('PRODUCTION_LOD_TRIANGLES', tri0, tri1, tri2)

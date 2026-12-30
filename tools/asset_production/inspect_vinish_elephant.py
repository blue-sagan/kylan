import bpy, os, math
from mathutils import Vector
SRC = r'C:\KYLAN\art_source\wildlife\vinish_wildlife_ccby4\wildlife\elephant.glb'
BLEND = r'C:\KYLAN\art_source\wildlife\african_elephant_vinish.blend'
PREVIEW = r'C:\KYLAN\godot\assets\wildlife\large_mammals\african_elephant\african_elephant_vinish_preview.png'
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=SRC)
mesh_objects = [o for o in bpy.context.scene.objects if o.type == 'MESH']
triangles = sum(sum(max(0, len(p.vertices)-2) for p in o.data.polygons) for o in mesh_objects)
print('VINISH_ELEPHANT_MESHES', len(mesh_objects), 'TRIANGLES', triangles)
for o in bpy.context.scene.objects:
    if o.type in {'MESH','EMPTY','ARMATURE'}:
        print('NODE', o.name, o.type, 'LOCATION', tuple(round(v,3) for v in o.location), 'DIMS', tuple(round(v,3) for v in o.dimensions))
for action in bpy.data.actions:
    print('ACTION', action.name, 'FRAME_RANGE', tuple(round(v,2) for v in action.frame_range))
for mat in bpy.data.materials:
    if mat.use_nodes:
        imgs = [n.image for n in mat.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image]
        if imgs:
            print('MATERIAL', mat.name, 'TEXTURES', [(i.name, tuple(i.size)) for i in imgs])
# Ground and soft studio lighting for the source inspection render.
bpy.ops.mesh.primitive_plane_add(size=100, location=(0,0,0))
ground = bpy.context.object
ground.name = 'QA_Ground'
mat = bpy.data.materials.new('QA_Ground_Material')
mat.diffuse_color = (0.28,0.27,0.23,1)
mat.use_nodes = True
bs = mat.node_tree.nodes.get('Principled BSDF')
bs.inputs['Base Color'].default_value = (0.28,0.27,0.23,1)
bs.inputs['Roughness'].default_value = 0.95
ground.data.materials.append(mat)
# Camera target uses the imported model bounds, not guessed coordinates.
points = [o.matrix_world @ Vector(corner) for o in mesh_objects for corner in o.bound_box]
minimum = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
maximum = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
center = (minimum + maximum) * 0.5
height = max(1.0, maximum.z-minimum.z)
cam_location = center + Vector((height*1.45, -height*2.3, height*0.9))
bpy.ops.object.camera_add(location=cam_location)
cam = bpy.context.object
cam.name = 'QA_Camera'
direction = center - cam.location
cam.rotation_euler = direction.to_track_quat('-Z','Y').to_euler()
cam.data.lens = 52
bpy.context.scene.camera = cam
for name, location, power, size in [('Key',(height,-height*1.4,height*2.3),2200,5.0),('Fill',(-height*1.6,-height*0.4,height*1.1),1500,4.0),('Rim',(0,height*1.7,height*2.0),1900,4.0)]:
    bpy.ops.object.light_add(type='AREA', location=location)
    light=bpy.context.object
    light.name='QA_'+name
    light.data.energy=power
    light.data.shape='DISK'
    light.data.size=size
    light.rotation_euler=(center-light.location).to_track_quat('-Z','Y').to_euler()
world=bpy.data.worlds.new('QA_World') if not bpy.data.worlds else bpy.data.worlds[0]
world.use_nodes=True
world.node_tree.nodes['Background'].inputs['Color'].default_value=(0.32,0.36,0.40,1)
world.node_tree.nodes['Background'].inputs['Strength'].default_value=0.55
bpy.context.scene.world=world
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=8
scene.cycles.use_denoising=True
scene.render.resolution_x=900
scene.render.resolution_y=700
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.filepath=PREVIEW
scene.view_settings.view_transform='AgX'
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
bpy.ops.render.render(write_still=True)
print('VINISH_SOURCE_BLEND', BLEND)
print('VINISH_PREVIEW', PREVIEW)
print('VINISH_TRIANGLES', triangles)

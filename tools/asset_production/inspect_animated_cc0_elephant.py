import bpy, os
from mathutils import Vector
SRC = r'C:\KYLAN\art_source\wildlife\animated_cc0\african_elephant_animated_cc0.glb'
BLEND = r'C:\KYLAN\art_source\wildlife\animated_cc0\african_elephant_animated_cc0.blend'
PREVIEW = r'C:\KYLAN\godot\assets\wildlife\large_mammals\african_elephant\african_elephant_cc0_preview.png'
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=SRC)
imported = [o for o in bpy.context.scene.objects if o.type not in {'CAMERA','LIGHT'}]
mesh_objects = [o for o in imported if o.type == 'MESH']
armatures = [o for o in imported if o.type == 'ARMATURE']
triangles = sum(sum(max(0, len(p.vertices)-2) for p in o.data.polygons) for o in mesh_objects)
print('CC0_MESHES',len(mesh_objects),'TRIANGLES',triangles,'ARMATURES',len(armatures))
for arm in armatures:
    print('ARMATURE',arm.name,'BONES',len(arm.data.bones),'BONE_NAMES',[b.name for b in arm.data.bones])
for action in bpy.data.actions:
    print('ACTION',action.name,'FRAME_RANGE',tuple(round(v,2) for v in action.frame_range))
for obj in imported:
    if obj.type in {'MESH','ARMATURE','EMPTY'}:
        print('NODE',obj.name,obj.type,'PARENT',obj.parent.name if obj.parent else None,'LOC',tuple(round(v,3) for v in obj.location))
# Put the complete imported hierarchy under one scale root, preserving all transforms and animation.
root=bpy.data.objects.new('AfricanElephant_CC0_Root',None)
bpy.context.collection.objects.link(root)
for obj in imported:
    if obj.parent is None:
        world_matrix=obj.matrix_world.copy()
        obj.parent=root
        obj.matrix_world=world_matrix
points=[o.matrix_world @ Vector(corner) for o in mesh_objects for corner in o.bound_box]
min_z=min(p.z for p in points); max_z=max(p.z for p in points)
source_height=max_z-min_z
scale_factor=3.0/max(source_height,0.001)
root.scale=(scale_factor,scale_factor,scale_factor)
root.location.z=-min_z*scale_factor
bpy.context.view_layer.update()
print('SOURCE_HEIGHT_M',round(source_height,3),'SCALE_FACTOR',round(scale_factor,4),'TARGET_HEIGHT_M',3.0)
# QA ground and studio.
bpy.ops.mesh.primitive_plane_add(size=100,location=(0,0,0))
ground=bpy.context.object; ground.name='QA_Ground'
gmat=bpy.data.materials.new('QA_Ground_Material'); gmat.diffuse_color=(0.25,0.27,0.23,1); gmat.use_nodes=True
gmat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(0.25,0.27,0.23,1)
gmat.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=0.95
ground.data.materials.append(gmat)
points=[o.matrix_world @ Vector(corner) for o in mesh_objects for corner in o.bound_box]
minimum=Vector((min(p.x for p in points),min(p.y for p in points),min(p.z for p in points)))
maximum=Vector((max(p.x for p in points),max(p.y for p in points),max(p.z for p in points)))
center=(minimum+maximum)*0.5;height=max(1.0,maximum.z-minimum.z)
bpy.ops.object.camera_add(location=center+Vector((height*1.35,-height*2.2,height*0.82)))
cam=bpy.context.object;cam.name='QA_Camera';cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=52;bpy.context.scene.camera=cam
for name,location,power,size in [('Key',(height,-height*1.4,height*2.3),2100,5.0),('Fill',(-height*1.6,-height*0.4,height*1.1),1500,4.0),('Rim',(0,height*1.7,height*2.0),1800,4.0)]:
    bpy.ops.object.light_add(type='AREA',location=location);light=bpy.context.object;light.name='QA_'+name;light.data.energy=power;light.data.shape='DISK';light.data.size=size;light.rotation_euler=(center-light.location).to_track_quat('-Z','Y').to_euler()
world=bpy.data.worlds.new('QA_World') if not bpy.data.worlds else bpy.data.worlds[0];world.use_nodes=True;world.node_tree.nodes['Background'].inputs['Color'].default_value=(0.32,0.36,0.40,1);world.node_tree.nodes['Background'].inputs['Strength'].default_value=0.55;bpy.context.scene.world=world
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=8;scene.cycles.use_denoising=True;scene.render.resolution_x=900;scene.render.resolution_y=700;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.filepath=PREVIEW;scene.view_settings.view_transform='AgX';scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
bpy.ops.render.render(write_still=True)
print('CC0_SOURCE_BLEND',BLEND)
print('CC0_PREVIEW',PREVIEW)
print('CC0_TRIANGLES',triangles)

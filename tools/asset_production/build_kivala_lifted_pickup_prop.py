import bpy, os
from mathutils import Vector
SRC=r'C:\KYLAN\art_source\vehicles\mint_cc0\lifted_pickup_truck.glb'
OUT=r'C:\KYLAN\godot\assets\vehicles\kivala_lifted_pickup\kivala_lifted_pickup.glb'
BLEND=r'C:\KYLAN\art_source\vehicles\kivala_lifted_pickup_source.blend'
PREVIEW=r'C:\KYLAN\godot\assets\vehicles\kivala_lifted_pickup_preview.png'
os.makedirs(os.path.dirname(OUT),exist_ok=True)
os.makedirs(os.path.dirname(PREVIEW),exist_ok=True)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=SRC)
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
root=bpy.data.objects.new('KivalaLiftedPickup_Root',None); bpy.context.collection.objects.link(root)
world=mesh.matrix_world.copy(); mesh.parent=root; mesh.matrix_world=world
root.scale=(2.4,2.4,2.4); root.location.z=1.12
bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
bpy.ops.object.select_all(action='DESELECT'); root.select_set(True); mesh.select_set(True); bpy.context.view_layer.objects.active=root
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_texcoords=True,export_normals=True,export_cameras=False,export_lights=False)
# Preview render.
bpy.ops.object.select_all(action='DESELECT')
mesh.select_set(True); bpy.context.view_layer.objects.active=mesh
pts=[mesh.matrix_world @ Vector(c) for c in mesh.bound_box]
minimum=Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts)))
maximum=Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)))
center=(minimum+maximum)*0.5
height=max(1.0,maximum.z-minimum.z)
bpy.ops.mesh.primitive_plane_add(size=100,location=(0,0,0)); ground=bpy.context.object; ground.name='QA_Ground'
gmat=bpy.data.materials.new('QA_Ground_Material'); gmat.use_nodes=True
gmat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(0.24,0.26,0.22,1)
gmat.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=0.94
ground.data.materials.append(gmat)
bpy.ops.object.camera_add(location=center+Vector((height*2.4,-height*3.2,height*1.6)))
cam=bpy.context.object; cam.name='QA_Camera'; cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler(); cam.data.lens=52; bpy.context.scene.camera=cam
for name,loc,power,size in [('Key',(height*1.5,-height*2.0,height*3.0),2600,5.0),('Fill',(-height*2.0,-height*0.4,height*1.5),1500,4.0),('Rim',(0,height*2.5,height*2.5),2100,4.0)]:
 bpy.ops.object.light_add(type='AREA',location=loc); light=bpy.context.object; light.name='QA_'+name; light.data.energy=power; light.data.shape='DISK'; light.data.size=size; light.rotation_euler=(center-light.location).to_track_quat('-Z','Y').to_euler()
world=bpy.data.worlds.new('QA_World') if not bpy.data.worlds else bpy.data.worlds[0]; world.use_nodes=True
world.node_tree.nodes['Background'].inputs['Color'].default_value=(0.3,0.34,0.38,1)
world.node_tree.nodes['Background'].inputs['Strength'].default_value=0.45
scene=bpy.context.scene; scene.world=world; scene.render.engine='CYCLES'; scene.cycles.device='CPU'; scene.cycles.samples=16; scene.cycles.use_denoising=True
scene.render.resolution_x=1000; scene.render.resolution_y=720; scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'; scene.render.filepath=PREVIEW; scene.view_settings.view_transform='AgX'
bpy.ops.render.render(write_still=True)
print('EXPORTED',OUT,'BYTES',os.path.getsize(OUT))
print('SAVED_BLEND',BLEND)
print('SAVED_PREVIEW',PREVIEW)
print('BOUNDS',tuple(round(v,3) for v in (maximum-minimum)))

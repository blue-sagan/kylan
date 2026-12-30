import bpy, os
from mathutils import Vector
SRC=r'C:\KYLAN\art_source\vehicles\mint_cc0\silver_luxury_suv.glb'
OUTDIR=r'C:\KYLAN\godot\assets\vehicles\kivala_executive_suv'
BLEND=r'C:\KYLAN\art_source\vehicles\kivala_executive_suv_source.blend'
PREVIEW=r'C:\KYLAN\godot\assets\vehicles\kivala_executive_suv_preview.png'
os.makedirs(OUTDIR,exist_ok=True); os.makedirs(os.path.dirname(PREVIEW),exist_ok=True)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=SRC)
source_mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.ops.object.select_all(action='DESELECT'); source_mesh.select_set(True); bpy.context.view_layer.objects.active=source_mesh
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
try: bpy.ops.mesh.merge_by_distance(distance=0.0005)
except: bpy.ops.mesh.remove_doubles(threshold=0.0005)
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
parts=[o for o in bpy.context.scene.objects if o.type=='MESH']
if len(parts)!=5:
 raise RuntimeError('Expected 5 disconnected vehicle parts (body + 4 wheels), found '+str(len(parts)))
parts.sort(key=lambda o:len(o.data.polygons),reverse=True)
body=parts[0]; wheels=parts[1:]
if any(len(o.data.polygons)<800 for o in wheels):
 raise RuntimeError('Wheel island geometry unexpectedly small')
# Keep the original full-vehicle source and all separated components in the editable .blend.
for o in parts: o.name='SUV_Body' if o==body else 'SUV_Wheel_'+str(wheels.index(o)+1)
# Save the full separated source before preparing export collections.
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
def export_one(obj,path):
 bpy.ops.object.select_all(action='DESELECT'); obj.select_set(True); bpy.context.view_layer.objects.active=obj
 bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_texcoords=True,export_normals=True,export_cameras=False,export_lights=False)
 print('EXPORTED',path,os.path.getsize(path))
# Full-detail body.
export_one(body,os.path.join(OUTDIR,'kivala_executive_suv_body.glb'))
# Body LOD.
body_lod=body.copy(); body_lod.data=body.data.copy(); bpy.context.collection.objects.link(body_lod); body_lod.name='SUV_Body_LOD1'
mod=body_lod.modifiers.new('LOD_Decimate','DECIMATE'); mod.ratio=0.55
bpy.context.view_layer.objects.active=body_lod; bpy.ops.object.modifier_apply(modifier=mod.name)
export_one(body_lod,os.path.join(OUTDIR,'kivala_executive_suv_body_lod1.glb'))
# Choose one complete wheel, center its geometry at the pivot, and export reusable wheel geometry.
wheel=wheels[0].copy(); wheel.data=wheels[0].data.copy(); bpy.context.collection.objects.link(wheel); wheel.name='SUV_Wheel_Reusable'
bpy.context.view_layer.objects.active=wheel; wheel.select_set(True)
bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY',center='BOUNDS')
wheel.location=(0,0,0)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
export_one(wheel,os.path.join(OUTDIR,'kivala_executive_suv_wheel.glb'))
wheel_lod=wheel.copy(); wheel_lod.data=wheel.data.copy(); bpy.context.collection.objects.link(wheel_lod); wheel_lod.name='SUV_Wheel_LOD1'
mod=wheel_lod.modifiers.new('LOD_Decimate','DECIMATE'); mod.ratio=0.6
bpy.context.view_layer.objects.active=wheel_lod; bpy.ops.object.modifier_apply(modifier=mod.name)
export_one(wheel_lod,os.path.join(OUTDIR,'kivala_executive_suv_wheel_lod1.glb'))
# Render full vehicle in studio lighting, scale to 4.75 m long.
for o in parts:
 o.scale=(2.5,2.5,2.5)
 o.location.z += 0.95
bpy.context.view_layer.update()
# The wheels in source are disconnected islands; position and scale the source parts for a composed full car.
pts=[o.matrix_world @ Vector(c) for o in parts for c in o.bound_box]
minimum=Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts)))
maximum=Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)))
center=(minimum+maximum)*0.5; height=max(1.0,maximum.z-minimum.z)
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
world.node_tree.nodes['Background'].inputs['Color'].default_value=(0.3,0.34,0.38,1); world.node_tree.nodes['Background'].inputs['Strength'].default_value=0.45
scene=bpy.context.scene; scene.world=world; scene.render.engine='CYCLES'; scene.cycles.device='CPU'; scene.cycles.samples=16; scene.cycles.use_denoising=True
scene.render.resolution_x=1000; scene.render.resolution_y=720; scene.render.resolution_percentage=100; scene.render.image_settings.file_format='PNG'; scene.render.filepath=PREVIEW; scene.view_settings.view_transform='AgX'
bpy.ops.render.render(write_still=True)
print('SAVED_BLEND',BLEND); print('SAVED_PREVIEW',PREVIEW); print('BOUNDS',tuple(round(v,3) for v in (maximum-minimum)))

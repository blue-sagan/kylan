import bpy, os
from mathutils import Vector
SRC=r'C:\KYLAN\art_source\vehicles\mint_cc0\military_utility_4x4.glb'
OUT=r'C:\KYLAN\godot\assets\vehicles\kivala_armoured_utility_4x4_side.png'
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=SRC)
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
root=bpy.data.objects.new('Root',None); bpy.context.collection.objects.link(root); wm=mesh.matrix_world.copy(); mesh.parent=root; mesh.matrix_world=wm; root.scale=(2.3,2.3,2.3); root.location.z=1.173; bpy.context.view_layer.update()
bpy.ops.mesh.primitive_plane_add(size=100,location=(0,0,0)); ground=bpy.context.object; gm=bpy.data.materials.new('Ground'); gm.use_nodes=True; gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(0.24,0.26,0.22,1); ground.data.materials.append(gm)
center=Vector((0,0,1.17))
bpy.ops.object.camera_add(location=(8,0,3.4)); cam=bpy.context.object; cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler(); cam.data.type='ORTHO'; cam.data.ortho_scale=7.0; bpy.context.scene.camera=cam
for name,loc,power in [('Key',(0,-2,7),2400),('Fill',(4,4,4),1400)]:
 bpy.ops.object.light_add(type='AREA',location=loc); l=bpy.context.object; l.data.energy=power; l.data.size=5; l.rotation_euler=(center-l.location).to_track_quat('-Z','Y').to_euler()
sc=bpy.context.scene; sc.render.engine='BLENDER_EEVEE_NEXT'; sc.render.resolution_x=1200; sc.render.resolution_y=700; sc.render.resolution_percentage=100; sc.render.image_settings.file_format='PNG'; sc.render.filepath=OUT; sc.view_settings.view_transform='AgX'; bpy.ops.render.render(write_still=True); print('SAVED',OUT)

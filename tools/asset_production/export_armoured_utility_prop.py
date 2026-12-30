import bpy, os
SRC=r'C:\KYLAN\art_source\vehicles\mint_cc0\military_utility_4x4.glb'
OUT=r'C:\KYLAN\godot\assets\vehicles\kivala_armoured_utility_4x4\kivala_armoured_utility_4x4.glb'
BLEND=r'C:\KYLAN\art_source\vehicles\kivala_armoured_utility_4x4_source.blend'
os.makedirs(os.path.dirname(OUT),exist_ok=True)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=SRC)
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
root=bpy.data.objects.new('KivalaArmouredUtility4x4_Root',None); bpy.context.collection.objects.link(root)
world=mesh.matrix_world.copy(); mesh.parent=root; mesh.matrix_world=world
for obj in [o for o in bpy.context.scene.objects if o.type=='MESH' and o != mesh]:
 world=obj.matrix_world.copy(); obj.parent=root; obj.matrix_world=world
root.scale=(2.3,2.3,2.3); root.location.z=1.173
bpy.context.view_layer.update()
# Keep the original PBR texture/material setup; export a standalone glTF 2.0 binary.
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
bpy.ops.object.select_all(action='DESELECT'); root.select_set(True); mesh.select_set(True); bpy.context.view_layer.objects.active=root
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_texcoords=True,export_normals=True,export_cameras=False,export_lights=False)
print('EXPORTED',OUT,'BYTES',os.path.getsize(OUT))

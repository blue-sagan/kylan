import bpy, os
BASE=r'C:\KYLAN\art_source\wildlife\vinish_wildlife_ccby4\wildlife'
OUT=r'C:\KYLAN\art_source\wildlife\vinish_wildlife_ccby4\blender_sources'
os.makedirs(OUT,exist_ok=True)
for species in ['giraffe','zebra','rhino','hippo']:
 bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=os.path.join(BASE,species+'.glb'))
 path=os.path.join(OUT,species+'_source.blend')
 bpy.ops.wm.save_as_mainfile(filepath=path)
 print('SAVED_SOURCE_BLEND',species,path)

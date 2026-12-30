import bpy
source=r"C:\KYLAN\art_source\architecture\kivala_agricultural_produce_depot.blend"
out=r"C:\KYLAN\godot\assets\architecture\kivala_produce_depot\kivala_agricultural_produce_depot_lod1.glb"
bpy.ops.wm.open_mainfile(filepath=source)
drop_tokens=("Roller shutter slat","Roof seam","Silo support foot","Fan grille","Yard lane marking","Depot fence rail","Loading bay number","Bay one number","Bay two number")
for obj in list(bpy.context.scene.objects):
    if obj.type=="MESH" and any(token in obj.name for token in drop_tokens):
        bpy.data.objects.remove(obj,do_unlink=True)
for material in list(bpy.data.materials):
    selected=[obj for obj in bpy.context.scene.objects if obj.type=="MESH" and material in list(obj.data.materials)]
    if not selected:continue
    bpy.ops.object.select_all(action='DESELECT')
    for obj in selected:obj.select_set(True)
    bpy.context.view_layer.objects.active=selected[0]
    bpy.ops.object.join()
    selected[0].name="LOD1_"+material.name
    selected[0].data.name=selected[0].name+"_Mesh"
bpy.ops.object.select_all(action='DESELECT')
meshes=[obj for obj in bpy.context.scene.objects if obj.type=="MESH"]
for obj in meshes:obj.select_set(True)
bpy.context.view_layer.objects.active=meshes[0]
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',use_selection=True,export_apply=True)
print("KYLAN_PRODUCE_DEPOT_LOD1_EXPORT_OK",len(meshes),out)

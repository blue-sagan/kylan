import bpy
source=r"C:\KYLAN\art_source\architecture\kivala_regional_bus_terminal.blend"
out=r"C:\KYLAN\godot\assets\architecture\kivala_bus_terminal\kivala_regional_bus_terminal_lod1.glb"
bpy.ops.wm.open_mainfile(filepath=source)
drop=("Queue rail post","Taxi stand lane marking","Bench leg","PA speaker pole")
for obj in list(bpy.context.scene.objects):
    if obj.type=="MESH" and any(x in obj.name for x in drop):
        bpy.data.objects.remove(obj,do_unlink=True)
for material in list(bpy.data.materials):
    selected=[o for o in bpy.context.scene.objects if o.type=="MESH" and material in list(o.data.materials)]
    if not selected:continue
    bpy.ops.object.select_all(action="DESELECT")
    for obj in selected:obj.select_set(True)
    bpy.context.view_layer.objects.active=selected[0]
    bpy.ops.object.join()
    selected[0].name="LOD1_"+material.name
    selected[0].data.name=selected[0].name+"_Mesh"
bpy.ops.object.select_all(action="DESELECT")
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
for o in meshes:o.select_set(True)
bpy.context.view_layer.objects.active=meshes[0]
bpy.ops.export_scene.gltf(filepath=out,export_format="GLB",use_selection=True,export_apply=True)
print("KYLAN_BUS_TERMINAL_LOD1_EXPORT_OK",len(meshes),out)

import bpy, os
source=r"C:\KYLAN\art_source\architecture\kivala_community_health_centre.blend"
out=r"C:\KYLAN\godot\assets\architecture\kivala_health_centre\kivala_community_health_centre_lod1.glb"
bpy.ops.wm.open_mainfile(filepath=source)
# Remove very small trim, labels, grilles and repeated micro-details from the distant representation.
drop_tokens=(
    "Roof standing seam", "Window security grille", "Window centre mullion",
    "Window horizontal mullion", "Door pull handle", "Ramp edge tactile strip",
    "Entrance anti-slip marker", "Solar cell divider", "Tap spout",
    "Waiting bench leg", "Opening hours board", "Clinic hours lettering"
)
for obj in list(bpy.context.scene.objects):
    if obj.type=="MESH" and any(token in obj.name for token in drop_tokens):
        bpy.data.objects.remove(obj,do_unlink=True)
# Batch static geometry by material to reduce distant draw calls.
materials=list(bpy.data.materials)
for material in materials:
    selected=[obj for obj in bpy.context.scene.objects if obj.type=="MESH" and material in list(obj.data.materials)]
    if not selected:
        continue
    bpy.ops.object.select_all(action='DESELECT')
    for obj in selected: obj.select_set(True)
    active=selected[0]
    bpy.context.view_layer.objects.active=active
    bpy.ops.object.join()
    active.name="LOD1_"+material.name
    active.data.name=active.name+"_Mesh"
# Export only the batched mesh representation; source blend remains unchanged.
bpy.ops.object.select_all(action='DESELECT')
meshes=[obj for obj in bpy.context.scene.objects if obj.type=="MESH"]
for obj in meshes: obj.select_set(True)
bpy.context.view_layer.objects.active=meshes[0]
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',use_selection=True,export_apply=True)
print("KYLAN_HEALTH_CENTRE_LOD1_EXPORT_OK",len(meshes),out)

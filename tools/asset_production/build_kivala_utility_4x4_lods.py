import bpy, os, json
ROOT=r"C:\KYLAN"
SRC=os.path.join(ROOT,"art_source","vehicles","kivala_utility_4x4.blend")
OUT=os.path.join(ROOT,"godot","assets","vehicles","kivala_utility_4x4")
def export_selected(objects,path):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:ob.select_set(True);bpy.context.view_layer.objects.active=ob
    bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
def optimize_and_export(objects,path,ratio,center=None):
    if center is not None:
        for ob in objects:ob.location-=center
    for ob in objects:
        bpy.ops.object.select_all(action="DESELECT");ob.select_set(True);bpy.context.view_layer.objects.active=ob
        for mod in list(ob.modifiers):bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:ob.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join()
    joined=bpy.context.object
    dec=joined.modifiers.new("LOD_reduction","DECIMATE");dec.ratio=ratio
    bpy.ops.object.modifier_apply(modifier=dec.name)
    tris=sum(len(p.vertices)-2 for p in joined.data.polygons)
    bpy.ops.object.select_all(action="DESELECT");joined.select_set(True);bpy.context.view_layer.objects.active=joined
    export_selected([joined],path)
    return tris
# Body LOD1.
bpy.ops.wm.open_mainfile(filepath=SRC)
body=[o for o in bpy.context.scene.objects if o.type=="MESH" and not o.name.startswith("WHEEL_") and o.name!="PREVIEW_GROUND"]
body_tri=optimize_and_export(body,os.path.join(OUT,"kivala_utility_4x4_body_lod1.glb"),0.52)
# Re-open source for wheel LOD1 and center the reusable front-left wheel.
bpy.ops.wm.open_mainfile(filepath=SRC)
wheel=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name.startswith("WHEEL_FL_")]
wheel_tri=optimize_and_export(wheel,os.path.join(OUT,"kivala_utility_4x4_wheel_lod1.glb"),0.62,center=__import__("mathutils").Vector((-0.96,1.45,0.43)))
manifest_path=os.path.join(OUT,"asset_manifest.json")
m=json.load(open(manifest_path,encoding="utf-8"))
m["body_lod1_glb"]="godot/assets/vehicles/kivala_utility_4x4/kivala_utility_4x4_body_lod1.glb"
m["wheel_lod1_glb"]="godot/assets/vehicles/kivala_utility_4x4/kivala_utility_4x4_wheel_lod1.glb"
m["body_lod1_triangles"]=body_tri;m["wheel_lod1_triangles"]=wheel_tri
m["lod"]="Body LOD1 52% decimation; wheel LOD1 62% decimation; Godot switch distance pending"
with open(manifest_path,"w",encoding="utf-8") as f:json.dump(m,f,indent=2)
print("KIVALA_4X4_LOD1_OK",json.dumps({"body_lod1_triangles":body_tri,"wheel_lod1_triangles":wheel_tri}))

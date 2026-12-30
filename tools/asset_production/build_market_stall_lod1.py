import bpy, os, json
ROOT=r"C:\KYLAN"
SRC=os.path.join(ROOT,"art_source","props","kivala_market_stall.blend")
OUT=os.path.join(ROOT,"godot","assets","props","kivala_market_stall")
bpy.ops.wm.open_mainfile(filepath=SRC)
for ob in list(bpy.context.scene.objects):
    if ob.type in {"FONT","CURVE"}:
        bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active=ob; bpy.ops.object.convert(target="MESH")
mesh_objects=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
for ob in mesh_objects:
    bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active=ob
    for mod in list(ob.modifiers): bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.ops.object.select_all(action="DESELECT")
for ob in mesh_objects: ob.select_set(True)
bpy.context.view_layer.objects.active=mesh_objects[0]
bpy.ops.object.join()
lod=bpy.context.object; lod.name="Kivala_Market_Stall_LOD1"
lod_tri_source=sum(len(p.vertices)-2 for p in lod.data.polygons)
dec=lod.modifiers.new("LOD1_global_reduction","DECIMATE"); dec.ratio=0.40
bpy.ops.object.modifier_apply(modifier=dec.name)
lod_tri=sum(len(p.vertices)-2 for p in lod.data.polygons)
bpy.ops.object.select_all(action="DESELECT"); lod.select_set(True); bpy.context.view_layer.objects.active=lod
path=os.path.join(OUT,"kivala_market_stall_lod1.glb")
bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
m=json.load(open(os.path.join(OUT,"asset_manifest.json"),encoding="utf-8"))
m["lod"]="LOD0 20,856 triangles; LOD1 merged 40% ratio"
m["lod0_triangles"]=20856; m["lod1_glb"]="godot/assets/props/kivala_market_stall/kivala_market_stall_lod1.glb"; m["lod1_triangles"]=lod_tri
m["lod1_reduction_vs_lod0_percent"]=round((1-lod_tri/20856)*100,1)
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f: json.dump(m,f,indent=2)
print("MARKET_STALL_LOD1_OK",json.dumps({"source_triangles":lod_tri_source,"lod1_triangles":lod_tri,"reduction_vs_lod0":m["lod1_reduction_vs_lod0_percent"],"bytes":os.path.getsize(path)}))

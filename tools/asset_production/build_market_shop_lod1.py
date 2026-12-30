import bpy, os, json
ROOT=r"C:\KYLAN"
SRC=os.path.join(ROOT,"art_source","architecture","rural_market_shop.blend")
OUT=os.path.join(ROOT,"godot","assets","architecture","rural_market_shop")
bpy.ops.wm.open_mainfile(filepath=SRC)
for ob in list(bpy.context.scene.objects):
    if ob.type in {"FONT","CURVE"}:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active=ob
        bpy.ops.object.convert(target="MESH")
# Apply all authored modifiers, then merge disconnected pieces into one LOD draw unit.
mesh_objects=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
for ob in mesh_objects:
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active=ob
    for mod in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.ops.object.select_all(action="DESELECT")
for ob in mesh_objects: ob.select_set(True)
bpy.context.view_layer.objects.active=mesh_objects[0]
bpy.ops.object.join()
lod=bpy.context.object
lod.name="Kivala_Rural_Market_Shop_LOD1"
source_triangles=sum(len(p.vertices)-2 for p in lod.data.polygons)
dec=lod.modifiers.new("LOD1_global_reduction","DECIMATE")
dec.ratio=0.35
bpy.ops.object.modifier_apply(modifier=dec.name)
lod_triangles=sum(len(p.vertices)-2 for p in lod.data.polygons)
bpy.ops.object.select_all(action="DESELECT")
lod.select_set(True)
bpy.context.view_layer.objects.active=lod
path=os.path.join(OUT,"rural_market_shop_lod1.glb")
bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
manifest=json.load(open(os.path.join(OUT,"asset_manifest.json"),encoding="utf-8"))
manifest["lod"]="LOD0 full-detail 22,584 triangles; LOD1 merged 35% ratio with one draw unit"
manifest["lod1_glb"]="godot/assets/architecture/rural_market_shop/rural_market_shop_lod1.glb"
manifest["lod1_source_triangles"]=source_triangles
manifest["lod1_triangles"]=lod_triangles
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f: json.dump(manifest,f,indent=2)
print("LOD1_EXPORT_OK",json.dumps({"source_triangles":source_triangles,"lod1_triangles":lod_triangles,"reduction_percent":round((1-lod_triangles/source_triangles)*100,1),"glb_bytes":os.path.getsize(path)}))

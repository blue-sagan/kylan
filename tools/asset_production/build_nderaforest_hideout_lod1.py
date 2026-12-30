import bpy, os, json
ROOT=r"C:\KYLAN"
SRC=os.path.join(ROOT,"art_source","outposts","nderaforest_bandit_hideout.blend")
OUT=os.path.join(ROOT,"godot","assets","outposts","nderaforest_bandit_hideout")
bpy.ops.wm.open_mainfile(filepath=SRC)
for ob in list(bpy.context.scene.objects):
    if ob.type in {"FONT","CURVE"}:
        bpy.ops.object.select_all(action="DESELECT");ob.select_set(True);bpy.context.view_layer.objects.active=ob;bpy.ops.object.convert(target="MESH")
mesh_objects=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
for ob in mesh_objects:
    bpy.ops.object.select_all(action="DESELECT");ob.select_set(True);bpy.context.view_layer.objects.active=ob
    for mod in list(ob.modifiers):bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.ops.object.select_all(action="DESELECT")
for ob in mesh_objects:ob.select_set(True)
bpy.context.view_layer.objects.active=mesh_objects[0]
bpy.ops.object.join()
lod=bpy.context.object;lod.name="Ndera_Bandit_Hideout_LOD1"
source_triangles=sum(len(p.vertices)-2 for p in lod.data.polygons)
dec=lod.modifiers.new("LOD1_global_reduction","DECIMATE");dec.ratio=0.40
bpy.ops.object.modifier_apply(modifier=dec.name)
lod_triangles=sum(len(p.vertices)-2 for p in lod.data.polygons)
bpy.ops.object.select_all(action="DESELECT");lod.select_set(True);bpy.context.view_layer.objects.active=lod
path=os.path.join(OUT,"nderaforest_bandit_hideout_lod1.glb")
bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
m=json.load(open(os.path.join(OUT,"asset_manifest.json"),encoding="utf-8"))
m["lod"]="LOD0 full-detail; LOD1 merged 40% ratio"
m["lod1_glb"]="godot/assets/outposts/nderaforest_bandit_hideout/nderaforest_bandit_hideout_lod1.glb"
m["lod1_source_triangles"]=source_triangles;m["lod1_triangles"]=lod_triangles
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f:json.dump(m,f,indent=2)
print("NDERA_HIDEOUT_LOD1_OK",json.dumps({"source_triangles":source_triangles,"lod1_triangles":lod_triangles,"bytes":os.path.getsize(path)}))

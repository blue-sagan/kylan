import bpy, os, json
ROOT=r"C:\KYLAN"
SRC=os.path.join(ROOT,"art_source","props","kivala_market_stall.blend")
OUT=os.path.join(ROOT,"godot","assets","props","kivala_market_stall")
bpy.ops.wm.open_mainfile(filepath=SRC)
for name, y, z in [("Market_sign_backing",-2.14,3.08),("Market_sign_text",-2.225,3.08)]:
    ob=bpy.data.objects.get(name)
    if ob is not None:
        ob.location.y=y; ob.location.z=z
scene=bpy.context.scene
scene.render.engine="BLENDER_WORKBENCH"
scene.display.shading.light="STUDIO"; scene.display.shading.color_type="MATERIAL"
scene.display.shading.show_shadows=True; scene.display.shading.show_cavity=True
scene.render.filepath=os.path.join(OUT,"kivala_market_stall_preview.png")
bpy.ops.wm.save_as_mainfile(filepath=SRC)
bpy.ops.render.render(write_still=True)
for ob in list(bpy.context.scene.objects):
    if ob.type in {"FONT","CURVE"}:
        bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active=ob; bpy.ops.object.convert(target="MESH")
bpy.ops.object.select_all(action="DESELECT")
for ob in bpy.context.scene.objects:
    if ob.type=="MESH" and ob.name!="PREVIEW_GROUND": ob.select_set(True); bpy.context.view_layer.objects.active=ob
path=os.path.join(OUT,"kivala_market_stall.glb")
bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
m=json.load(open(os.path.join(OUT,"asset_manifest.json"),encoding="utf-8")); m["mesh_objects"]=len(meshes); m["triangles"]=triangles; m["verification"]="Blender source and GLB export complete; Godot import and world placement pending"
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f: json.dump(m,f,indent=2)
print("MARKET_STALL_REFINED_OK",json.dumps({"meshes":len(meshes),"triangles":triangles}))

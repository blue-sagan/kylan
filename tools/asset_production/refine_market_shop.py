import bpy, os, json
ROOT=r"C:\KYLAN"
SRC=os.path.join(ROOT,"art_source","architecture","rural_market_shop.blend")
OUT=os.path.join(ROOT,"godot","assets","architecture","rural_market_shop")
bpy.ops.wm.open_mainfile(filepath=SRC)
for name, y in [("Shop_sign_backing",-4.52),("Sign_Kivala_Market",-4.62),("Sign_Subtitle",-4.625)]:
    ob=bpy.data.objects.get(name)
    if ob is not None:
        ob.location.y=y
# Reframe and render the improved facade.
scene=bpy.context.scene
scene.render.engine="BLENDER_WORKBENCH"
scene.display.shading.light="STUDIO"
scene.display.shading.color_type="MATERIAL"
scene.display.shading.show_shadows=True
scene.display.shading.show_cavity=True
scene.render.resolution_percentage=85
scene.render.filepath=os.path.join(OUT,"rural_market_shop_preview.png")
bpy.ops.wm.save_as_mainfile(filepath=SRC)
bpy.ops.render.render(write_still=True)
# Export a runtime GLB from the updated source.
for ob in list(bpy.context.scene.objects):
    if ob.type in {"FONT","CURVE"}:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active=ob
        bpy.ops.object.convert(target="MESH")
bpy.ops.object.select_all(action="DESELECT")
for ob in bpy.context.scene.objects:
    if ob.type=="MESH" and ob.name!="PREVIEW_GROUND":
        ob.select_set(True)
        bpy.context.view_layer.objects.active=ob
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"rural_market_shop.glb"),export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
manifest=json.load(open(os.path.join(OUT,"asset_manifest.json"),encoding="utf-8"))
manifest["mesh_objects"]=len(meshes); manifest["triangles"]=triangles
manifest["verification"]="Blender source render and updated GLB export complete; Godot import/load verification pending"
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f: json.dump(manifest,f,indent=2)
print("ASSET_REFINED_OK",json.dumps({"meshes":len(meshes),"triangles":triangles}))

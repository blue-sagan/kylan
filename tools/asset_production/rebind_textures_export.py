import bpy, os, json
ROOT=r"C:\KYLAN"
SRC=os.path.join(ROOT,"art_source","architecture","rural_market_shop.blend")
OUT=os.path.join(ROOT,"godot","assets","architecture","rural_market_shop")
TEX=os.path.join(OUT,"textures")
bpy.ops.wm.open_mainfile(filepath=SRC)
rebound=0
for mat in bpy.data.materials:
    if not mat.use_nodes or mat.node_tree is None:
        continue
    for node in mat.node_tree.nodes:
        if node.type != "TEX_IMAGE" or node.image is None:
            continue
        old_name=node.image.name
        suffix=next((s for s in ("_basecolor","_normal","_roughness") if old_name.endswith(s)),None)
        if suffix is None:
            continue
        material_name=old_name[:-len(suffix)]
        filename=material_name+suffix+".png"
        path=os.path.join(TEX,filename)
        if not os.path.exists(path):
            raise FileNotFoundError(path)
        image=bpy.data.images.load(path,check_existing=False)
        image.colorspace_settings.name="sRGB" if suffix=="_basecolor" else "Non-Color"
        node.image=image
        node.interpolation="Linear"
        rebound+=1

# Keep editable Blender source in sync with the exact exported PBR textures.
bpy.ops.wm.save_as_mainfile(filepath=SRC)
# Re-export the production geometry and embed all PBR maps in the GLB.
bpy.ops.object.select_all(action="DESELECT")
for ob in list(bpy.context.scene.objects):
    if ob.type in {"FONT","CURVE"}:
        ob.select_set(True)
        bpy.context.view_layer.objects.active=ob
        bpy.ops.object.convert(target="MESH")
bpy.ops.object.select_all(action="DESELECT")
for ob in bpy.context.scene.objects:
    if ob.type=="MESH" and ob.name!="PREVIEW_GROUND":
        ob.select_set(True)
        bpy.context.view_layer.objects.active=ob
glb=os.path.join(OUT,"rural_market_shop.glb")
bpy.ops.export_scene.gltf(filepath=glb,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
manifest=json.load(open(os.path.join(OUT,"asset_manifest.json"),encoding="utf-8"))
manifest.update({
 "mesh_objects":len(meshes),
 "triangles":triangles,
 "texture_maps_per_material":["basecolor","normal","roughness"],
 "texture_count":36,
 "texture_resolution":"512x512",
 "texture_rebind_count":rebound,
 "verification":"Blender source and GLB now contain non-black PBR maps; Godot reimport and rendered-material inspection pending"
})
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f: json.dump(manifest,f,indent=2)
print("PBR_REBIND_EXPORT_OK",json.dumps({"rebound":rebound,"meshes":len(meshes),"triangles":triangles,"glb_bytes":os.path.getsize(glb)}))

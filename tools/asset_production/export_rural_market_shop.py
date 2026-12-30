import bpy, os, json
ROOT=r"C:\KYLAN"
SRC=os.path.join(ROOT,"art_source","architecture","rural_market_shop.blend")
OUT=os.path.join(ROOT,"godot","assets","architecture","rural_market_shop")
TEX=os.path.join(OUT,"textures")
bpy.ops.wm.open_mainfile(filepath=SRC)
# Convert text curves only for export, preserving editable .blend source.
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
bpy.ops.export_scene.gltf(
    filepath=os.path.join(OUT,"rural_market_shop.glb"),
    export_format="GLB", use_selection=True, export_apply=True,
    export_materials="EXPORT", export_texcoords=True, export_normals=True,
    export_yup=True, export_cameras=False, export_lights=False
)
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
manifest={
 "asset_id":"KYL-ARCH-RURAL-MARKET-001",
 "name":"Kivala Rural Market Shop",
 "category":"architecture/commercial/rural_market",
 "version":"1.0.0",
 "source_blend":"art_source/architecture/rural_market_shop.blend",
 "godot_glb":"godot/assets/architecture/rural_market_shop/rural_market_shop.glb",
 "preview":"godot/assets/architecture/rural_market_shop/rural_market_shop_preview.png",
 "mesh_objects":len(meshes),
 "triangles":triangles,
 "materials":sorted({m.name for o in meshes for m in o.data.materials if m}),
 "texture_maps_per_material":["basecolor","normal","roughness"],
 "texture_count":len([x for x in os.listdir(TEX) if x.endswith(".png")]),
 "features":["open storefront","walkable front entrance","interior counter","display shelving","service room","pitched corrugated roof","roof water tank","awning","signage","windows","gutters","downpipe","exterior crates","utility meter"],
 "scale_meters":{"width":8.5,"depth":7.5,"height_approx":5.6},
 "collision":"Godot StaticBody3D wrapper to be added after GLB import",
 "lod":"not yet authored",
 "rigging":"not applicable",
 "verification":"Blender GLB export complete; Godot import/load verification pending"
}
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f: json.dump(manifest,f,indent=2)
print("ASSET_EXPORT_OK",json.dumps({"meshes":len(meshes),"triangles":triangles,"glb":os.path.join(OUT,"rural_market_shop.glb")}))

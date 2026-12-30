import bpy, os, json
from mathutils import Vector
ROOT=r"C:\KYLAN"
SRC=os.path.join(ROOT,"art_source","architecture","rural_market_shop.blend")
OUT=os.path.join(ROOT,"godot","assets","architecture","rural_market_shop")
bpy.ops.wm.open_mainfile(filepath=SRC)
old=bpy.data.objects.get("Front_shop_sill")
if old is not None:
    bpy.data.objects.remove(old,do_unlink=True)
mat=bpy.data.materials["MAT_CONCRETE"]
def box(name,loc,dims,bevel=0.025):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc); o=bpy.context.object; o.name=name; o.dimensions=dims
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(mat)
    if bevel>0:
        mod=o.modifiers.new("Sill_edge_bevel","BEVEL"); mod.width=bevel; mod.segments=2
        bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.cube_project(cube_size=1.0); bpy.ops.object.mode_set(mode="OBJECT")
    return o
# Split the storefront sill to preserve a clear central player entrance.
box("Front_shop_sill_left",(-2.12,-3.49,0.72),(2.85,0.25,0.26))
box("Front_shop_sill_right",(2.12,-3.49,0.72),(2.85,0.25,0.26))
# Make the facade sign more prominent and position it outside the roof eave.
for name, y, z, size in [
    ("Shop_sign_backing",-4.72,3.58,None),
    ("Sign_Kivala_Market",-4.82,3.70,0.50),
    ("Sign_Subtitle",-4.825,3.40,0.13)
]:
    ob=bpy.data.objects.get(name)
    if ob is not None:
        ob.location.y=y; ob.location.z=z
        if size is not None and ob.type=="FONT": ob.data.size=size
scene=bpy.context.scene
scene.render.engine="BLENDER_WORKBENCH"; scene.display.shading.light="STUDIO"; scene.display.shading.color_type="MATERIAL"
scene.display.shading.show_shadows=True; scene.display.shading.show_cavity=True
scene.render.filepath=os.path.join(OUT,"rural_market_shop_preview.png")
bpy.ops.wm.save_as_mainfile(filepath=SRC)
bpy.ops.render.render(write_still=True)
for ob in list(bpy.context.scene.objects):
    if ob.type in {"FONT","CURVE"}:
        bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active=ob; bpy.ops.object.convert(target="MESH")
bpy.ops.object.select_all(action="DESELECT")
for ob in bpy.context.scene.objects:
    if ob.type=="MESH" and ob.name!="PREVIEW_GROUND": ob.select_set(True); bpy.context.view_layer.objects.active=ob
path=os.path.join(OUT,"rural_market_shop.glb")
bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
m=json.load(open(os.path.join(OUT,"asset_manifest.json"),encoding="utf-8")); m["mesh_objects"]=len(meshes); m["triangles"]=triangles
m["features"]=[x for x in m.get("features",[]) if x!="full-width front sill"]+["split front sill with clear central walk-in entrance","prominent front-facing Kivala Market sign"]
m["verification"]="Updated Blender source and GLB with open entrance and corrected front sign; Godot reimport and collision retest pending"
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f: json.dump(m,f,indent=2)
print("MARKET_SHOP_ENTRANCE_REFINED_OK",json.dumps({"meshes":len(meshes),"triangles":triangles}))

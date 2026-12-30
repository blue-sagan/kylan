import bpy, os, json
from mathutils import Vector
ROOT=r"C:\KYLAN";SRC=os.path.join(ROOT,"art_source","vehicles","kivala_utility_4x4.blend");OUT=os.path.join(ROOT,"godot","assets","vehicles","kivala_utility_4x4")
def export_joined(objects,path,center=None):
    if center is not None:
        for ob in objects:ob.location-=center
    for ob in objects:
        bpy.ops.object.select_all(action="DESELECT");ob.select_set(True);bpy.context.view_layer.objects.active=ob
        for mod in list(ob.modifiers):bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:ob.select_set(True)
    bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join()
    joined=bpy.context.object
    tris=sum(len(p.vertices)-2 for p in joined.data.polygons)
    mats=len(joined.data.materials)
    bpy.ops.object.select_all(action="DESELECT");joined.select_set(True);bpy.context.view_layer.objects.active=joined
    bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
    return tris,mats
bpy.ops.wm.open_mainfile(filepath=SRC)
body=[o for o in bpy.context.scene.objects if o.type=="MESH" and not o.name.startswith("WHEEL_") and o.name!="PREVIEW_GROUND"]
body_tri,body_mats=export_joined(body,os.path.join(OUT,"kivala_utility_4x4_body.glb"))
bpy.ops.wm.open_mainfile(filepath=SRC)
wheel=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name.startswith("WHEEL_FL_")]
wheel_tri,wheel_mats=export_joined(wheel,os.path.join(OUT,"kivala_utility_4x4_wheel.glb"),Vector((-0.96,1.45,0.43)))
mp=os.path.join(OUT,"asset_manifest.json");m=json.load(open(mp,encoding="utf-8"))
m["body_mesh_objects"]=1;m["wheel_mesh_objects"]=1
m["body_triangles"]=body_tri;m["wheel_triangles"]=wheel_tri
m["body_material_surfaces"]=body_mats;m["wheel_material_surfaces"]=wheel_mats
m["estimated_vehicle_draw_calls"]=body_mats+4*wheel_mats
m["optimization"]="Full-detail body and reusable wheel each merged to one mesh while preserving material slots; reduces per-wheel draw calls."
with open(mp,"w",encoding="utf-8") as f:json.dump(m,f,indent=2)
print("KIVALA_4X4_MERGED_EXPORTS_OK",json.dumps({"body_triangles":body_tri,"body_materials":body_mats,"wheel_triangles":wheel_tri,"wheel_materials":wheel_mats,"estimated_draw_calls":body_mats+4*wheel_mats}))

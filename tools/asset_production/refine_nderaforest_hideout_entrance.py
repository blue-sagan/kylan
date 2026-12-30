import bpy, os, json
ROOT=r"C:\KYLAN"
SRC=os.path.join(ROOT,"art_source","outposts","nderaforest_bandit_hideout.blend")
OUT=os.path.join(ROOT,"godot","assets","outposts","nderaforest_bandit_hideout")
bpy.ops.wm.open_mainfile(filepath=SRC)
for name in ["Barricade_beam"]+[f"Sandbag_{i:02d}" for i in range(5)]:
    ob=bpy.data.objects.get(name)
    if ob is not None:bpy.data.objects.remove(ob,do_unlink=True)
wood=bpy.data.materials["MAT_WOOD"]; cream=bpy.data.materials["MAT_CREAM"]
def box(name,loc,dims,mat):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=dims
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(mat)
    mod=o.modifiers.new("Worn_edges","BEVEL");mod.width=0.025;mod.segments=2;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode="EDIT");bpy.ops.mesh.select_all(action="SELECT");bpy.ops.uv.cube_project(cube_size=1.0);bpy.ops.object.mode_set(mode="OBJECT")
    return o
def sphere(name,loc,scale,mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=1,location=loc);o=bpy.context.object;o.name=name;o.scale=scale;o.data.materials.append(mat);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return o
# Split the barricade to preserve a 2.6m central walk-through opening.
box("Barricade_beam_left",(-3.7,-5.5,1.45),(4.8,0.28,0.32),wood)
box("Barricade_beam_right",(3.7,-5.5,1.45),(4.8,0.28,0.32),wood)
for i,x in enumerate((-4.5,-3.2,3.2,4.5)):
    sphere("Sandbag_%02d"%i,(x,-5.2,0.36),(0.52,0.28,0.26),cream)
scene=bpy.context.scene
scene.render.engine="BLENDER_WORKBENCH";scene.display.shading.light="STUDIO";scene.display.shading.color_type="MATERIAL";scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True
scene.render.filepath=os.path.join(OUT,"nderaforest_bandit_hideout_preview.png")
bpy.ops.wm.save_as_mainfile(filepath=SRC);bpy.ops.render.render(write_still=True)
for ob in list(bpy.context.scene.objects):
    if ob.type in {"FONT","CURVE"}:
        bpy.ops.object.select_all(action="DESELECT");ob.select_set(True);bpy.context.view_layer.objects.active=ob;bpy.ops.object.convert(target="MESH")
bpy.ops.object.select_all(action="DESELECT")
for ob in bpy.context.scene.objects:
    if ob.type=="MESH" and ob.name!="PREVIEW_GROUND":ob.select_set(True);bpy.context.view_layer.objects.active=ob
path=os.path.join(OUT,"nderaforest_bandit_hideout.glb")
bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
mp=os.path.join(OUT,"asset_manifest.json");m=json.load(open(mp,encoding="utf-8"));m["mesh_objects"]=len(meshes);m["triangles"]=triangles
m["features"]=[x for x in m["features"] if x not in ("improvised barricade","sandbag bundles")]+["split improvised barricade with 2.6m central walk-through entrance","sandbag bundles positioned clear of entrance"]
m["verification"]="Updated Blender source and GLB with central barricade entrance; Godot import and physics retest pending"
with open(mp,"w",encoding="utf-8") as f:json.dump(m,f,indent=2)
print("NDERA_HIDEOUT_ENTRANCE_REFINED_OK",json.dumps({"mesh_objects":len(meshes),"triangles":triangles}))

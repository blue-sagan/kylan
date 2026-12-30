import bpy, math, os, json
from mathutils import Vector
ROOT=r"C:\KYLAN"
SHOP_SRC=os.path.join(ROOT,"art_source","architecture","rural_market_shop.blend")
SRC=os.path.join(ROOT,"art_source","outposts","nderaforest_bandit_hideout.blend")
OUT=os.path.join(ROOT,"godot","assets","outposts","nderaforest_bandit_hideout")
os.makedirs(os.path.dirname(SRC),exist_ok=True); os.makedirs(OUT,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=SHOP_SRC)
bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)
M={k:bpy.data.materials["MAT_"+v] for k,v in {
 "wood":"WOOD","roof":"ROOF","cloth":"CLOTH","metal":"METAL","paint":"PAINT",
 "green":"GREEN","cream":"CREAM","dark":"DARK","concrete":"CONCRETE","produce":"PRODUCE"
}.items()}

def box(name,loc,dims,mat,bevel=0.02,rotation=None):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc); o=bpy.context.object; o.name=name; o.dimensions=dims
    if rotation is not None:o.rotation_euler=rotation
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if mat:o.data.materials.append(mat)
    if bevel>0:
        mod=o.modifiers.new("Worn_edges","BEVEL"); mod.width=bevel; mod.segments=2
        bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.cube_project(cube_size=1.0); bpy.ops.object.mode_set(mode="OBJECT")
    return o

def cylinder(name,loc,radius,depth,mat,vertices=18,rotation=None):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=radius,depth=depth,location=loc)
    o=bpy.context.object; o.name=name
    if rotation is not None:o.rotation_euler=rotation
    if mat:o.data.materials.append(mat)
    mod=o.modifiers.new("Soft_edges","BEVEL"); mod.width=0.012; mod.segments=2
    bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(island_margin=0.02); bpy.ops.object.mode_set(mode="OBJECT")
    return o

def sphere(name,loc,scale,mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=1,location=loc)
    o=bpy.context.object; o.name=name; o.scale=scale
    if mat:o.data.materials.append(mat)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return o

def text_mesh(body,name,loc,size,mat):
    c=bpy.data.curves.new(name,"FONT"); c.body=body; c.size=size; c.extrude=0.006; c.align_x="CENTER"; c.align_y="CENTER"
    o=bpy.data.objects.new(name,c); bpy.context.collection.objects.link(o); o.location=loc; o.rotation_euler=(math.pi/2,0,0); o.data.materials.append(mat)
    bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.convert(target="MESH"); return bpy.context.object

def corrugated_roof(name,cx,cy,z,width,depth,material,ridges=28):
    verts=[]; faces=[]; nx=ridges*4; ny=6
    for j in range(ny+1):
        y=cy-depth/2+depth*j/ny
        for i in range(nx+1):
            x=cx-width/2+width*i/nx
            zz=z+0.022*math.sin((x-(cx-width/2))/width*math.pi*2*ridges)
            verts.append((x,y,zz))
    for j in range(ny):
        for i in range(nx):
            a=j*(nx+1)+i;b=a+1;c=b+nx+1;d=a+nx+1;faces.append((a,b,c,d))
    mesh=bpy.data.meshes.new(name+"_mesh");mesh.from_pydata(verts,[],faces);mesh.materials.append(material);mesh.update()
    ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob)
    uv=mesh.uv_layers.new(name="UVMap")
    for p in mesh.polygons:
        for li in p.loop_indices:
            vi=mesh.loops[li].vertex_index;uv.data[li].uv=((vi%(nx+1))/nx,(vi//(nx+1))/ny)
    sol=ob.modifiers.new("Sheet_thickness","SOLIDIFY");sol.thickness=0.03
    bev=ob.modifiers.new("Soft_edges","BEVEL");bev.width=0.008;bev.segments=1
    return ob

def tent_mesh():
    # Low A-frame canvas tent with a clear front opening.
    verts=[
      (-1.6,-2.0,0.15),(1.6,-2.0,0.15),(0,-2.0,2.35),
      (-1.6,2.0,0.15),(1.6,2.0,0.15),(0,2.0,2.35)
    ]
    faces=[(0,2,5,3),(2,1,4,5),(0,1,2),(3,5,4)]
    mesh=bpy.data.meshes.new("Canvas_tent_mesh");mesh.from_pydata(verts,[],faces);mesh.materials.append(M["cloth"]);mesh.update()
    ob=bpy.data.objects.new("Canvas_tent_shell",mesh);bpy.context.collection.objects.link(ob);ob.location=(4.0,2.0,0)
    uv=mesh.uv_layers.new(name="UVMap")
    for p in mesh.polygons:
      for li in p.loop_indices:
        vi=mesh.loops[li].vertex_index;uv.data[li].uv=((vi%3)/2,(vi//3)/2)
    return ob

# Main lean-to shelter: timber posts, cross beams, corrugated roof and tarp side.
for x in (-3.2,2.4):
    for y in (-2.8,2.2):
        box("Shelter_timber_post_%s_%s"%(x,y),(x,y,1.65),(0.18,0.18,3.2),M["wood"],0.035)
for y in (-2.8,2.2):
    box("Shelter_long_beam_%s"%y,(-0.4,y,3.18),(5.8,0.20,0.20),M["wood"],0.025)
for x in (-3.2,2.4):
    box("Shelter_cross_beam_%s"%x,(x,-0.3,3.18),(0.20,5.2,0.20),M["wood"],0.025)
corrugated_roof("Shelter_corrugated_roof",-0.4,-0.3,3.30,6.3,5.6,M["roof"],34)
box("Shelter_tarp_back_wall",(-0.4,2.13,1.65),(5.3,0.06,2.8),M["cloth"],0.02)
box("Shelter_tarp_side_wall",(2.34,-0.25,1.55),(0.06,4.5,2.55),M["cloth"],0.02)
# Raised sleeping platform, bedroll and supply bench.
box("Raised_sleeping_platform",(-1.5,0.8,0.42),(3.2,2.6,0.18),M["wood"],0.03)
for x in (-2.8,-0.2):
    for y in (-0.2,1.8):
        box("Platform_leg_%s_%s"%(x,y),(x,y,0.20),(0.12,0.12,0.42),M["wood"],0.015)
box("Bedroll",(-1.5,0.75,0.60),(1.9,0.75,0.24),M["green"],0.06)
box("Supply_bench",(0.9,-1.4,0.82),(2.1,0.62,0.14),M["wood"],0.025)
for x in (0.1,1.7):
    box("Bench_leg_%s"%x,(x,-1.4,0.40),(0.12,0.12,0.8),M["wood"],0.015)
# A-frame tent and ridge poles.
tent_mesh()
for x in (2.4,5.6):
    cylinder("Tent_ridge_pole_%s"%x,(x,2.0,1.35),0.045,4.2,M["wood"],12,rotation=(math.pi/2,0,0))
for x in (2.4,5.6):
    cylinder("Tent_front_stake_%s"%x,(x,-0.05,0.8),0.04,1.5,M["wood"],10)
# Watch platform and simple ladder.
for x in (-5.6,-3.6):
    for y in (3.0,5.0):
        box("Watchtower_leg_%s_%s"%(x,y),(x,y,2.65),(0.16,0.16,5.2),M["wood"],0.02)
box("Watchtower_platform",(-4.6,4.0,4.55),(2.45,2.45,0.22),M["wood"],0.03)
for x in (-5.7,-3.5):
    box("Watchtower_rail_x_%s"%x,(x,4.0,5.35),(0.12,2.35,0.9),M["wood"],0.02)
for y in (2.9,5.1):
    box("Watchtower_rail_y_%s"%y,(-4.6,y,5.35),(2.2,0.12,0.9),M["wood"],0.02)
corrugated_roof("Watchtower_roof",-4.6,4.0,6.05,2.8,2.8,M["roof"],14)
for i in range(7):
    z=0.55+i*0.55
    box("Watchtower_ladder_rung_%02d"%i,(-5.95,3.9,z),(0.65,0.10,0.10),M["wood"],0.015)
# Improvised barricade, tyres and sandbags at the clearing edge.
for x in (-6.2,6.2):
    box("Barricade_post_%s"%x,(x,-5.5,0.85),(0.22,0.22,1.7),M["wood"],0.025)
box("Barricade_beam",(0,-5.5,1.45),(12.2,0.28,0.32),M["wood"],0.025)
for x in (-4.8,-3.4,3.4,4.8):
    cylinder("Roadside_tyre_%s"%x,(x,-5.0,0.48),0.56,0.28,M["dark"],24,rotation=(math.pi/2,0,0))
for i,x in enumerate((-2.0,-0.9,0.2,1.3,2.4)):
    sphere("Sandbag_%02d"%i,(x,-5.2,0.36),(0.52,0.28,0.26),M["cream"])
# Crates, drums, jerry cans and pallets.
for i,(x,y) in enumerate(((-6.0,0.0),(-6.0,1.3),(6.0,1.0),(5.5,-1.0))):
    box("Supply_crate_%02d"%i,(x,y,0.52),(0.9,0.9,1.0),M["wood"],0.035)
for i,(x,y) in enumerate(((-5.8,-2.0),(5.8,2.6),(6.0,-2.7))):
    cylinder("Storage_drum_%02d"%i,(x,y,0.68),0.42,1.35,M["metal"],20)
    cylinder("Drum_top_%02d"%i,(x,y,1.36),0.42,0.06,M["dark"],20)
for i,x in enumerate((-4.8,-3.8,4.0,5.0)):
    box("Pallet_%02d"%i,(x,-0.4,0.12),(1.1,0.85,0.18),M["wood"],0.02)
    for yy in (-0.7,-0.1):
        box("Pallet_runner_%02d_%s"%(i,yy),(x,yy,0.05),(1.05,0.12,0.12),M["wood"],0.01)
# Campfire ring, charred logs, cooking pot and stools.
for i in range(12):
    a=math.tau*i/12
    sphere("Fire_ring_stone_%02d"%i,(0.0+math.cos(a)*0.95,4.8+math.sin(a)*0.95,0.18),(0.28,0.22,0.18),M["concrete"])
box("Campfire_log_a",(0,4.8,0.25),(1.4,0.16,0.16),M["dark"],0.04,rotation=(0,0,0.25))
box("Campfire_log_b",(0,4.8,0.30),(1.3,0.14,0.14),M["wood"],0.03,rotation=(0,0,-0.55))
cylinder("Cooking_pot",(0.4,4.8,0.55),0.30,0.45,M["metal"],20)
for x in (-1.6,1.6):
    cylinder("Camp_stool_%s"%x,(x,4.8,0.45),0.38,0.16,M["wood"],16)
# Faction banner and sign.
cylinder("Faction_flag_pole",(-6.6,-1.0,2.5),0.06,5.0,M["metal"],12)
box("Faction_banner",(-5.75,-1.0,3.55),(1.6,0.08,1.0),M["cloth"],0.02)
box("Faction_banner_mark",(-5.75,-1.06,3.55),(0.38,0.06,0.38),M["dark"],0.015)
text_mesh("BANDIT TERRITORY","Outpost_sign_text",(0,-5.68,2.15),0.40,M["cream"])
box("Outpost_sign_board",(0,-5.58,2.15),(4.8,0.16,0.68),M["dark"],0.03)
# Water containers, improvised wash station and scattered supplies.
for i,x in enumerate((-6.0,6.0)):
    box("Water_jerrycan_%02d"%i,(x,-3.2,0.48),(0.48,0.34,0.92),M["green"],0.07)
    box("Jerrycan_handle_%02d"%i,(x,-3.2,0.98),(0.22,0.12,0.08),M["dark"],0.02)
box("Wash_station_table",(4.8,4.4,0.78),(1.8,0.9,0.16),M["wood"],0.02)
for x in (4.2,5.4):
    box("Wash_station_leg_%s"%x,(x,4.4,0.38),(0.12,0.12,0.76),M["wood"],0.015)
cylinder("Wash_basin",(4.8,4.4,0.98),0.42,0.12,M["metal"],24)
# Preview-only ground, camera, light and world.
groundmat=bpy.data.materials.new("Preview_Ground");groundmat.diffuse_color=(0.18,0.22,0.16,1)
bpy.ops.mesh.primitive_plane_add(size=24,location=(0,0,-0.08));ground=bpy.context.object;ground.name="PREVIEW_GROUND";ground.data.materials.append(groundmat)
world=bpy.data.worlds.new("NderaHideout_World");bpy.context.scene.world=world;world.use_nodes=True
world.node_tree.nodes["Background"].inputs[0].default_value=(0.20,0.28,0.20,1);world.node_tree.nodes["Background"].inputs[1].default_value=0.55
ld=bpy.data.lights.new("Ndera_Sun","SUN");lo=bpy.data.objects.new("Ndera_Sun",ld);bpy.context.collection.objects.link(lo);lo.rotation_euler=(math.radians(35),math.radians(-25),math.radians(-20));ld.energy=1.8
cd=bpy.data.cameras.new("Ndera_Camera");cam=bpy.data.objects.new("Ndera_Camera",cd);bpy.context.collection.objects.link(cam);cam.location=(18,-22,13);target=Vector((0,0,2.0));cam.rotation_euler=(target-Vector(cam.location)).to_track_quat("-Z","Y").to_euler();cd.lens=50
scene=bpy.context.scene;scene.camera=cam;scene.render.engine="BLENDER_WORKBENCH";scene.display.shading.light="STUDIO";scene.display.shading.color_type="MATERIAL";scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True
scene.render.resolution_x=1200;scene.render.resolution_y=900;scene.render.resolution_percentage=85;scene.render.image_settings.file_format="PNG";scene.render.filepath=os.path.join(OUT,"nderaforest_bandit_hideout_preview.png")
bpy.ops.wm.save_as_mainfile(filepath=SRC)
bpy.ops.render.render(write_still=True)
for ob in list(bpy.context.scene.objects):
    if ob.type in {"FONT","CURVE"}:
        bpy.ops.object.select_all(action="DESELECT");ob.select_set(True);bpy.context.view_layer.objects.active=ob;bpy.ops.object.convert(target="MESH")
bpy.ops.object.select_all(action="DESELECT")
for ob in bpy.context.scene.objects:
    if ob.type=="MESH" and ob.name!="PREVIEW_GROUND":ob.select_set(True);bpy.context.view_layer.objects.active=ob
glb=os.path.join(OUT,"nderaforest_bandit_hideout.glb")
bpy.ops.export_scene.gltf(filepath=glb,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
manifest={"asset_id":"KYL-OUTPOST-NDERA-001","name":"Ndera Forest Bandit Hideout","category":"outposts/forest","version":"1.0.0","source_blend":"art_source/outposts/nderaforest_bandit_hideout.blend","godot_glb":"godot/assets/outposts/nderaforest_bandit_hideout/nderaforest_bandit_hideout.glb","preview":"godot/assets/outposts/nderaforest_bandit_hideout/nderaforest_bandit_hideout_preview.png","mesh_objects":len(meshes),"triangles":triangles,"materials":["MAT_WOOD","MAT_ROOF","MAT_CLOTH","MAT_METAL","MAT_PAINT","MAT_GREEN","MAT_CREAM","MAT_DARK","MAT_CONCRETE"],"texture_maps_reused_from":"KYL-ARCH-RURAL-MARKET-001 shared 512x512 PBR library","features":["timber lean-to shelter","corrugated roof","canvas side walls","raised sleeping platform","bedroll","A-frame canvas tent","watch platform and ladder","improvised barricade","tyre stacks","sandbag bundles","supply crates","storage drums","wood pallets","campfire ring","cooking pot","camp stools","faction banner","BANDIT TERRITORY sign","water jerrycans","wash station"],"scale_meters":{"width":14.0,"depth":12.0,"height":6.6},"collision":"Godot StaticBody3D wrapper pending","lod":"not yet authored","verification":"Blender source and GLB export complete; Godot import and forest placement pending"}
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f:json.dump(manifest,f,indent=2)
print("NDERA_HIDEOUT_EXPORT_OK",json.dumps({"mesh_objects":len(meshes),"triangles":triangles,"glb_bytes":os.path.getsize(glb)}))

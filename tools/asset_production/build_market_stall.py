import bpy, math, os, json, random
from mathutils import Vector
ROOT=r"C:\KYLAN"
SHOP_SRC=os.path.join(ROOT,"art_source","architecture","rural_market_shop.blend")
SRC=os.path.join(ROOT,"art_source","props","kivala_market_stall.blend")
OUT=os.path.join(ROOT,"godot","assets","props","kivala_market_stall")
os.makedirs(os.path.dirname(SRC),exist_ok=True); os.makedirs(OUT,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=SHOP_SRC)
bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)
M={k:bpy.data.materials["MAT_"+v] for k,v in {
 "wood":"WOOD","roof":"ROOF","cloth":"CLOTH","metal":"METAL","paint":"PAINT",
 "green":"GREEN","produce":"PRODUCE","cream":"CREAM","dark":"DARK","concrete":"CONCRETE"
}.items()}

def box(name,loc,dims,mat,bevel=0.02):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc); o=bpy.context.object; o.name=name; o.dimensions=dims
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if mat:o.data.materials.append(mat)
    if bevel>0:
        mod=o.modifiers.new("Worn_edge_bevel","BEVEL"); mod.width=bevel; mod.segments=2
        bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.cube_project(cube_size=1.0); bpy.ops.object.mode_set(mode="OBJECT")
    return o

def cylinder(name,loc,radius,depth,mat,vertices=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=radius,depth=depth,location=loc)
    o=bpy.context.object; o.name=name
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

def corrugated_roof():
    verts=[]; faces=[]; nx=121; ny=8
    for j in range(ny+1):
        y=-1.95+3.9*j/ny
        for i in range(nx+1):
            x=-2.45+4.9*i/nx
            z=3.24+0.025*math.sin((x+2.45)/4.9*math.pi*2*34)
            verts.append((x,y,z))
    for j in range(ny):
        for i in range(nx):
            a=j*(nx+1)+i; b=a+1; c=b+nx+1; d=a+nx+1
            faces.append((a,b,c,d))
    mesh=bpy.data.meshes.new("MarketStall_Roof_Mesh"); mesh.from_pydata(verts,[],faces); mesh.materials.append(M["roof"]); mesh.update()
    ob=bpy.data.objects.new("Corrugated_roof_canopy",mesh); bpy.context.collection.objects.link(ob)
    uv=mesh.uv_layers.new(name="UVMap")
    for p in mesh.polygons:
        for li in p.loop_indices:
            vi=mesh.loops[li].vertex_index; uv.data[li].uv=((vi%(nx+1))/nx,(vi//(nx+1))/ny)
    sol=ob.modifiers.new("Sheet_thickness","SOLIDIFY"); sol.thickness=0.035
    bev=ob.modifiers.new("Soft_sheet_edges","BEVEL"); bev.width=0.008; bev.segments=1
    return ob

# Four timber posts and cross-braced roof frame.
for x in (-2.15,2.15):
    for y in (-1.55,1.55):
        box("Timber_support_post_%s_%s"%(x,y),(x,y,1.62),(0.16,0.16,3.12),M["wood"],0.035)
for y in (-1.55,1.55):
    box("Long_roof_beam_%s"%y,(0,y,3.10),(4.55,0.18,0.18),M["wood"],0.025)
for x in (-2.15,2.15):
    box("Cross_roof_beam_%s"%x,(x,0,3.10),(0.18,3.45,0.18),M["wood"],0.025)
corrugated_roof()
# Roof front fascia and tarp awning.
box("Front_fascia",(0,-1.98,3.08),(4.85,0.16,0.22),M["paint"],0.02)
box("Awning_tarp",(0,-2.12,2.92),(4.65,0.62,0.055),M["cloth"],0.015)
for i in range(10):
    x=-2.15+i*0.48
    box("Awning_valance_%02d"%i,(x,-2.43,2.78),(0.45,0.07,0.28),M["cream"] if i%2 else M["cloth"],0.012)
# Sign board, raised above the counter.
box("Market_sign_backing",(0,-2.03,2.54),(4.4,0.13,0.48),M["paint"],0.025)
text_mesh("FRESH PRODUCE","Market_sign_text",(0,-2.115,2.58),0.34,M["cream"])
# Main timber sales counter and display tables.
box("Main_sales_counter",(0,-1.05,0.95),(4.0,0.78,0.18),M["wood"],0.035)
for x in (-1.75,1.75):
    for y in (-1.30,-0.80):
        box("Counter_leg_%s_%s"%(x,y),(x,y,0.48),(0.13,0.13,0.95),M["wood"],0.02)
box("Rear_display_table",(0,0.65,0.92),(3.65,0.72,0.16),M["wood"],0.025)
for x in (-1.55,1.55):
    for y in (0.4,0.9):
        box("Rear_table_leg_%s_%s"%(x,y),(x,y,0.45),(0.12,0.12,0.90),M["wood"],0.015)
# Crates, baskets and fresh produce.
for i,x in enumerate((-1.55,-0.55,0.55,1.55)):
    box("Produce_crate_%02d"%i,(x,-1.02,1.30),(0.78,0.62,0.48),M["green"] if i%2 else M["wood"],0.035)
for i,x in enumerate((-1.4,-0.45,0.5,1.45)):
    for j in range(5):
        px=x+(j%3-1)*0.16; py=-1.02+(j//3)*0.16
        sphere("Fruit_%02d_%02d"%(i,j),(px,py,1.58+0.03*(j%2)),(0.12,0.12,0.12),M["produce"] if (i+j)%2 else M["green"])
for i,x in enumerate((-1.6,0.0,1.6)):
    cylinder("Woven_produce_basket_%02d"%i,(x,0.62,1.25),0.38,0.38,M["wood"],24)
    for j in range(7):
        a=math.tau*j/7
        sphere("Basket_fruit_%02d_%02d"%(i,j),(x+math.cos(a)*0.20,0.62+math.sin(a)*0.20,1.52),(0.11,0.11,0.11),M["produce"] if j%2 else M["green"])
# Grain sacks and storage boxes.
for i,x in enumerate((-2.65,2.65)):
    box("Storage_crate_%02d"%i,(x,0.8,0.42),(0.58,0.62,0.82),M["wood"],0.04)
    sphere("Grain_sack_%02d"%i,(x,-0.05,0.45),(0.34,0.30,0.48),M["cream"])
# Hanging spring scale and metal weighing dish.
cylinder("Scale_hanging_hook",(1.78,-1.55,2.48),0.035,0.35,M["metal"],12)
cylinder("Scale_body",(1.78,-1.55,2.25),0.12,0.24,M["metal"],20)
cylinder("Scale_weighing_dish",(1.78,-1.55,2.05),0.22,0.055,M["metal"],24)
# Bench and side shade screen.
box("Customer_bench_seat",(0,2.05,0.52),(2.3,0.48,0.12),M["wood"],0.025)
for x in (-0.95,0.95):
    box("Bench_leg_%s"%x,(x,2.05,0.25),(0.12,0.38,0.5),M["wood"],0.015)
box("Side_shade_screen",(2.18,0.15,1.6),(0.06,2.55,2.65),M["cloth"],0.018)
# Hanging bulbs and simple wiring (mesh only; live lights are added by town lighting).
cylinder("Pendant_lamp_shade",(0,0,2.75),0.20,0.14,M["metal"],20)
cylinder("Pendant_lamp_bulb",(0,0,2.61),0.07,0.12,M["cream"],16)
# Preview ground, camera, sun and world.
groundmat=bpy.data.materials.new("Preview_Ground"); groundmat.diffuse_color=(0.20,0.24,0.18,1)
bpy.ops.mesh.primitive_plane_add(size=24,location=(0,0,-0.06)); ground=bpy.context.object; ground.name="PREVIEW_GROUND"; ground.data.materials.append(groundmat)
world=bpy.data.worlds.new("MarketStall_World"); bpy.context.scene.world=world; world.use_nodes=True
world.node_tree.nodes["Background"].inputs[0].default_value=(0.30,0.38,0.48,1); world.node_tree.nodes["Background"].inputs[1].default_value=0.5
ld=bpy.data.lights.new("MarketStall_Sun","SUN"); lo=bpy.data.objects.new("MarketStall_Sun",ld); bpy.context.collection.objects.link(lo); lo.rotation_euler=(math.radians(30),math.radians(-25),math.radians(-20)); ld.energy=2.0
cd=bpy.data.cameras.new("MarketStall_Camera"); cam=bpy.data.objects.new("MarketStall_Camera",cd); bpy.context.collection.objects.link(cam); cam.location=(8,-11,7); target=Vector((0,0,1.4)); cam.rotation_euler=(target-Vector(cam.location)).to_track_quat("-Z","Y").to_euler(); cd.lens=50
scene=bpy.context.scene; scene.camera=cam; scene.render.engine="BLENDER_WORKBENCH"; scene.display.shading.light="STUDIO"; scene.display.shading.color_type="MATERIAL"; scene.display.shading.show_shadows=True; scene.display.shading.show_cavity=True
scene.render.resolution_x=1100; scene.render.resolution_y=850; scene.render.resolution_percentage=85; scene.render.image_settings.file_format="PNG"; scene.render.filepath=os.path.join(OUT,"kivala_market_stall_preview.png")
# Save source before preview/export.
bpy.ops.wm.save_as_mainfile(filepath=SRC)
bpy.ops.render.render(write_still=True)
# Export full detail GLB without preview ground/camera/lights.
for ob in list(bpy.context.scene.objects):
    if ob.type in {"FONT","CURVE"}:
        bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active=ob; bpy.ops.object.convert(target="MESH")
bpy.ops.object.select_all(action="DESELECT")
for ob in bpy.context.scene.objects:
    if ob.type=="MESH" and ob.name!="PREVIEW_GROUND": ob.select_set(True); bpy.context.view_layer.objects.active=ob
glb=os.path.join(OUT,"kivala_market_stall.glb")
bpy.ops.export_scene.gltf(filepath=glb,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
manifest={"asset_id":"KYL-PROP-MARKET-STALL-001","name":"Kivala Fresh Produce Market Stall","category":"props/market","version":"1.0.0","source_blend":"art_source/props/kivala_market_stall.blend","godot_glb":"godot/assets/props/kivala_market_stall/kivala_market_stall.glb","preview":"godot/assets/props/kivala_market_stall/kivala_market_stall_preview.png","mesh_objects":len(meshes),"triangles":triangles,"materials":["MAT_CLOTH","MAT_CONCRETE","MAT_CREAM","MAT_DARK","MAT_GREEN","MAT_METAL","MAT_PAINT","MAT_PRODUCE","MAT_ROOF","MAT_WOOD"],"texture_maps_reused_from":"KYL-ARCH-RURAL-MARKET-001 shared 512x512 PBR library","features":["timber support posts","corrugated roof canopy","striped awning","painted fascia","FRESH PRODUCE sign","sales counter","rear display table","produce crates","fruit baskets","grain sacks","hanging weighing scale","customer bench","side shade screen","pendant lamp mesh"],"scale_meters":{"width":4.9,"depth":4.9,"height":3.5},"collision":"Godot StaticBody3D wrapper pending","lod":"not yet authored","verification":"Blender source and GLB export complete; Godot import and world placement pending"}
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f: json.dump(manifest,f,indent=2)
print("MARKET_STALL_EXPORT_OK",json.dumps({"mesh_objects":len(meshes),"triangles":triangles,"glb_bytes":os.path.getsize(glb)}))

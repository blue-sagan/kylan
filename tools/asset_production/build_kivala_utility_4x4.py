import bpy, math, os, json, random
from mathutils import Vector
ROOT=r"C:\KYLAN"
SRC=os.path.join(ROOT,"art_source","vehicles","kivala_utility_4x4.blend")
OUT=os.path.join(ROOT,"godot","assets","vehicles","kivala_utility_4x4")
TEX=os.path.join(OUT,"textures")
os.makedirs(os.path.dirname(SRC),exist_ok=True); os.makedirs(TEX,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=os.path.join(ROOT,"art_source","architecture","rural_market_shop.blend"))
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
random.seed(4127)

def make_map(name, base, roughness=None, normal=False, seed=1):
    size=256; rng=random.Random(seed)
    img=bpy.data.images.new(name,width=size,height=size,alpha=True)
    px=[]
    for y in range(size):
        for x in range(size):
            if normal:
                r,g,b=0.5,0.5,1.0
            elif roughness is not None:
                n=(rng.random()-0.5)*0.035
                r=g=b=max(0.0,min(1.0,roughness+n))
            else:
                n=(rng.random()-0.5)*0.035
                r=max(0.0,min(1.0,base[0]+n));g=max(0.0,min(1.0,base[1]+n));b=max(0.0,min(1.0,base[2]+n))
            px.extend((r,g,b,1.0))
    img.pixels.foreach_set(px)
    suffix="normal" if normal else ("roughness" if roughness is not None else "basecolor")
    path=os.path.join(TEX,name+"_"+suffix+".png")
    img.filepath_raw=path;img.file_format="PNG";img.save()
    if roughness is not None or normal: img.colorspace_settings.name="Non-Color"
    img.pack()
    return img

def pbr_material(name, base, metallic, rough, seed):
    mat=bpy.data.materials.new(name);mat.use_nodes=True;mat.diffuse_color=(*base,1)
    nodes=mat.node_tree.nodes;links=mat.node_tree.links;bsdf=nodes.get("Principled BSDF")
    base_img=make_map(name,base,seed=seed)
    rough_img=make_map(name,base,roughness=rough,seed=seed+1)
    normal_img=make_map(name,base,normal=True,seed=seed+2)
    base_node=nodes.new("ShaderNodeTexImage");base_node.image=base_img;base_node.label="Base Color"
    rough_node=nodes.new("ShaderNodeTexImage");rough_node.image=rough_img;rough_node.label="Roughness"
    normal_node=nodes.new("ShaderNodeTexImage");normal_node.image=normal_img;normal_node.label="Normal"
    normal_map=nodes.new("ShaderNodeNormalMap")
    links.new(base_node.outputs["Color"],bsdf.inputs["Base Color"])
    links.new(rough_node.outputs["Color"],bsdf.inputs["Roughness"])
    links.new(normal_node.outputs["Color"],normal_map.inputs["Color"])
    links.new(normal_map.outputs["Normal"],bsdf.inputs["Normal"])
    bsdf.inputs["Metallic"].default_value=metallic
    return mat

def simple_material(name,color,metallic=0.0,rough=0.5,emission=0.0):
    mat=bpy.data.materials.new(name);mat.diffuse_color=(*color,1);mat.use_nodes=True
    bsdf=mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value=(*color,1)
    bsdf.inputs["Metallic"].default_value=metallic
    bsdf.inputs["Roughness"].default_value=rough
    if emission>0:
        bsdf.inputs["Emission Color"].default_value=(*color,1)
        bsdf.inputs["Emission Strength"].default_value=emission
    return mat

M={}
M["paint"]=pbr_material("MAT_Kivala_Deep_Olive_Paint",(0.075,0.16,0.12),0.72,0.24,41)
M["glass"]=pbr_material("MAT_Tinted_Glass",(0.055,0.11,0.14),0.08,0.12,42)
M["rubber"]=pbr_material("MAT_Offroad_Rubber",(0.018,0.022,0.025),0.0,0.92,43)
M["metal"]=pbr_material("MAT_Brushed_Steel",(0.24,0.28,0.30),0.84,0.34,44)
M["interior"]=pbr_material("MAT_Interior_Charcoal",(0.045,0.052,0.055),0.0,0.82,45)
M["seat"]=pbr_material("MAT_Seat_Tan",(0.24,0.16,0.09),0.0,0.76,46)
M["chrome"]=simple_material("MAT_Chrome",(0.62,0.67,0.70),0.92,0.20)
M["black"]=simple_material("MAT_Black_Plastic",(0.025,0.03,0.032),0.05,0.75)
M["headlight"]=simple_material("MAT_Headlight_Emissive",(1.0,0.83,0.55),0.0,0.18,1.8)
M["taillight"]=simple_material("MAT_TailLight_Emissive",(0.8,0.018,0.012),0.0,0.2,1.0)
M["badge"]=simple_material("MAT_Badge",(0.72,0.70,0.55),0.65,0.32)

body_objs=[];wheel_assemblies=[]

def add_body(o):
    body_objs.append(o);return o

def box(name,loc,dims,mat,bevel=0.025,rotation=None):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name="BODY_"+name;o.dimensions=dims
    if rotation is not None:o.rotation_euler=rotation
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if mat:o.data.materials.append(mat)
    if bevel>0:
        mod=o.modifiers.new("Body_edge_bevel","BEVEL");mod.width=bevel;mod.segments=2
        bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode="EDIT");bpy.ops.mesh.select_all(action="SELECT");bpy.ops.uv.cube_project(cube_size=1.0);bpy.ops.object.mode_set(mode="OBJECT")
    return add_body(o)

def cylinder(name,loc,radius,depth,mat,vertices=20,rotation=None,body=True):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=radius,depth=depth,location=loc)
    o=bpy.context.object;o.name=("BODY_" if body else "WHEEL_")+name
    if rotation is not None:o.rotation_euler=rotation
    if mat:o.data.materials.append(mat)
    mod=o.modifiers.new("Cylinder_edge_bevel","BEVEL");mod.width=0.012;mod.segments=2
    bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode="EDIT");bpy.ops.mesh.select_all(action="SELECT");bpy.ops.uv.smart_project(island_margin=0.02);bpy.ops.object.mode_set(mode="OBJECT")
    if body:return add_body(o)
    return o

def sphere(name,loc,scale,mat,body=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=1,location=loc)
    o=bpy.context.object;o.name=("BODY_" if body else "WHEEL_")+name;o.scale=scale
    if mat:o.data.materials.append(mat)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if body:add_body(o)
    return o

def torus(name,loc,major,minor,mat,rotation=(0,math.pi/2,0),body=False):
    bpy.ops.mesh.primitive_torus_add(major_radius=major,minor_radius=minor,major_segments=32,minor_segments=12,location=loc,rotation=rotation)
    o=bpy.context.object;o.name=("BODY_" if body else "WHEEL_")+name
    if mat:o.data.materials.append(mat)
    return add_body(o) if body else o

def text_mesh(body,name,loc,size,mat,rotation=(math.pi/2,0,0)):
    c=bpy.data.curves.new(name,"FONT");c.body=body;c.size=size;c.extrude=0.004;c.align_x="CENTER";c.align_y="CENTER"
    o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);o.location=loc;o.rotation_euler=rotation;o.data.materials.append(mat)
    bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.convert(target="MESH")
    return add_body(bpy.context.object)

# Chassis, underbody, bumpers and protection.
box("Ladder_chassis",(0,0,0.58),(1.78,4.35,0.22),M["metal"],0.035)
box("Front_under_guard",(0,2.08,0.40),(1.72,0.58,0.18),M["metal"],0.035)
box("Rear_under_guard",(0,-2.02,0.40),(1.72,0.52,0.18),M["metal"],0.035)
box("Front_bumper",(0,2.36,0.58),(2.10,0.24,0.34),M["metal"],0.045)
box("Rear_bumper",(0,-2.36,0.58),(2.10,0.24,0.34),M["metal"],0.045)
box("Front_skid_plate",(0,1.95,0.32),(1.45,0.55,0.08),M["metal"],0.025)
# Main lower body, hood, cabin and cargo bed.
box("Lower_body",(0,0,0.94),(1.94,4.35,0.62),M["paint"],0.11)
box("Front_hood",(0,1.55,1.34),(1.92,1.28,0.38),M["paint"],0.10)
box("Front_fascia",(0,2.18,1.12),(1.92,0.16,0.58),M["paint"],0.045)
box("Cabin_roof",(0,0.10,2.20),(1.86,1.82,0.18),M["paint"],0.07)
box("Cabin_floor",(0,0.05,1.13),(1.70,1.82,0.16),M["interior"],0.02)
box("Cargo_bed_floor",(0,-1.55,1.12),(1.78,1.25,0.16),M["metal"],0.025)
for x in (-0.90,0.90):
    box("Cargo_bed_side_%s"%x,(x,-1.55,1.42),(0.14,1.38,0.62),M["paint"],0.045)
box("Cargo_bed_tailgate",(0,-2.18,1.40),(1.78,0.14,0.58),M["paint"],0.04)
box("Cargo_bed_front_wall",(0,-0.88,1.42),(1.78,0.14,0.58),M["paint"],0.04)
# Cabin pillars and roof rails.
for x in (-0.82,0.82):
    box("A_pillar_%s"%x,(x,0.92,1.77),(0.12,0.18,0.92),M["paint"],0.035,rotation=(0.18,0,0))
    box("B_pillar_%s"%x,(x,0.05,1.76),(0.12,0.14,0.95),M["paint"],0.025)
    box("C_pillar_%s"%x,(x,-0.78,1.77),(0.12,0.16,0.90),M["paint"],0.03,rotation=(-0.12,0,0))
# Windows and glass.
box("Windshield",(0,1.00,1.82),(1.55,0.065,0.58),M["glass"],0.015,rotation=(0.20,0,0))
box("Rear_window",(0,-0.84,1.82),(1.48,0.065,0.48),M["glass"],0.015,rotation=(-0.12,0,0))
for x in (-0.91,0.91):
    box("Front_side_window_%s"%x,(x,0.48,1.82),(0.055,0.64,0.50),M["glass"],0.012)
    box("Rear_side_window_%s"%x,(x,-0.42,1.82),(0.055,0.58,0.50),M["glass"],0.012)
# Doors, handles, mirrors and side steps.
for x in (-0.96,0.96):
    box("Front_door_%s"%x,(x,0.42,1.30),(0.08,0.86,0.70),M["paint"],0.04)
    box("Rear_door_%s"%x,(x,-0.42,1.30),(0.08,0.78,0.70),M["paint"],0.04)
    box("Door_handle_front_%s"%x,(x*1.04,0.60,1.48),(0.035,0.18,0.045),M["chrome"],0.012)
    box("Door_handle_rear_%s"%x,(x*1.04,-0.38,1.48),(0.035,0.16,0.045),M["chrome"],0.012)
    box("Side_step_%s"%x,(x*1.08,0.05,0.57),(0.16,1.65,0.12),M["metal"],0.025)
    box("Mirror_arm_%s"%x,(x*1.13,0.96,1.72),(0.10,0.22,0.08),M["metal"],0.015)
    box("Side_mirror_%s"%x,(x*1.18,1.03,1.80),(0.13,0.24,0.24),M["black"],0.025)
# Wheel arches and fender flares.
for x in (-0.96,0.96):
    for y in (-1.48,1.48):
        box("Fender_flare_%s_%s"%(x,y),(x*1.05,y,1.00),(0.16,1.12,0.18),M["black"],0.07)
# Grille, mesh slats, badges and lighting.
box("Front_grille_surround",(0,2.28,1.12),(0.82,0.08,0.46),M["black"],0.03)
for i in range(7):
    x=-0.31+i*0.103
    box("Grille_slats_%02d"%i,(x,2.335,1.12),(0.035,0.035,0.36),M["chrome"],0.008)
for x in (-0.68,0.68):
    box("Headlight_housing_%s"%x,(x,2.285,1.34),(0.36,0.10,0.28),M["black"],0.035)
    box("Headlight_lens_%s"%x,(x,2.345,1.34),(0.27,0.035,0.19),M["headlight"],0.02)
    box("Fog_lamp_%s"%x,(x,2.40,0.70),(0.18,0.06,0.15),M["headlight"],0.02)
    box("Tail_lamp_%s"%x,(x,-2.265,1.38),(0.22,0.08,0.38),M["taillight"],0.025)
    box("Rear_reflector_%s"%x,(x,-2.27,0.90),(0.18,0.06,0.08),M["taillight"],0.012)
box("Front_badge",(0,2.34,1.62),(0.30,0.045,0.12),M["badge"],0.015)
text_mesh("KIVALA RANGER","Front_model_badge",(0,2.385,1.62),0.095,M["badge"])
text_mesh("KIVALA 4X4","Tailgate_badge",(0,-2.265,1.40),0.13,M["badge"])
# Roof rack, roll bar, snorkel and utility details.
for x in (-0.72,0.72):
    box("Roof_rack_rail_%s"%x,(x,0.0,2.36),(0.07,1.72,0.10),M["metal"],0.025)
for y in (-0.65,0.65):
    box("Roof_rack_crossbar_%s"%y,(0,y,2.37),(1.52,0.07,0.10),M["metal"],0.025)
for x in (-0.62,0.62):
    box("Rollbar_post_%s"%x,(x,-1.0,1.95),(0.10,0.12,1.0),M["metal"],0.025)
box("Rollbar_top",(0,-1.0,2.43),(1.35,0.12,0.12),M["metal"],0.025)
cylinder("Snorkel_vertical",(0.94,1.35,1.70),0.055,1.12,M["metal"],16,rotation=(0.0,0.0,0.0))
cylinder("Snorkel_intake",(0.94,1.35,2.27),0.085,0.18,M["black"],16,rotation=(0.0,0.0,0.0))
box("Fuel_filler",(0.99,-1.25,1.24),(0.04,0.24,0.18),M["metal"],0.02)
# Interior: seats, dashboard, console, steering wheel, gear lever and pedals.
box("Dashboard",(0,0.88,1.48),(1.62,0.32,0.28),M["interior"],0.04)
box("Instrument_cluster",(0.0,0.92,1.66),(0.68,0.08,0.16),M["black"],0.025)
box("Center_console",(0,0.0,1.25),(0.48,1.15,0.24),M["interior"],0.04)
for x in (-0.46,0.46):
    box("Front_seat_base_%s"%x,(x,0.20,0.78),(0.58,0.62,0.18),M["interior"],0.05)
    box("Front_seat_cushion_%s"%x,(x,0.20,0.92),(0.56,0.58,0.18),M["seat"],0.07)
    box("Front_seat_back_%s"%x,(x,-0.02,1.28),(0.56,0.18,0.68),M["seat"],0.07,rotation=(0.12,0,0))
    box("Front_headrest_%s"%x,(x,-0.06,1.70),(0.34,0.14,0.20),M["seat"],0.05)
# Rear bench.
box("Rear_bench_base",(0,-0.60,0.80),(1.45,0.48,0.16),M["interior"],0.04)
box("Rear_bench_cushion",(0,-0.60,0.93),(1.42,0.46,0.18),M["seat"],0.05)
box("Rear_bench_back",(0,-0.82,1.22),(1.42,0.18,0.54),M["seat"],0.05)
# Steering wheel torus axis aligned to face driver.
torus("Steering_wheel",(0.60,0.82,1.62),0.24,0.035,M["interior"],rotation=(math.pi/2,0,0),body=True)
cylinder("Steering_column",(0.60,0.78,1.48),0.045,0.32,M["metal"],16,rotation=(math.pi/2,0,0),body=True)
box("Gear_shifter",(0.25,0.15,1.40),(0.10,0.12,0.30),M["metal"],0.025)
box("Gear_shifter_knob",(0.25,0.15,1.57),(0.16,0.16,0.12),M["black"],0.05)
for x in (0.38,0.60,0.82):
    box("Pedal_%s"%x,(x,0.92,1.12),(0.10,0.08,0.12),M["metal"],0.015)
# Doors and cargo tie-downs, trim and exhaust.
for x in (-0.94,0.94):
    box("Door_lower_trim_%s"%x,(x,0.0,0.92),(0.04,1.45,0.08),M["black"],0.02)
for x in (-0.72,0.72):
    for y in (-1.98,-1.12):
        cylinder("Cargo_tie_down_%s_%s"%(x,y),(x,y,1.73),0.045,0.07,M["metal"],12)
cylinder("Exhaust_pipe",(0.76,-2.12,0.38),0.055,0.78,M["metal"],16,rotation=(math.pi/2,0,0))
# Small spare wheel on rear carrier, included in the body GLB as a static prop.
torus("Rear_spare_tire",(0,-2.48,1.25),0.32,0.11,M["rubber"],rotation=(0,math.pi/2,0),body=True)
cylinder("Rear_spare_rim",(0,-2.49,1.25),0.24,0.16,M["chrome"],24,rotation=(0,math.pi/2,0),body=True)
# Four wheel assemblies; one is exported as the reusable wheel GLB.
def make_wheel(label,x,y,z):
    assembly=[]
    tire=torus(label+"_tire",(x,y,z),0.32,0.11,M["rubber"],rotation=(0,math.pi/2,0),body=False);assembly.append(tire)
    rim=cylinder(label+"_rim",(x,y,z),0.235,0.17,M["metal"],32,rotation=(0,math.pi/2,0),body=False);assembly.append(rim)
    hub=cylinder(label+"_hub",(x,y,z),0.105,0.20,M["chrome"],24,rotation=(0,math.pi/2,0),body=False);assembly.append(hub)
    for i in range(8):
        a=math.tau*i/8
        sy=y+math.sin(a)*0.17; sz=z+math.cos(a)*0.17
        spoke=box_wheel(label+"_spoke_%02d"%i,(x,sy,sz),(0.09,0.26,0.055),M["chrome"],0.012,a);assembly.append(spoke)
    for i in range(24):
        a=math.tau*i/24
        sy=y+math.sin(a)*0.415; sz=z+math.cos(a)*0.415
        tread=box_wheel(label+"_tread_%02d"%i,(x,sy,sz),(0.22,0.09,0.10),M["rubber"],0.012,a);assembly.append(tread)
    for i in range(6):
        a=math.tau*i/6
        sy=y+math.sin(a)*0.15; sz=z+math.cos(a)*0.15
        lug=sphere(label+"_lug_%02d"%i,(x+0.11,sy,sz),(0.035,0.035,0.035),M["chrome"],body=False);assembly.append(lug)
    wheel_assemblies.append(assembly)
    return assembly

def box_wheel(name,loc,dims,mat,bevel,angle):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name="WHEEL_"+name;o.dimensions=dims;o.rotation_euler=(angle,0,0)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(mat)
    if bevel>0:
        mod=o.modifiers.new("Tread_edge_bevel","BEVEL");mod.width=bevel;mod.segments=1
        bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode="EDIT");bpy.ops.mesh.select_all(action="SELECT");bpy.ops.uv.cube_project(cube_size=1.0);bpy.ops.object.mode_set(mode="OBJECT")
    return o

for label,x,y in (("FL",-0.96,1.45),("FR",0.96,1.45),("RL",-0.96,-1.45),("RR",0.96,-1.45)):
    make_wheel(label,x,y,0.43)

# Preview-only ground, camera, sun and world.
groundmat=bpy.data.materials.new("Preview_Ground");groundmat.diffuse_color=(0.20,0.24,0.19,1)
bpy.ops.mesh.primitive_plane_add(size=22,location=(0,0,-0.08));ground=bpy.context.object;ground.name="PREVIEW_GROUND";ground.data.materials.append(groundmat)
world=bpy.data.worlds.new("Kivala4x4_World");bpy.context.scene.world=world;world.use_nodes=True
world.node_tree.nodes["Background"].inputs[0].default_value=(0.28,0.34,0.40,1);world.node_tree.nodes["Background"].inputs[1].default_value=0.55
ld=bpy.data.lights.new("Kivala4x4_Sun","SUN");lo=bpy.data.objects.new("Kivala4x4_Sun",ld);bpy.context.collection.objects.link(lo);lo.rotation_euler=(math.radians(32),math.radians(-25),math.radians(-28));ld.energy=2.0
cd=bpy.data.cameras.new("Kivala4x4_Camera");cam=bpy.data.objects.new("Kivala4x4_Camera",cd);bpy.context.collection.objects.link(cam);cam.location=(8,-8,6);target=Vector((0,0,1.0));cam.rotation_euler=(target-Vector(cam.location)).to_track_quat("-Z","Y").to_euler();cd.lens=55
scene=bpy.context.scene;scene.camera=cam;scene.render.engine="BLENDER_WORKBENCH";scene.display.shading.light="STUDIO";scene.display.shading.color_type="MATERIAL";scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True
scene.render.resolution_x=1200;scene.render.resolution_y=900;scene.render.resolution_percentage=85;scene.render.image_settings.file_format="PNG";scene.render.filepath=os.path.join(OUT,"kivala_utility_4x4_preview.png")
# Save editable source and render.
bpy.ops.wm.save_as_mainfile(filepath=SRC)
bpy.ops.render.render(write_still=True)

def export_selection(objects,path):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects: ob.select_set(True);bpy.context.view_layer.objects.active=ob
    bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True,export_yup=True,export_cameras=False,export_lights=False)

body_path=os.path.join(OUT,"kivala_utility_4x4_body.glb")
export_selection(body_objs,body_path)
wheel_path=os.path.join(OUT,"kivala_utility_4x4_wheel.glb")
# Center the reusable wheel asset at its own origin before export. The editable
# source .blend was already saved with all four wheels in vehicle positions.
wheel_center=Vector((-0.96,1.45,0.43))
for wheel_object in wheel_assemblies[0]:
    wheel_object.location -= wheel_center
export_selection(wheel_assemblies[0],wheel_path)
body_tris=sum(len(p.vertices)-2 for o in body_objs for p in o.data.polygons)
wheel_tris=sum(len(p.vertices)-2 for o in wheel_assemblies[0] for p in o.data.polygons)
manifest={"asset_id":"KYL-VEH-4X4-001","name":"Kivala Ranger Utility 4x4","category":"vehicles/offroad","version":"1.0.0","source_blend":"art_source/vehicles/kivala_utility_4x4.blend","body_glb":"godot/assets/vehicles/kivala_utility_4x4/kivala_utility_4x4_body.glb","wheel_glb":"godot/assets/vehicles/kivala_utility_4x4/kivala_utility_4x4_wheel.glb","preview":"godot/assets/vehicles/kivala_utility_4x4/kivala_utility_4x4_preview.png","body_mesh_objects":len(body_objs),"body_triangles":body_tris,"wheel_mesh_objects":len(wheel_assemblies[0]),"wheel_triangles":wheel_tris,"pbr_materials":list(M.keys()),"texture_maps":18,"texture_resolution":256,"dimensions_meters":{"length":4.8,"width":2.1,"height":2.4},"features":["original Kivala Ranger 4x4 body","front and rear bumpers","underbody protection","cab with tinted windows","interior seats and dashboard","steering wheel and gear shifter","cargo bed and roll bar","roof rack","snorkel","front grille and headlights","rear brake lights","four reusable off-road wheel meshes","rear spare tyre"],"physics":"Godot VehicleBody3D scene and wheel physics integration pending","lod":"LOD1 exports pending","verification":"Blender source, body GLB, wheel GLB and preview generated; Godot import, LOD, vehicle physics and player entry/exit pending"}
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f:json.dump(manifest,f,indent=2)
print("KIVALA_UTILITY_4X4_EXPORT_OK",json.dumps({"body_meshes":len(body_objs),"body_triangles":body_tris,"wheel_meshes":len(wheel_assemblies[0]),"wheel_triangles":wheel_tris,"body_bytes":os.path.getsize(body_path),"wheel_bytes":os.path.getsize(wheel_path)}))

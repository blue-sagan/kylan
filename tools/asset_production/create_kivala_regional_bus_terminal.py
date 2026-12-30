import bpy, math, os
from mathutils import Vector

ROOT=r"C:\KYLAN"
OUT=os.path.join(ROOT,"godot","assets","architecture","kivala_bus_terminal")
SRC=os.path.join(ROOT,"art_source","architecture")
LIB=os.path.join(ROOT,"godot","assets","architecture","kivala_health_centre")
os.makedirs(OUT,exist_ok=True);os.makedirs(SRC,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)

def mat(name,prefix,rough=0.72,metal=0.0):
    palette={
        "mat_clinic_concrete":(0.43,0.40,0.35,1),
        "mat_clinic_corrugated_roof":(0.12,0.16,0.18,1),
        "mat_clinic_warm_plaster":(0.76,0.68,0.53,1),
        "mat_clinic_medical_green":(0.035,0.25,0.16,1),
        "mat_clinic_galvanized_metal":(0.42,0.47,0.45,1),
        "mat_clinic_tinted_glass":(0.08,0.22,0.25,1),
        "mat_clinic_timber":(0.34,0.19,0.10,1),
        "mat_clinic_safety_yellow":(0.95,0.63,0.08,1),
        "mat_clinic_dark":(0.035,0.045,0.045,1),
        "mat_clinic_white":(0.86,0.87,0.82,1)
    }
    m=bpy.data.materials.new(name);m.diffuse_color=palette.get(prefix,(0.5,0.5,0.5,1));m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF");p.inputs["Roughness"].default_value=rough;p.inputs["Metallic"].default_value=metal
    for suffix in ("basecolor","normal","roughness"):
        im=bpy.data.images.load(os.path.join(LIB,prefix+"_"+suffix+".png"),check_existing=True);im.pack()
        if suffix!="basecolor":im.colorspace_settings.name="Non-Color"
        t=m.node_tree.nodes.new("ShaderNodeTexImage");t.image=im
        if suffix=="basecolor":m.node_tree.links.new(t.outputs["Color"],p.inputs["Base Color"])
        elif suffix=="normal":
            n=m.node_tree.nodes.new("ShaderNodeNormalMap");m.node_tree.links.new(t.outputs["Color"],n.inputs["Color"]);m.node_tree.links.new(n.outputs["Normal"],p.inputs["Normal"])
        else:m.node_tree.links.new(t.outputs["Color"],p.inputs["Roughness"])
    return m
concrete=mat("MAT_Terminal_Concrete","mat_clinic_concrete")
roof=mat("MAT_Terminal_Corrugated_Roof","mat_clinic_corrugated_roof",0.46,0.6)
plaster=mat("MAT_Terminal_Warm_Plaster","mat_clinic_warm_plaster")
green=mat("MAT_Terminal_Transit_Green","mat_clinic_medical_green",0.5)
metal=mat("MAT_Terminal_Galvanized","mat_clinic_galvanized_metal",0.42,0.65)
glass=mat("MAT_Terminal_Glass","mat_clinic_tinted_glass",0.2,0.25)
wood=mat("MAT_Terminal_Timber","mat_clinic_timber")
yellow=mat("MAT_Terminal_Safety_Yellow","mat_clinic_safety_yellow")
dark=mat("MAT_Terminal_Dark","mat_clinic_dark")
white=mat("MAT_Terminal_White","mat_clinic_white")

def cube(name,loc,scale,m,bev=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(m)
    if bev:
        b=o.modifiers.new("Edge radius","BEVEL");b.width=bev;b.segments=2;o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    return o
def cyl(name,loc,r,d,m,verts=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=r,depth=d,location=loc);o=bpy.context.object;o.name=name;o.data.materials.append(m);return o
def text(body,name,loc,size,m):
    c=bpy.data.curves.new(name,"FONT");c.body=body;c.size=size;c.extrude=.008;c.align_x="CENTER";o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);o.location=loc;o.rotation_euler=(math.pi/2,0,0);o.data.materials.append(m);return o

# Site apron and raised pedestrian concourse.
cube("Terminal concrete forecourt",(0,-13,.12),(52,30,.24),concrete,.08)
cube("Raised passenger concourse",(0,1,.28),(48,20,.56),concrete,.08)
for x in (-22,22):
    cube("Concourse edge kerb",(x,1,.55),(.35,20,.5),yellow,.04)
# Ticket hall and administration block.
cube("Ticket hall foundation",(0,10,.22),(34,12,.44),concrete,.05)
cube("Ticket hall rear wall",(0,15,2.5),(33,.22,4.6),plaster,.025)
for x in (-16.4,16.4):cube("Ticket hall side wall",(x,10,2.5),(.22,10,4.6),plaster,.025)
for x in (-11,-5,1,7,13):
    cube("Ticket hall glazed bay",(x,9.86,2.55),(5.3,.10,3.2),glass,.015)
    cube("Ticket hall mullion",(x-2.55,9.75,2.55),(.12,.18,3.4),green)
    cube("Ticket hall mullion",(x+2.55,9.75,2.55),(.12,.18,3.4),green)
cube("Ticket hall roof",(0,10,4.92),(34.6,12.6,.24),roof,.04)
cube("Ticket counter",(0,12,1.15),(13,.8,1.1),wood,.04)
for x in (-5,-2.5,0,2.5,5):
    cube("Ticket window frame",(x,11.52,2.65),(2.1,.12,1.4),green,.025)
    cube("Ticket window glass",(x,11.43,2.65),(1.8,.05,1.1),glass)
cube("Ticket fascia sign",(0,9.62,4.25),(12,.18,.8),green,.04)
text("KIVALA REGIONAL BUS TERMINAL","Terminal fascia lettering",(0,9.49,4.05),.52,white)
# Covered bus bays, long-span canopy and structural columns.
for x in (-16,-8,0,8,16):
    for y in (-8,4):
        cyl("Canopy steel column",(x,y,3.2),.16,6.4,metal,16)
        cube("Column base plate",(x,y,.25),(.7,.7,.18),yellow,.03)
for side in (-1,1):
    p=cube("Canopy roof plane",(0,side*6,6.35),(45,7.2,.22),roof,.035);p.rotation_euler[0]=-side*math.radians(5)
    cube("Canopy gutter",(0,side*9.6,6.05),(45,.22,.2),metal,.03)
cube("Canopy ridge beam",(0,0,6.7),(45,.35,.32),metal,.05)
# Three numbered bus bays and boarding islands.
for i,x in enumerate((-12,0,12),1):
    cube("Bus bay boarding island",(x,-1,.38),(9,13,.36),concrete,.05)
    cube("Bus bay yellow edge",(x,-7.55,.59),(9,.18,.12),yellow)
    cube("Bus bay number panel",(x,-8.1,4.75),(3.4,.14,.7),green,.03)
    text("%02d"%i,"Bus bay number",(x,-8.22,4.55),.42,white)
    for dx in (-3,3):
        cube("Wheel stop",(x+dx,-3,.62),(.22,1.1,.22),yellow,.025)
# Passenger benches, bins, route boards, lights and ticket queue rails.
for x in (-17,-10,-3,4,11,18):
    cube("Passenger bench seat",(x,-2,1.0),(2.5,.55,.18),wood,.08)
    for dx in (-.9,.9):
        cube("Bench leg",(x+dx,-2,.72),(.12,.16,.55),metal)
    cube("Bench backrest",(x,-1.7,1.48),(2.5,.16,.85),wood,.06)
for x in (-20,20):
    cube("Waste bin body",(x,-4,1.0),(.8,.8,1.6),green,.08)
    cube("Waste bin lid",(x,-4,1.85),(.9,.9,.18),metal,.05)
for x in (-18,18):
    cube("Route information board",(x,5,2.5),(3,.18,3.4),green,.04)
    text("ROUTES","Route board heading",(x,4.87,3.65),.32,white)
for x in (-6,-3,3,6):
    for y in (7.0,8.5):
        cyl("Queue rail post",(x,y,1.1),.06,2.2,metal,12)
    cube("Queue rail",(x,7.75,1.8),(3,.06,.08),metal)
# Signage, public address speakers and street lighting.
for x in (-19,19):
    cube("Terminal direction sign",(x,-10,3.2),(3.6,.16,.8),green,.03)
    text("ARRIVALS" if x<0 else "DEPARTURES","Terminal direction lettering",(x,-10.12,3.0),.3,white)
for x in (-20,-10,10,20):
    cyl("PA speaker pole",(x,3,4.0),.08,8.0,metal,12)
    cube("PA speaker",(x,3,7.5),(.55,.42,.75),dark,.05)
for x in (-23,23):
    cyl("Forecourt light pole",(x,-15,4.0),.09,8.0,metal,12)
    cube("Forecourt LED luminaire",(x,-15,8.0),(.8,.35,.18),yellow,.04)
# Marked taxi / minibus holding lane and access barriers.
for x in (-21,-14,-7,0,7,14,21):
    cube("Taxi stand lane marking",(x,-22,.27),(.12,7,.04),white)
for x in (-23,23):
    cube("Entry barrier pedestal",(x,-25,.8),(.8,.8,1.6),yellow,.06)
    cube("Barrier arm",(x,-25,1.65),(5,.14,.14),white,.03)
# Perimeter fence along terminal rear and sides.
for x in range(-23,24,3):
    cube("Rear fence post",(x,18,1.5),(.16,.16,3),metal)
for y in range(-22,19,3):
    cube("Side fence post",(24,y,1.5),(.16,.16,3),metal)
for z in (1.0,2.0):
    cube("Rear fence rail",(0,18,z),(48,.08,.1),metal)
    cube("Side fence rail",(24,-2,z),(.08,40,.1),metal)
# Camera and light for source preview.
bpy.ops.object.camera_add(location=(52,-58,36));cam=bpy.context.object;cam.name="PREVIEW_CAMERA";cam.rotation_euler=(Vector((0,-1,2))-cam.location).to_track_quat("-Z","Y").to_euler();cam.data.lens=52;bpy.context.scene.camera=cam
bpy.ops.object.light_add(type="AREA",location=(0,-20,34));light=bpy.context.object;light.name="PREVIEW_KEY";light.data.energy=4200;light.data.shape="DISK";light.data.size=28;light.rotation_euler=(Vector((0,0,1))-light.location).to_track_quat("-Z","Y").to_euler()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC,"kivala_regional_bus_terminal.blend"))
bpy.ops.object.select_all(action="DESELECT")
for o in bpy.context.scene.objects:
    if o.type=="MESH":o.select_set(True)
bpy.context.view_layer.objects.active=next(o for o in bpy.context.scene.objects if o.type=="MESH")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"kivala_regional_bus_terminal.glb"),export_format="GLB",use_selection=True,export_apply=True)
print("KYLAN_BUS_TERMINAL_EXPORT_OK",len([o for o in bpy.context.scene.objects if o.type=="MESH"]))

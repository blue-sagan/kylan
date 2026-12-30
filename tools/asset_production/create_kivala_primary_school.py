import bpy, math, os
from mathutils import Vector

ROOT=r"C:\KYLAN"
OUT=os.path.join(ROOT,"godot","assets","architecture","kivala_primary_school")
SRC=os.path.join(ROOT,"art_source","architecture")
LIB=os.path.join(ROOT,"godot","assets","architecture","kivala_health_centre")
os.makedirs(OUT,exist_ok=True);os.makedirs(SRC,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)

def pbr(name,prefix,base,rough=0.75,metal=0.0):
    m=bpy.data.materials.new(name);m.diffuse_color=(*base,1);m.use_nodes=True
    nodes=m.node_tree.nodes;links=m.node_tree.links;p=nodes.get("Principled BSDF")
    p.inputs["Roughness"].default_value=rough;p.inputs["Metallic"].default_value=metal
    for suffix in ("basecolor","normal","roughness"):
        path=os.path.join(LIB,prefix+"_"+suffix+".png")
        image=bpy.data.images.load(path,check_existing=True);image.pack()
        if suffix in ("normal","roughness"):image.colorspace_settings.name="Non-Color"
        tex=nodes.new("ShaderNodeTexImage");tex.image=image;tex.label=suffix
        if suffix=="basecolor":links.new(tex.outputs["Color"],p.inputs["Base Color"])
        elif suffix=="normal":
            n=nodes.new("ShaderNodeNormalMap");links.new(tex.outputs["Color"],n.inputs["Color"]);links.new(n.outputs["Normal"],p.inputs["Normal"])
        else:links.new(tex.outputs["Color"],p.inputs["Roughness"])
    return m
cream=pbr("MAT_School_Warm_Plaster","mat_clinic_warm_plaster",(0.72,0.65,0.49))
white=pbr("MAT_School_Interior_White","mat_clinic_white",(0.82,0.84,0.79))
green=pbr("MAT_School_Education_Green","mat_clinic_medical_green",(0.035,0.24,0.16),0.55)
roof=pbr("MAT_School_Corrugated_Roof","mat_clinic_corrugated_roof",(0.11,0.15,0.16),0.48,0.65)
metal=pbr("MAT_School_Galvanized_Metal","mat_clinic_galvanized_metal",(0.36,0.40,0.39),0.42,0.7)
glass=pbr("MAT_School_Glass","mat_clinic_tinted_glass",(0.08,0.19,0.21),0.22,0.25)
wood=pbr("MAT_School_Timber","mat_clinic_timber",(0.24,0.13,0.065))
concrete=pbr("MAT_School_Concrete","mat_clinic_concrete",(0.38,0.37,0.33))
yellow=pbr("MAT_School_Safety_Yellow","mat_clinic_safety_yellow",(0.85,0.56,0.08))
chalk= pbr("MAT_School_Chalkboard","mat_clinic_deep_green",(0.018,0.10,0.075),0.85)
red=pbr("MAT_School_Crest_Red","mat_clinic_cross_red",(0.72,0.035,0.025),0.5)
black=pbr("MAT_School_Dark","mat_clinic_dark",(0.035,0.04,0.035),0.75)

def cube(name,loc,scale,material,bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(material)
    if bevel:
        b=o.modifiers.new("Softened edges","BEVEL");b.width=bevel;b.segments=2;o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    return o
def cyl(name,loc,radius,depth,material,vertices=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=radius,depth=depth,location=loc);o=bpy.context.object;o.name=name;o.data.materials.append(material);return o
def txt(body,name,loc,size,material,rot=(math.pi/2,0,0)):
    c=bpy.data.curves.new(name,"FONT");c.body=body;c.size=size;c.extrude=0.008;c.align_x='CENTER';o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);o.location=loc;o.rotation_euler=rot;o.data.materials.append(material);return o
def gable_end(name,x):
    mesh=bpy.data.meshes.new(name+"_Mesh");mesh.from_pydata([(x,-4.1,3.5),(x,0,5.2),(x,4.1,3.5)],[],[(0,1,2)]);mesh.materials.append(cream);o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o);s=o.modifiers.new("Gable thickness","SOLIDIFY");s.thickness=0.16;return o
def gable(name,y):
    mesh=bpy.data.meshes.new(name+"_Mesh");mesh.from_pydata([(-12.6,y,3.4),(0,y,5.0),(12.6,y,3.4)],[],[(0,1,2)]);mesh.materials.append(cream);o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o);s=o.modifiers.new("Gable thickness","SOLIDIFY");s.thickness=0.16;return o

# Main classroom block: three connected classrooms with an internal corridor.
cube("School foundation",(0,0,0.18),(26.0,9.2,0.36),concrete,0.08)
cube("Classroom floor",(0,0,0.42),(25.5,8.7,0.12),white,0.025)
# Side walls, rear wall and three classroom front bays with door/window openings.
for side in (-1,1):
    cube("Long side wall",(side*12.55,0,1.85),(0.2,8.2,3.3),cream,0.025)
    gable_end("School end gable",side*12.6)
cube("Rear wall",(0,4.05,1.85),(25.1,0.2,3.3),cream,0.025)
# Front elevation bays; each classroom has a central door and two glazed windows.
for centre in (-8.0,0.0,8.0):
    for x0,x1 in [(-4.0,-3.425),(-2.175,-0.65),(0.65,2.175),(3.425,4.0)]:
        cube("Front wall pier",(centre+(x0+x1)/2,-4.05,1.85),(x1-x0,0.2,3.3),cream)
    cube("Door lintel",(centre,-4.05,3.05),(1.7,0.2,0.9),cream)
    cube("Door frame",(centre,-4.14,1.55),(1.3,0.12,2.4),green,0.03)
    cube("Door leaf",(centre,-4.22,1.55),(1.08,0.05,2.15),wood,0.025)
    cube("Door handle",(centre+0.38,-4.26,1.55),(0.04,0.04,0.38),metal,0.01)
    for wx in (centre-2.8,centre+2.8):
        cube("Window masonry sill",(wx,-4.05,1.1),(1.4,0.2,1.1),cream)
        cube("Window masonry lintel",(wx,-4.05,3.0),(1.4,0.2,1.0),cream)
        cube("Window green frame",(wx,-4.14,2.05),(1.25,0.12,1.25),green,0.025)
        cube("Window glass",(wx,-4.22,2.05),(1.05,0.04,1.02),glass,0.015)
        cube("Window vertical mullion",(wx,-4.25,2.05),(0.04,0.04,1.08),white)
        for j in range(5):
            cube("Window grille",(wx-0.46+j*0.23,-4.27,2.05),(0.025,0.04,1.1),metal)
    # Classroom partitions and interior chalkboards.
    cube("Classroom divider",(centre+4.0,0,1.75),(0.14,8.0,2.9),white,0.015)
    cube("Classroom chalkboard",(centre,3.88,2.0),(3.8,0.08,1.35),chalk,0.025)
    cube("Chalkboard timber tray",(centre,3.78,1.3),(3.9,0.18,0.1),wood,0.015)
    txt("LEARN • GROW • BUILD","Classroom motto",(centre,3.82,2.45),0.2,white)
    cube("Teacher desk",(centre,2.45,0.95),(1.7,0.85,0.95),wood,0.035)
    for row in range(3):
        for col in range(3):
            x=centre-2.0+col*2.0;y=-0.2+row*1.05
            cube("Student desk top",(x,y,1.05),(1.1,0.62,0.12),wood,0.025)
            for legx in (-0.45,0.45):
                for legy in (-0.22,0.22):cube("Student desk leg",(x+legx,y+legy,0.76),(0.055,0.055,0.55),metal)
            cube("Student bench seat",(x,y-0.48,0.68),(1.0,0.28,0.1),wood,0.02)
# Pitched roof, ridge along the classroom block length.
for side in (-1,1):
    p=cube("School roof plane",(0,side*2.55,4.35),(26.4,5.7,0.16),roof,0.025);p.rotation_euler[0]=-side*math.radians(18)
    for i in range(55):
        x=-12.5+i*0.46
        rib=cube("Roof seam",(x,side*2.55,4.35),(0.04,5.7,0.045),metal,0.008);rib.rotation_euler[0]=-side*math.radians(18)
cube("Roof ridge cap",(0,0,5.18),(26.6,0.24,0.18),metal,0.05)
# Continuous covered veranda and access ramp.
cube("School veranda canopy",(0,-5.15,3.45),(27.0,2.0,0.18),roof,0.035)
cube("School veranda deck",(0,-5.1,0.42),(27.0,2.0,0.16),concrete,0.025)
for x in range(-12,13,4):cube("Veranda column",(x,-6.0,1.9),(0.14,0.14,3.0),green,0.02)
cube("Accessible school ramp",(0,-7.1,0.12),(2.4,2.2,0.24),concrete,0.05)
# Prominent school signage and crest.
cube("School sign board",(0,-4.22,3.34),(4.4,0.18,0.42),green,0.035)
txt("KIVALA PRIMARY SCHOOL","School name sign",(0,-4.34,3.27),0.25,white)
cube("School crest shield",(0,-4.35,2.35),(0.75,0.12,0.65),white,0.05)
cube("School crest crossbar",(0,-4.43,2.35),(0.48,0.04,0.08),red)
# Assembly shade structure at the front side of the compound.
cube("Assembly pavilion slab",(0,-11.0,0.16),(12.0,8.0,0.32),concrete,0.06)
cube("Assembly pavilion roof",(0,-11.0,4.1),(12.5,8.5,0.18),roof,0.03)
for x in (-5.7,5.7):
    for y in (-14.7,-7.3):cube("Assembly pavilion column",(x,y,2.1),(0.16,0.16,4.0),green,0.02)
# School flagpole and flag.
cyl("School flagpole",(8.0,-13.0,4.2),0.055,8.2,metal,16)
cube("School flag",(8.75,-13.0,7.0),(1.45,0.05,0.75),green,0.015)
cube("Flag centre stripe",(8.75,-13.04,7.0),(1.45,0.025,0.22),white)
# Water tank stand and tank.
for x in (-10.5,-9.0):
    for y in (2.0,3.5):cube("School tank support",(x,y,4.0),(0.1,0.1,1.1),metal)
cube("School tank platform",(-9.75,2.75,4.6),(2.1,2.1,0.12),metal)
cyl("School rainwater tank",(-9.75,2.75,5.35),0.9,1.35,green,32)
cyl("School tank lid",(-9.75,2.75,6.08),0.92,0.12,black,32)
# Separate latrine block, clearly away from classroom entrances.
cube("Latrine block foundation",(16.0,2.0,0.16),(5.2,4.4,0.32),concrete,0.05)
cube("Latrine block walls",(16.0,2.0,1.6),(5.0,4.2,2.9),cream,0.025)
cube("Latrine roof",(16.0,2.0,3.1),(5.4,4.6,0.16),roof,0.02)
for x in (14.8,17.2):
    cube("Latrine door frame",(x,-0.16,1.35),(1.0,0.12,2.25),green,0.025)
    cube("Latrine door",(x,-0.24,1.35),(0.82,0.05,2.05),wood,0.02)
txt("SANITATION","Latrine label",(16.0,-0.28,2.75),0.24,green)
# Playground, activity markings, benches, waste bins and compound fence.
cube("Playground court",(0,-18.0,0.05),(28.0,8.0,0.1),concrete)
for x in (-12.0,12.0):cube("Court boundary line",(x,-18.0,0.12),(0.06,7.5,0.025),white)
cube("Court centre line",(0,-18.0,0.12),(0.06,7.5,0.025),yellow)
for x in (-6.0,6.0):cube("Playground goal post",(x,-18.0,1.1),(0.12,0.12,2.2),green)
for x in (-5.0,5.0):cube("School yard bench",(x,-8.0,0.75),(2.0,0.5,0.12),wood,0.025)
for x in (-12.0,12.0):
    for y in (-15.0,-8.0,0.0,7.0):
        cube("School perimeter fence post",(x,y,1.2),(0.16,0.16,2.4),metal)
for y in (-15.0,-8.0,0.0,7.0):
    cube("School perimeter fence rail",(0,y,1.0),(24.0,0.08,0.12),metal)
    cube("School perimeter fence upper rail",(0,y,1.8),(24.0,0.08,0.12),metal)
for x in (-13.0,13.0):
    cyl("School waste bin",(x,-6.5,0.75),0.28,0.9,green,20)
# Preview camera and area light.
bpy.ops.object.camera_add(location=(29,-37,24));cam=bpy.context.object;cam.name="PREVIEW_CAMERA";cam.rotation_euler=(Vector((0,-4,2.3))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=52;bpy.context.scene.camera=cam
bpy.ops.object.light_add(type='AREA',location=(0,-16,28));light=bpy.context.object;light.name="PREVIEW_KEY";light.data.energy=2400;light.data.shape='DISK';light.data.size=18;light.rotation_euler=(Vector((0,-4,1))-light.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC,"kivala_community_primary_school.blend"))
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.context.scene.objects:
    if o.type=='MESH':o.select_set(True)
bpy.context.view_layer.objects.active=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"kivala_community_primary_school.glb"),export_format='GLB',use_selection=True,export_apply=True)
print("KYLAN_PRIMARY_SCHOOL_EXPORT_OK",len([o for o in bpy.context.scene.objects if o.type=='MESH']))

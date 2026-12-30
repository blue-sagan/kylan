import bpy, math, os
from mathutils import Vector

ROOT=r"C:\KYLAN"
OUT=os.path.join(ROOT,"godot","assets","architecture","kivala_produce_depot")
SRC=os.path.join(ROOT,"art_source","architecture")
LIB=os.path.join(ROOT,"godot","assets","architecture","kivala_health_centre")
os.makedirs(OUT,exist_ok=True);os.makedirs(SRC,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)

def pbr(name,prefix,base,rough=0.75,metal=0.0):
    m=bpy.data.materials.new(name);m.diffuse_color=(*base,1);m.use_nodes=True
    nodes=m.node_tree.nodes;links=m.node_tree.links;p=nodes.get("Principled BSDF")
    p.inputs["Roughness"].default_value=rough;p.inputs["Metallic"].default_value=metal
    for suffix in ("basecolor","normal","roughness"):
        image=bpy.data.images.load(os.path.join(LIB,prefix+"_"+suffix+".png"),check_existing=True);image.pack()
        if suffix in ("normal","roughness"):image.colorspace_settings.name="Non-Color"
        tex=nodes.new("ShaderNodeTexImage");tex.image=image
        if suffix=="basecolor":links.new(tex.outputs["Color"],p.inputs["Base Color"])
        elif suffix=="normal":
            n=nodes.new("ShaderNodeNormalMap");links.new(tex.outputs["Color"],n.inputs["Color"]);links.new(n.outputs["Normal"],p.inputs["Normal"])
        else:links.new(tex.outputs["Color"],p.inputs["Roughness"])
    return m
concrete=pbr("MAT_Depot_Concrete","mat_clinic_concrete",(0.38,0.37,0.33))
metal=pbr("MAT_Depot_Galvanized","mat_clinic_galvanized_metal",(0.36,0.40,0.39),0.42,0.7)
roof=pbr("MAT_Depot_Corrugated_Roof","mat_clinic_corrugated_roof",(0.11,0.15,0.16),0.48,0.65)
cream=pbr("MAT_Depot_Office_Plaster","mat_clinic_warm_plaster",(0.72,0.65,0.49))
green=pbr("MAT_Depot_Industrial_Green","mat_clinic_medical_green",(0.035,0.24,0.16),0.55)
glass=pbr("MAT_Depot_Glass","mat_clinic_tinted_glass",(0.08,0.19,0.21),0.22,0.25)
wood=pbr("MAT_Depot_Timber","mat_clinic_timber",(0.24,0.13,0.065))
yellow=pbr("MAT_Depot_Safety_Yellow","mat_clinic_safety_yellow",(0.85,0.56,0.08))
dark=pbr("MAT_Depot_Dark","mat_clinic_dark",(0.035,0.04,0.035))
red=pbr("MAT_Depot_Safety_Red","mat_clinic_cross_red",(0.72,0.035,0.025),0.5)
white=pbr("MAT_Depot_White","mat_clinic_white",(0.82,0.84,0.79))

def cube(name,loc,scale,material,bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(material)
    if bevel:
        b=o.modifiers.new("Soft industrial edges","BEVEL");b.width=bevel;b.segments=2;o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    return o
def cyl(name,loc,radius,depth,material,vertices=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=radius,depth=depth,location=loc);o=bpy.context.object;o.name=name;o.data.materials.append(material);return o
def txt(body,name,loc,size,material):
    c=bpy.data.curves.new(name,"FONT");c.body=body;c.size=size;c.extrude=0.008;c.align_x='CENTER';o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);o.location=loc;o.rotation_euler=(math.pi/2,0,0);o.data.materials.append(material);return o
def gable_end(name,x):
    mesh=bpy.data.meshes.new(name+"_Mesh");mesh.from_pydata([(x,-9.0,6.0),(x,0,8.1),(x,9.0,6.0)],[],[(0,1,2)]);mesh.materials.append(metal);o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o);s=o.modifiers.new("Industrial gable thickness","SOLIDIFY");s.thickness=0.22;return o

# Warehouse shell, raised plinth and loading apron.
cube("Warehouse foundation",(0,0,0.2),(29.0,19.0,0.4),concrete,0.08)
cube("Warehouse interior slab",(0,0,0.43),(28.5,18.5,0.12),white,0.025)
for side in (-1,1):
    cube("Warehouse side wall",(side*14.05,0,3.15),(0.22,18.0,5.7),metal,0.025)
    gable_end("Warehouse end gable",side*14.05)
cube("Warehouse rear wall",(0,9.05,3.15),(28.1,0.22,5.7),metal,0.025)
# Front elevation: two wide loading-door openings.
for x0,x1 in [(-14.0,-9.5),(-4.5,-1.5),(1.5,4.5),(9.5,14.0)]:
    cube("Warehouse front wall pier",((x0+x1)/2,-9.05,3.15),(x1-x0,0.22,5.7),metal)
for x in (-7.0,7.0):
    cube("Loading door lintel",(x,-9.05,5.65),(5.0,0.22,0.7),metal)
    cube("Roller shutter frame",(x,-9.18,2.95),(4.8,0.18,5.1),green,0.035)
    cube("Roller shutter door",(x,-9.29,2.95),(4.45,0.06,4.65),dark,0.025)
    for row in range(13):
        cube("Roller shutter slat",(x,-9.34,0.85+row*0.34),(4.42,0.025,0.035),metal,0.008)
    for dx in (-2.55,2.55):
        cube("Loading bay bollard",(x+dx,-9.8,0.85),(0.18,0.18,1.7),yellow,0.025)
    cube("Loading dock platform",(x,-11.0,0.95),(7.0,3.0,1.1),concrete,0.05)
    cube("Dock edge safety stripe",(x,-12.52,1.52),(7.0,0.08,0.12),yellow)
    for side in (-1,1):
        cube("Dock ramp",(x+side*3.3,-11.1,0.52),(1.1,3.0,0.75),concrete,0.04)
# Office annex with separate entry and glazing.
cube("Depot office foundation",(-18.2,-1.0,0.18),(7.0,10.0,0.36),concrete,0.05)
cube("Depot office walls",(-18.2,-1.0,1.85),(6.7,9.7,3.3),cream,0.025)
cube("Office roof",(-18.2,-1.0,3.6),(7.1,10.1,0.18),roof,0.03)
cube("Office front door",(-18.2,-5.92,1.5),(1.1,0.1,2.3),green,0.025)
for x in (-20.4,-16.0):
    cube("Office window frame",(x,-5.95,2.1),(1.5,0.12,1.2),green,0.02)
    cube("Office window glass",(x,-6.03,2.1),(1.25,0.04,0.95),glass)
cube("Office fascia sign",(-18.2,-6.1,3.0),(4.6,0.14,0.5),green,0.025)
txt("DEPOT OFFICE","Depot office sign",(-18.2,-6.2,2.92),0.25,white)
# Pitched warehouse roof with corrugated sheets and long ridge.
for side in (-1,1):
    p=cube("Warehouse roof plane",(0,side*5.2,7.0),(29.4,8.0,0.18),roof,0.025);p.rotation_euler[0]=-side*math.radians(16)
    for i in range(60):
        x=-14.2+i*0.48
        rib=cube("Warehouse roof seam",(x,side*5.2,7.0),(0.04,8.0,0.045),metal,0.008);rib.rotation_euler[0]=-side*math.radians(16)
cube("Warehouse ridge cap",(0,0,8.1),(29.6,0.28,0.2),metal,0.05)
# Industrial ventilation, rainwater, lights and external pipework.
for x in (-10,-5,0,5,10):
    cube("Roof ventilation curb",(x,1.0,7.1),(1.0,1.0,0.35),metal,0.025)
    cyl("Roof extraction fan",(x,1.0,7.55),0.38,0.35,dark,24)
    cyl("Fan grille",(x,1.0,7.76),0.29,0.05,metal,24)
for side in (-1,1):
    cube("Warehouse gutter",(side*14.4,0,4.0),(0.24,18.2,0.16),metal,0.025)
    cyl("Warehouse downpipe",(side*14.35,8.3,2.0),0.07,3.9,metal,12)
for x in (-12,-4,4,12):
    cube("Exterior security light arm",(x,-9.4,5.5),(0.12,0.8,0.12),metal)
    cube("Exterior security light",(x,-9.8,5.45),(0.45,0.3,0.16),yellow,0.025)
# Three grain silos on the service side.
for index,x in enumerate((18.0,23.0,28.0)):
    cyl("Grain silo body",(x,2.0,4.7),2.0,8.8,metal,32)
    bpy.ops.mesh.primitive_cone_add(vertices=32,radius1=2.05,radius2=0.0,depth=1.8,location=(x,2.0,9.95));bpy.context.object.name="Grain silo conical roof";bpy.context.object.data.materials.append(roof)
    cyl("Silo top collar",(x,2.0,10.9),0.25,0.35,dark,20)
    cyl("Silo outlet hopper",(x,2.0,0.3),0.9,0.8,metal,24)
    for y in (0.6,3.4):
        cube("Silo support foot",(x,y,0.6),(0.25,0.25,1.0),metal)
# Elevated conveyor between warehouse and silos.
cube("Grain conveyor body",(20.0,-1.5,5.5),(11.0,1.0,0.7),green,0.04)
for x in (16.0,19.0,22.0,25.0):
    cube("Conveyor support leg",(x,-1.5,2.6),(0.14,0.14,5.8),metal)
# Pallets, produce sacks and crate stacks inside warehouse.
for x in (-10.0,-4.0,2.0,8.0):
    for y in (-4.5,0.0,4.5):
        cube("Timber pallet",(x,y,0.62),(2.0,1.4,0.18),wood,0.025)
        for row in range(2):
            for col in range(3):
                cube("Produce crate",(x-0.55+col*0.55,y-0.35+row*0.7,1.05),(0.48,0.6,0.7),wood,0.025)
# Stacked produce sacks at selected bays.
for x in (-8.0,0.0,8.0):
    for row in range(2):
        for col in range(3):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=0.42,location=(x+col*0.8-0.8,-2.5+row*0.9,1.1))
            o=bpy.context.object;o.name="Grain sack";o.scale=(1.0,0.8,0.75);o.data.materials.append(cream)
# Loading yard safety markings, barriers and perimeter fence.
cube("Loading yard slab",(4.0,-16.0,0.08),(36.0,8.0,0.16),concrete)
for x in (-12.0,-4.0,4.0,12.0):
    cube("Yard lane marking",(x,-16.0,0.18),(0.08,7.5,0.025),yellow)
for x in (-14.0,14.0):
    for y in (-18.0,-12.0,-6.0,0.0,6.0):
        cube("Depot fence post",(x,y,1.4),(0.16,0.16,2.8),metal)
for y in (-18.0,-12.0,-6.0,0.0,6.0):
    cube("Depot fence rail",(0,y,1.0),(28.0,0.08,0.12),metal)
    cube("Depot fence upper rail",(0,y,2.0),(28.0,0.08,0.12),metal)
# Signage and markings.
cube("Depot main sign backing",(0,-9.22,6.0),(8.5,0.18,0.7),green,0.04)
txt("KIVALA AGRICULTURAL PRODUCE DEPOT","Depot main sign",(0,-9.34,5.88),0.32,white)
cube("Loading bay number one sign",(-7.0,-9.4,5.2),(1.0,0.08,0.35),yellow)
txt("01","Bay one number",(-7.0,-9.47,5.12),0.22,dark)
cube("Loading bay number two sign",(7.0,-9.4,5.2),(1.0,0.08,0.35),yellow)
txt("02","Bay two number",(7.0,-9.47,5.12),0.22,dark)
# Preview camera/light.
bpy.ops.object.camera_add(location=(38,-46,29));cam=bpy.context.object;cam.name="PREVIEW_CAMERA";cam.rotation_euler=(Vector((4,-3,3))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=52;bpy.context.scene.camera=cam
bpy.ops.object.light_add(type='AREA',location=(0,-22,32));light=bpy.context.object;light.name="PREVIEW_KEY";light.data.energy=3200;light.data.shape='DISK';light.data.size=22;light.rotation_euler=(Vector((0,-2,2))-light.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC,"kivala_agricultural_produce_depot.blend"))
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.context.scene.objects:
    if o.type=='MESH':o.select_set(True)
bpy.context.view_layer.objects.active=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"kivala_agricultural_produce_depot.glb"),export_format='GLB',use_selection=True,export_apply=True)
print("KYLAN_PRODUCE_DEPOT_EXPORT_OK",len([o for o in bpy.context.scene.objects if o.type=='MESH']))

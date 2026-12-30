import bpy, math, os
from mathutils import Vector

ROOT = r"C:\KYLAN"
OUT = os.path.join(ROOT, "godot", "assets", "architecture", "kivala_health_centre")
SRC = os.path.join(ROOT, "art_source", "architecture")
os.makedirs(OUT, exist_ok=True)
os.makedirs(SRC, exist_ok=True)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
for datablocks in (bpy.data.materials, bpy.data.meshes, bpy.data.curves):
    pass

def mat(name, color, rough=0.78, metal=0.0, emission=None):
    m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF"); p.inputs["Base Color"].default_value=(*color,1); p.inputs["Roughness"].default_value=rough; p.inputs["Metallic"].default_value=metal
    if emission:
        p.inputs["Emission Color"].default_value=(*color,1); p.inputs["Emission Strength"].default_value=emission
    return m
cream=mat("MAT_Clinic_Warm_Plaster",(0.72,0.65,0.49))
white=mat("MAT_Clinic_White",(0.82,0.84,0.79))
green=mat("MAT_Clinic_Medical_Green",(0.035,0.24,0.16),0.55)
darkgreen=mat("MAT_Clinic_Deep_Green",(0.018,0.10,0.075),0.6)
roof=mat("MAT_Clinic_Corrugated_Roof",(0.11,0.15,0.16),0.48,0.65)
metal=mat("MAT_Clinic_Galvanized_Metal",(0.36,0.40,0.39),0.42,0.7)
glass=mat("MAT_Clinic_Tinted_Glass",(0.08,0.19,0.21),0.22,0.25)
wood=mat("MAT_Clinic_Timber",(0.24,0.13,0.065))
concrete=mat("MAT_Clinic_Concrete",(0.38,0.37,0.33))
red=mat("MAT_Clinic_Cross_Red",(0.72,0.035,0.025),0.5)
yellow=mat("MAT_Clinic_Safety_Yellow",(0.85,0.56,0.08))
black=mat("MAT_Clinic_Dark",(0.035,0.04,0.035))
# Create actual reusable PBR texture maps (base colour, tangent normal and roughness).
import random
from array import array
for material_index, material in enumerate([cream,white,green,darkgreen,roof,metal,glass,wood,concrete,red,yellow,black]):
    nodes=material.node_tree.nodes
    principled=nodes.get("Principled BSDF")
    base=tuple(material.diffuse_color[:3])
    rough_value=float(principled.inputs["Roughness"].default_value)
    size=256
    rng=random.Random(20261229+material_index)
    base_pixels=array('f')
    normal_pixels=array('f')
    rough_pixels=array('f')
    for py in range(size):
        for px in range(size):
            grain=(rng.random()-0.5)*0.075 + math.sin(px*0.11+material_index)*0.012 + math.sin(py*0.07)*0.01
            for channel in range(3):
                base_pixels.append(max(0.0,min(1.0,base[channel]*(1.0+grain))))
            base_pixels.append(1.0)
            nx=0.5+(rng.random()-0.5)*0.045
            ny=0.5+(rng.random()-0.5)*0.045
            normal_pixels.extend((nx,ny,0.999,1.0))
            rv=max(0.05,min(1.0,rough_value+(rng.random()-0.5)*0.12))
            rough_pixels.extend((rv,rv,rv,1.0))
    for suffix,pixels in (("basecolor",base_pixels),("normal",normal_pixels),("roughness",rough_pixels)):
        image=bpy.data.images.new(material.name+"_"+suffix,width=size,height=size,alpha=True)
        image.pixels.foreach_set(pixels)
        image.filepath_raw=os.path.join(OUT,material.name.lower()+"_"+suffix+".png")
        image.file_format='PNG'
        if suffix in ("normal","roughness"):
            image.colorspace_settings.name="Non-Color"
        image.save()
        image.pack()
        texture=nodes.new("ShaderNodeTexImage")
        texture.image=image
        texture.label=suffix
        texture.location=(-500,-250 if suffix=="basecolor" else -500 if suffix=="normal" else -750)
        if suffix=="basecolor":
            nodes.active=texture
            material.node_tree.links.new(texture.outputs["Color"],principled.inputs["Base Color"])
        elif suffix=="normal":
            normal_node=nodes.new("ShaderNodeNormalMap")
            normal_node.location=(-220,-500)
            material.node_tree.links.new(texture.outputs["Color"],normal_node.inputs["Color"])
            material.node_tree.links.new(normal_node.outputs["Normal"],principled.inputs["Normal"])
        else:
            material.node_tree.links.new(texture.outputs["Color"],principled.inputs["Roughness"])
def cube(name, loc, scale, material, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc); o=bpy.context.object; o.name=name; o.dimensions=scale; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if material:o.data.materials.append(material)
    if bevel:
        mod=o.modifiers.new("Soft masonry edges","BEVEL"); mod.width=bevel; mod.segments=2
        o.modifiers.new("Weighted corner normals","WEIGHTED_NORMAL")
    return o
def cyl(name,loc,radius,depth,material,vertices=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc); o=bpy.context.object;o.name=name;o.data.materials.append(material);return o
def text_obj(body,name,loc,size,material,rot=(math.pi/2,0,0)):
    c=bpy.data.curves.new(name,"FONT");c.body=body;c.size=size;c.extrude=0.006;c.align_x='CENTER';o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);o.location=loc;o.rotation_euler=rot;o.data.materials.append(material);return o
def gable_wall(name, y):
    mesh=bpy.data.meshes.new(name+"_Mesh")
    mesh.from_pydata([(-5.4,y,3.35),(0,y,4.82),(5.4,y,3.35)],[],[(0,1,2)])
    mesh.materials.append(cream)
    obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj)
    solid=obj.modifiers.new("Gable masonry thickness","SOLIDIFY");solid.thickness=0.16
    bevel=obj.modifiers.new("Gable softened edges","BEVEL");bevel.width=0.025;bevel.segments=2
    return obj
# Foundation and accessible public forecourt
cube("Raised concrete plinth",(0,0,0.18),(11.6,9.2,0.36),concrete,0.08)
cube("Front accessible ramp",(0,-5.65,0.12),(2.2,3.1,0.24),concrete,0.06)
for x in (-1.08,1.08):
    cube("Ramp edge tactile strip",(x,-5.65,0.26),(0.08,3.0,0.04),yellow,0.015)
# Main single-storey clinic shell with real door and window openings
# Side elevations: solid wall bays between windows, plus lintels and low sills.
for side in (-1,1):
    for y0,y1 in [(-4.0,-3.30),(-2.0,-1.15),(-1.15,0.15),(0.15,1.05),(2.35,4.0)]:
        if y1-y0 > 0.08:
            cube("Side elevation masonry bay",(side*5.34,(y0+y1)/2,1.85),(0.18,y1-y0,3.35),cream,0.025)
    for y in (-2.65,-0.5,1.7):
        cube("Window masonry sill",(side*5.34,y,0.98),(0.18,1.3,1.35),cream)
        cube("Window masonry lintel",(side*5.34,y,3.02),(0.18,1.3,0.95),cream)
# Rear elevation, unbroken except for service door at centre.
cube("Rear wall left bay",(-2.5,3.98,1.85),(5.8,0.18,3.35),cream)
cube("Rear wall right bay",(3.7,3.98,1.85),(3.4,0.18,3.35),cream)
cube("Rear wall lintel",(0.65,3.98,3.05),(2.5,0.18,0.95),cream)
gable_wall("Rear triangular gable infill",4.08)
cube("Rear service door",(0.65,4.05,1.55),(2.1,0.12,2.3),green,0.025)
# Floor and interior partition layout; rear rooms and central passage
cube("Interior terrazzo floor",(0,0,0.42),(10.5,7.7,0.12),white,0.02)
for x in (-1.8,1.8):
    cube("Internal room partition",(x,1.05,1.75),(0.14,5.6,2.75),white,0.015)
cube("Rear partition",(0,2.75,1.75),(3.7,0.14,2.75),white,0.015)
# Door openings: front wall is segmented around central entry
# Front face y=-4.0
cube("Front left wall pier",(-4.0,-3.98,1.8),(2.8,0.18,3.2),cream)
cube("Front right wall pier",(4.0,-3.98,1.8),(2.8,0.18,3.2),cream)
cube("Front central lintel",(0,-3.98,3.15),(5.2,0.18,0.5),cream)
gable_wall("Front triangular gable infill",-4.08)
# Main entry doors, glazed double leaves
for x in (-0.62,0.62):
    cube("Main entrance door frame",(x,-4.05,1.55),(1.12,0.12,2.35),green,0.035)
    cube("Main entrance glazed panel",(x,-4.125,1.62),(0.9,0.035,1.85),glass,0.02)
    cube("Door pull handle",(x+0.32,-4.16,1.5),(0.035,0.035,0.42),metal,0.01)
# Windows along both side elevations and rear
for y in (-2.65,-0.5,1.7):
    for side in (-1,1):
        cube("Window green surround",(side*5.42,y,2.0),(0.12,1.3,1.25),green,0.025)
        cube("Window glass",(side*5.49,y,2.0),(0.035,1.08,1.03),glass,0.01)
        cube("Window centre mullion",(side*5.52,y,2.0),(0.05,0.045,1.1),white)
        cube("Window horizontal mullion",(side*5.52,y,2.0),(0.05,1.1,0.045),white)
        cube("Window sill",(side*5.52,y,1.34),(0.22,1.45,0.12),concrete,0.025)
# Exterior security grille bars
for side in (-1,1):
    for y in (-2.65,-0.5,1.7):
        for i in range(5):
            cube("Window security grille",(side*5.55,y-0.48+i*0.24,2.0),(0.035,0.035,1.13),metal)
# Veranda canopy and supports
cube("Veranda canopy fascia",(0,-4.75,3.45),(7.8,1.65,0.18),roof,0.035)
for x in (-3.65,-2.2,2.2,3.65):
    cube("Veranda steel column",(x,-5.35,1.85),(0.12,0.12,3.15),green,0.02)
cube("Veranda concrete deck",(0,-4.85,0.43),(8.2,1.7,0.16),concrete,0.025)
# Gable roof: two sloping planes and raised ridge, corrugation ribs
for side in (-1,1):
    p=cube("Pitched corrugated roof plane",(side*2.75,0,3.85),(6.15,8.8,0.16),roof,0.025)
    p.rotation_euler[1]=side*math.radians(18)
    for i in range(25):
        x=side*(0.12+i*0.235)
        rib=cube("Roof standing seam",(x,0,3.94-abs(x)*0.325),(0.045,8.78,0.055),metal,0.01);rib.rotation_euler[1]=side*math.radians(18)
cube("Roof ridge cap",(0,0,4.82),(0.24,8.9,0.18),metal,0.06)
for y in (-4.42,4.42):
    cube("Roof eave trim",(0,y,3.0),(11.3,0.12,0.18),green,0.025)
# Rain gutters and downpipes
for side in (-1,1):
    cube("Rain gutter",(side*5.55,0,3.04),(0.22,8.7,0.14),metal,0.035)
    cyl("Rain downpipe",(side*5.52,3.7,1.65),0.065,2.8,metal,12)
# Clinic identity sign, cross and information panels
cube("Clinic fascia sign backing",(0,-4.12,3.12),(4.4,0.16,0.56),green,0.035)
text_obj("KIVALA COMMUNITY HEALTH CENTRE","Clinic main sign",(0,-4.22,3.0),0.31,white)
cube("Medical cross vertical",(4.45,-4.1,3.05),(0.18,0.12,0.7),red,0.02)
cube("Medical cross horizontal",(4.45,-4.1,3.05),(0.7,0.12,0.18),red,0.02)
cube("Opening hours board",(-4.0,-4.11,2.15),(1.6,0.08,0.8),white,0.025)
text_obj("OPEN","Clinic hours lettering",(-4,-4.17,2.25),0.22,green)
# External water tank, stand and solar panels
for x in (-3.9,-2.9):
    for y in (2.7,3.55):
        cube("Water tank stand leg",(x,y,4.05),(0.1,0.1,1.2),metal)
cube("Water tank platform",(-3.4,3.1,4.62),(1.6,1.5,0.12),metal)
cyl("Elevated water tank",(-3.4,3.1,5.25),0.72,1.15,green,32)
cyl("Water tank lid",(-3.4,3.1,5.86),0.74,0.12,black,32)
cube("Solar panel array",(3.25,1.0,4.65),(2.2,1.4,0.12),black,0.025)
for i in range(6):
    cube("Solar cell divider",(2.25+i*0.4,1.0,4.73),(0.025,1.32,0.025),metal)
# Exterior benches, waste sorting, handwashing and signage
cube("Waiting bench seat",(0,-6.2,0.72),(2.0,0.48,0.12),wood,0.035)
for x in (-0.8,0.8):cube("Waiting bench leg",(x,-6.2,0.52),(0.12,0.4,0.42),metal)
for x,colour in ((-4.7,green),(4.7,yellow)):
    cyl("Clinical waste bin",(x,-5.1,0.8),0.28,0.85,colour,20)
cube("Handwashing station basin",(4.65,-5.5,1.0),(0.7,0.5,0.14),white,0.04)
cube("Handwashing station pedestal",(4.65,-5.5,0.57),(0.12,0.12,0.8),metal)
cyl("Tap spout",(4.65,-5.25,1.25),0.035,0.25,metal,12)
# Interior reception desk and furniture visible through the entry
cube("Reception desk",(0,-2.2,1.0),(2.5,0.75,1.05),wood,0.045)
cube("Reception desk front panel",(0,-2.59,1.0),(2.2,0.04,0.78),green,0.02)
for x in (-3.5,3.5):
    cube("Examination bed frame",(x,1.0,0.85),(1.35,2.1,0.28),metal,0.035)
    cube("Examination bed mattress",(x,1.0,1.08),(1.3,2.0,0.22),white,0.06)
    cube("Examination pillow",(x,1.75,1.23),(0.75,0.38,0.14),white,0.05)
# Interior door leaves and room labels
for x in (-1.8,1.8):
    cube("Interior door leaf",(x,0.2,1.55),(0.08,0.9,2.3),wood,0.025)
# Foundation step and tactile entrance markers
for i in range(7):
    cube("Entrance anti-slip marker",(-0.9+i*0.3,-4.9,0.53),(0.12,0.045,0.018),yellow)
# Set origins, apply transforms, mark all objects
for o in bpy.context.scene.objects:
    if o.type=='MESH':
        bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.select_set(False)
# Camera and lighting for preview only, excluded from export
bpy.ops.object.camera_add(location=(15,-19,12));cam=bpy.context.object;cam.name="PREVIEW_CAMERA";cam.rotation_euler=(Vector((0,0,2.0))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=52;bpy.context.scene.camera=cam
bpy.ops.object.light_add(type='AREA',location=(1,-8,12));light=bpy.context.object;light.name="PREVIEW_KEY";light.data.energy=1800;light.data.shape='DISK';light.data.size=9;light.rotation_euler=(Vector((0,0,1))-light.location).to_track_quat('-Z','Y').to_euler()
# Save source with preview camera and lights
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC,"kivala_community_health_centre.blend"))
# Export only asset geometry and materials
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.context.scene.objects:
    if o.type=='MESH':o.select_set(True)
bpy.context.view_layer.objects.active=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"kivala_community_health_centre.glb"),export_format='GLB',use_selection=True,export_apply=True)
print("KYLAN_HEALTH_CENTRE_EXPORT_OK",len([o for o in bpy.context.scene.objects if o.type=='MESH']))

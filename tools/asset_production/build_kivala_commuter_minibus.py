import bpy, math, os
from mathutils import Vector
ROOT=r"C:\\KYLAN"
OUT=os.path.join(ROOT,"godot","assets","vehicles","kivala_commuter_minibus")
BLEND=os.path.join(ROOT,"art_source","vehicles","kivala_commuter_minibus_source.blend")
os.makedirs(OUT,exist_ok=True); os.makedirs(os.path.dirname(BLEND),exist_ok=True)
bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)
mats={}
def material(name,color,metal=0.0,rough=.55):
 m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True
 p=m.node_tree.nodes.get("Principled BSDF"); p.inputs["Base Color"].default_value=(*color,1); p.inputs["Metallic"].default_value=metal; p.inputs["Roughness"].default_value=rough
 mats[name]=m; return m
paint=material("Kivala Transit Deep Teal",(0.025,.22,.20),.58,.29)
cream=material("Warm Ivory Fleet Livery",(.88,.79,.58),.12,.38)
dark=material("Graphite Trim",(.025,.035,.038),.15,.48)
rubber=material("All Terrain Rubber",(.018,.022,.023),0,.88)
glass=material("Smoked Safety Glass",(.035,.105,.12),.25,.18)
chrome=material("Brushed Aluminium",(.42,.48,.47),.78,.3)
red=material("Tail Lamp Red",(.55,.012,.008),.1,.25)
amber=material("Indicator Amber",(.95,.28,.015),.1,.28)
white=material("LED White",(.92,.96,1),.1,.22)
seat=material("Passenger Seat Charcoal",(.12,.14,.13),0,.75)
floor=material("Interior Floor",(.10,.105,.095),0,.82)
# Bake lightweight, tileable-looking colour and roughness maps for glTF PBR materials.
import random
TEXTURE_DIR=os.path.join(OUT,"textures")
os.makedirs(TEXTURE_DIR,exist_ok=True)
for mat_index,(mat_name,mat) in enumerate(mats.items()):
    bsdf=mat.node_tree.nodes.get("Principled BSDF")
    base=mat.diffuse_color
    rng=random.Random(41027+mat_index)
    pixels=[]
    rough_pixels=[]
    for y in range(128):
        for x in range(128):
            n=(rng.random()-.5)*.055 + math.sin(x*.19)*.009 + math.sin(y*.13)*.008
            pixels.extend((max(0,min(1,base[0]+n)),max(0,min(1,base[1]+n)),max(0,min(1,base[2]+n)),1.0))
            rv=max(0,min(1,mat.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value+(rng.random()-.5)*.07))
            rough_pixels.extend((rv,rv,rv,1.0))
    for suffix,data in [("basecolor",pixels),("roughness",rough_pixels)]:
        image=bpy.data.images.new(mat_name+"_"+suffix,width=128,height=128,alpha=True)
        image.pixels.foreach_set(data)
        image.filepath_raw=os.path.join(TEXTURE_DIR,mat_name.replace(" ","_")+"_"+suffix+".png")
        image.file_format="PNG";image.save()
        tex=mat.node_tree.nodes.new("ShaderNodeTexImage");tex.image=image;tex.label=suffix
        if suffix=="basecolor":mat.node_tree.links.new(tex.outputs["Color"],bsdf.inputs["Base Color"])
        else:mat.node_tree.links.new(tex.outputs["Color"],bsdf.inputs["Roughness"])
def cube(name,loc,scale,mat,bev=.04):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc); o=bpy.context.object; o.name=name; o.dimensions=scale
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if mat:o.data.materials.append(mat)
 if bev:
  mod=o.modifiers.new("Soft manufactured edges","BEVEL"); mod.width=bev; mod.segments=2
  o.modifiers.new("Weighted corner normals","WEIGHTED_NORMAL")
 return o
def cyl(name,loc,radius,depth,mat,axis="X",verts=32):
 bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=radius,depth=depth,location=loc); o=bpy.context.object;o.name=name
 if axis=="X":o.rotation_euler[1]=math.pi/2
 if axis=="Y":o.rotation_euler[0]=math.pi/2
 if mat:o.data.materials.append(mat)
 bevel=o.modifiers.new("Rounded edges","BEVEL");bevel.width=.025;bevel.segments=2
 o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
 return o
def join_named(objects,name):
 bpy.ops.object.select_all(action="DESELECT")
 for o in objects:o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();objects[0].name=name
 return objects[0]
body=[]
def C(*a,**k):body.append(cube(*a,**k))
# 14-seat commuter minibus: 5.15m long, 2.02m wide, 2.35m high.
C("Underbody chassis",(0,.0,.60),(1.72,4.25,.34),dark,.08)
C("Passenger floor",(0,0,.84),(1.78,4.42,.12),floor,.025)
C("Lower body shell",(0,0,1.12),(1.94,4.72,.66),paint,.12)
C("Roof crown",(0,.02,2.27),(1.98,4.55,.16),cream,.08)
# sculpted front/rear caps and bonnet
C("Front fascia",(0,-2.34,1.35),(1.9,.18,.64),paint,.07)
C("Rear fascia",(0,2.34,1.35),(1.9,.18,.64),paint,.07)
C("Front bumper",(0,-2.47,.94),(2.02,.20,.20),dark,.05)
C("Rear bumper",(0,2.47,.94),(2.02,.20,.20),dark,.05)
C("Front grille",(0,-2.455,1.22),(.82,.035,.20),chrome,.025)
C("Front windscreen",(0,-1.91,1.89),(1.66,.045,.62),glass,.035)
C("Rear window",(0,1.98,1.88),(1.60,.045,.56),glass,.03)
# side glazing, pillars, sliding door and livery
for side in (-1,1):
 x=side*.982
 for i,y in enumerate((-.98,-.15,.68,1.40)):
  C("Passenger window %s %s"%(side,i),(x,y,1.91),(.045,.68,.53),glass,.035)
  C("Window lower belt %s %s"%(side,i),(x*1.006,y,1.60),(.055,.72,.055),chrome,.012)
 for y in (-1.48,-.52,.32,1.08,1.78):
  C("Window pillar %s %s"%(side,y),(x,y,1.90),(.10,.095,.73),paint,.025)
 C("Ivory side livery %s"%side,(x*1.008,.15,1.31),(.055,3.35,.15),cream,.02)
 C("Sliding passenger door %s"%side,(x*1.01,1.40,1.13),(.06,.70,.66),paint,.035)
 C("Door handle %s"%side,(x*1.05,1.22,1.39),(.04,.18,.045),chrome,.015)
 C("Side mirror arm %s"%side,(side*1.08,-1.78,1.85),(.22,.08,.06),dark,.02)
 C("Side mirror %s"%side,(side*1.18,-1.78,1.88),(.12,.24,.15),chrome,.04)
 # wheel arch trim
 for y in (-1.55,1.55):
  bpy.ops.mesh.primitive_torus_add(major_radius=.48,minor_radius=.055,major_segments=32,minor_segments=8,location=(side*1.0,y,.76),rotation=(0,math.pi/2,0))
  o=bpy.context.object;o.name="Wheel arch trim";o.data.materials.append(dark);body.append(o)
# roof luggage rails, roof AC pod and destination board
for x in (-.70,.70):
 C("Roof rail",(x,0,2.40),(.045,3.55,.055),chrome,.02)
C("Roof air conditioner",(0,.30,2.40),(.62,1.35,.15),white,.07)
C("Destination sign housing",(0,-2.46,2.12),(1.05,.07,.20),dark,.025)
C("Destination sign face",(0,-2.505,2.12),(.92,.02,.11),amber,.01)
# seats: two front seats plus six two-person bench rows, visible through glass
for y in (-1.35,-.58,.20,.98,1.65):
 for x in (-.48,.48):
  C("Seat cushion",(x,y,.99),(.60,.48,.16),seat,.07)
  C("Seat back",(x,y+.18,1.30),(.60,.14,.52),seat,.07)
  C("Seat headrest",(x,y+.18,1.60),(.30,.13,.16),seat,.06)
# dashboard and steering wheel
C("Dashboard",(0,-1.82,1.43),(1.55,.32,.20),dark,.06)
cyl("Steering column",(-.48,-1.70,1.56),.045,.28,chrome,"Y")
bpy.ops.mesh.primitive_torus_add(major_radius=.23,minor_radius=.025,major_segments=24,minor_segments=8,location=(-.48,-1.55,1.57),rotation=(math.pi/2,0,0))
bpy.context.object.name="Steering wheel";bpy.context.object.data.materials.append(dark);body.append(bpy.context.object)
# door steps, handles, mirrors, lights and wipers
for side in (-1,1):
 C("Passenger step",(side*.91,1.28,.73),(.25,.78,.10),chrome,.025)
 for y in (-2.32,2.34):
  C("Lamp surround",(side*.66,y,1.37),(.38,.07,.23),dark,.035)
  C("Lamp lens",(side*.66,y+(-.045 if y<0 else .045),1.37),(.27,.025,.12),white if y<0 else red,.025)
 C("Amber side repeater",(side*1.01,-1.1,1.40),(.03,.13,.06),amber,.01)
# body merged while retaining material slots
body_mesh=[o for o in bpy.context.scene.objects if o.type=="MESH"]
body_obj=join_named(body_mesh,"Mwangaza_Shuttle_Body_LOD0")
# create reusable four-wheel mesh with tire, alloy rim, hub and tread blocks
bpy.ops.object.select_all(action="DESELECT")
wheel_parts=[]
wheel_parts.append(cyl("Tyre", (0,0,0),.43,.24,rubber,"X",48))
wheel_parts.append(cyl("Alloy rim",(0,0,0),.255,.255,chrome,"X",40))
wheel_parts.append(cyl("Hub",(0,0,0),.105,.27,dark,"X",24))
# outer rim ring and lug nuts
for z in (-.18,.18):
 bpy.ops.mesh.primitive_torus_add(major_radius=.20,minor_radius=.025,major_segments=32,minor_segments=8,location=(z,0,0),rotation=(0,math.pi/2,0))
 o=bpy.context.object;o.name="Alloy rim ring";o.data.materials.append(chrome);wheel_parts.append(o)
for i in range(8):
 a=math.tau*i/8
 wheel_parts.append(cyl("Tread shoulder",(.0,.35*math.sin(a),.35*math.cos(a)),.055,.27,rubber,"X",8))
wheel=join_named(wheel_parts,"Mwangaza_Shuttle_Wheel")
# body bounds and LOD1 from duplicate decimated mesh
bpy.ops.object.select_all(action="DESELECT");body_obj.select_set(True);bpy.context.view_layer.objects.active=body_obj
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
def export(obj,path):
 bpy.ops.object.select_all(action="DESELECT");obj.select_set(True);bpy.context.view_layer.objects.active=obj
 bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,export_apply=True,export_materials="EXPORT",export_texcoords=True,export_normals=True)
 print("EXPORTED",os.path.basename(path),os.path.getsize(path))
export(body_obj,os.path.join(OUT,"kivala_commuter_minibus_body.glb"))
export(wheel,os.path.join(OUT,"kivala_commuter_minibus_wheel.glb"))
lod=body_obj.copy();lod.data=body_obj.data.copy();bpy.context.collection.objects.link(lod);lod.name="Mwangaza_Shuttle_Body_LOD1"
dec=lod.modifiers.new("Distance LOD simplification","DECIMATE");dec.ratio=.48
bpy.context.view_layer.objects.active=lod;bpy.ops.object.modifier_apply(modifier=dec.name)
export(lod,os.path.join(OUT,"kivala_commuter_minibus_body_lod1.glb"))
# studio preview
bpy.ops.object.select_all(action="DESELECT")
body_obj.select_set(True);wheel.select_set(True);bpy.context.view_layer.objects.active=body_obj
# arrange wheels in render scene only
for x in (-.98,.98):
 for y in (-1.55,1.55):
  w=wheel.copy();w.data=wheel.data.copy();bpy.context.collection.objects.link(w);w.location=(x,y,.76)
bpy.context.view_layer.update()
bpy.ops.object.camera_add(location=(7,-8,5.2));cam=bpy.context.object;cam.rotation_euler=(Vector((0,0,1.2))-cam.location).to_track_quat("-Z","Y").to_euler();cam.data.lens=52;bpy.context.scene.camera=cam
for name,loc,power,size in [("Key",(4,-4,7),1800,5),("Fill",(-4,-1,4),1200,4),("Rim",(0,5,6),1500,4)]:
 bpy.ops.object.light_add(type="AREA",location=loc);l=bpy.context.object;l.data.energy=power;l.data.shape="DISK";l.data.size=size;l.rotation_euler=(Vector((0,0,1))-l.location).to_track_quat("-Z","Y").to_euler()
bpy.ops.mesh.primitive_plane_add(size=30,location=(0,0,.03));g=bpy.context.object;g.data.materials.append(cream)
scene=bpy.context.scene;scene.render.engine="BLENDER_WORKBENCH";scene.display.shading.light="STUDIO";scene.display.shading.color_type="MATERIAL";scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.render.resolution_x=1200;scene.render.resolution_y=800;scene.render.resolution_percentage=100;scene.render.image_settings.file_format="PNG";scene.render.filepath=os.path.join(OUT,"kivala_commuter_minibus_preview.png")
scene.view_settings.view_transform="AgX";bpy.ops.render.render(write_still=True)
print("KYLAN_COMMUTER_MINIBUS_EXPORT_OK",BLEND,OUT)

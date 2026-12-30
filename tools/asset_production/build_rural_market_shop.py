import bpy, math, os, json, random
from mathutils import Vector
from array import array

ROOT = r"C:\KYLAN"
OUT = os.path.join(ROOT, "godot", "assets", "architecture", "rural_market_shop")
SRC = os.path.join(ROOT, "art_source", "architecture", "rural_market_shop.blend")
TEX = os.path.join(OUT, "textures")
os.makedirs(TEX, exist_ok=True)

# Deterministic, self-contained production scene.
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for datablocks in (bpy.data.materials, bpy.data.meshes, bpy.data.curves, bpy.data.cameras, bpy.data.lights):
    pass

def make_texture(name, base, rough, metal=0.0, scale=1.0):
    size = 256
    rng = random.Random(name)
    col = array('f')
    norm = array('f')
    roughpix = array('f')
    phase = rng.random() * 6.28
    for y in range(size):
        for x in range(size):
            u, v = x / size, y / size
            n = (math.sin((u * 31 + phase) * 2.1) * math.sin((v * 27 + phase) * 1.7) * 0.022
                 + math.sin((u * 113 + v * 79 + phase) * 1.3) * 0.010
                 + rng.uniform(-0.018, 0.018))
            # Gentle vertical weather streaking on plaster and timber.
            streak = math.sin(u * 155 + math.sin(v * 12) * 2.0) * 0.012 if name in ("plaster", "wood") else 0.0
            f = 1.0 + n + streak
            col.extend((max(0,min(1,base[0]*f)), max(0,min(1,base[1]*f)), max(0,min(1,base[2]*f)), 1.0))
            h = n * 2.4
            nx, ny = -h * 0.7, -h * 0.5
            nz = 1.0
            ll = math.sqrt(nx*nx + ny*ny + nz*nz)
            norm.extend((0.5+0.5*nx/ll, 0.5+0.5*ny/ll, 0.5+0.5*nz/ll, 1.0))
            roughpix.extend((max(0.05,min(1.0,rough + n*0.5)),)*3 + (1.0,))
    result = {}
    for suffix, pixels, colorspace in (("basecolor", col, "sRGB"), ("normal", norm, "Non-Color"), ("roughness", roughpix, "Non-Color")):
        img = bpy.data.images.new(name + "_" + suffix, width=size, height=size, alpha=True)
        img.pixels.foreach_set(pixels)
        img.filepath_raw = os.path.join(TEX, name + "_" + suffix + ".png")
        img.file_format = "PNG"
        img.colorspace_settings.name = colorspace
        img.save()
        result[suffix] = img
    mat = bpy.data.materials.new("MAT_" + name.upper())
    mat.diffuse_color = (*base, 1.0)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    bs = nodes.get("Principled BSDF")
    bs.inputs["Metallic"].default_value = metal
    bs.inputs["Roughness"].default_value = rough
    uv = nodes.new("ShaderNodeTexCoord")
    uv.location = (-800, 100)
    for key, xloc in (("basecolor", -560), ("normal", -560), ("roughness", -560)):
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = result[key]
        tex.location = (xloc, {"basecolor":220,"normal":-80,"roughness":-340}[key])
        links.new(uv.outputs["UV"], tex.inputs["Vector"])
        if key == "basecolor":
            links.new(tex.outputs["Color"], bs.inputs["Base Color"])
        elif key == "roughness":
            links.new(tex.outputs["Color"], bs.inputs["Roughness"])
        else:
            nm = nodes.new("ShaderNodeNormalMap")
            nm.location = (-260, -80)
            links.new(tex.outputs["Color"], nm.inputs["Color"])
            links.new(nm.outputs["Normal"], bs.inputs["Normal"])
    return mat

M = {
    "plaster": make_texture("plaster", (0.72,0.57,0.39), 0.91),
    "concrete": make_texture("concrete", (0.34,0.34,0.30), 0.94),
    "paint": make_texture("paint", (0.78,0.23,0.09), 0.68),
    "cream": make_texture("cream", (0.86,0.78,0.60), 0.8),
    "wood": make_texture("wood", (0.28,0.13,0.055), 0.82),
    "metal": make_texture("metal", (0.24,0.27,0.28), 0.52, 0.72),
    "roof": make_texture("roof", (0.20,0.23,0.24), 0.64, 0.58),
    "glass": make_texture("glass", (0.12,0.25,0.29), 0.16, 0.35),
    "cloth": make_texture("cloth", (0.68,0.12,0.06), 0.94),
    "dark": make_texture("dark", (0.045,0.055,0.052), 0.86),
    "produce": make_texture("produce", (0.80,0.48,0.08), 0.82),
    "green": make_texture("green", (0.18,0.34,0.12), 0.92),
}

def box(name, loc, dims, mat, bevel=0.025):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if mat: o.data.materials.append(mat)
    if bevel > 0:
        mod = o.modifiers.new("Soft worn edges", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=mod.name)
    # Cube projection produces valid UVs for the packed PBR textures.
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=1.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    return o

def cylinder(name, loc, radius, depth, mat, vertices=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc)
    o=bpy.context.object; o.name=name
    if mat: o.data.materials.append(mat)
    bevel=o.modifiers.new("Edge chamfer","BEVEL"); bevel.width=0.018; bevel.segments=2
    bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=bevel.name)
    return o

def corrugated_roof(name, side):
    # Roof slope from ridge (y=0,z=4.65) to eave (y=+/-4.2,z=3.75).
    verts=[]; faces=[]
    nx=161; ny=8
    y0=0.0; y1=side*4.35
    for j in range(ny+1):
        t=j/ny
        y=y0+(y1-y0)*t
        z=4.62-0.87*t
        for i in range(nx+1):
            x=-4.45+8.9*i/nx
            corr=0.035*math.sin((x+4.45)/8.9*math.pi*2*48)
            verts.append((x,y,z+corr))
    for j in range(ny):
        for i in range(nx):
            a=j*(nx+1)+i; b=a+1; c=b+(nx+1); d=a+(nx+1)
            faces.append((a,b,c,d) if side<0 else (d,c,b,a))
    mesh=bpy.data.meshes.new(name+"_Mesh"); mesh.from_pydata(verts,[],faces); mesh.materials.append(M["roof"]); mesh.update()
    obj=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(obj)
    uv=mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        for li in poly.loop_indices:
            vi=mesh.loops[li].vertex_index
            row=vi//(nx+1); col=vi%(nx+1)
            uv.data[li].uv=(col/nx,row/ny)
    solid=obj.modifiers.new("Sheet metal thickness","SOLIDIFY"); solid.thickness=0.045
    bevel=obj.modifiers.new("Roof edge softening","BEVEL"); bevel.width=0.012; bevel.segments=1
    return obj

# Foundation and apron.
box("Foundation_concrete_plinth",(0,0,0.16),(8.5,7.5,0.32),M["concrete"],0.07)
box("Front_entry_apron",(0,-5.0,0.055),(9.4,2.0,0.11),M["concrete"],0.04)
box("Threshold_stone",(1.9,-3.62,0.20),(1.25,0.28,0.16),M["cream"],0.02)

# Main walls: open shopfront, with side piers and rear service door.
wall_z=1.88; wall_h=3.25
box("Rear_wall",(0,3.48,wall_z),(7.9,0.24,wall_h),M["plaster"],0.035)
box("Left_wall",(-3.88,0,wall_z),(0.24,7.0,wall_h),M["plaster"],0.035)
box("Right_wall",(3.88,0,wall_z),(0.24,7.0,wall_h),M["plaster"],0.035)
box("Front_left_pier",(-3.76,-3.48,wall_z),(0.42,0.24,wall_h),M["plaster"],0.025)
box("Front_right_pier",(3.76,-3.48,wall_z),(0.42,0.24,wall_h),M["plaster"],0.025)
box("Front_shop_sill",(0,-3.49,0.72),(7.15,0.25,0.26),M["concrete"],0.025)
box("Front_header_beam",(0,-3.48,3.28),(7.6,0.30,0.28),M["concrete"],0.035)

# Interior side partition and service room door.
box("Store_partition",(2.45,0.0,1.72),(0.16,6.5,2.95),M["cream"],0.02)
box("Service_door_frame",(2.35,1.25,1.25),(0.12,1.15,2.45),M["wood"],0.018)
box("Service_door_panel",(2.27,1.25,1.20),(0.10,0.98,2.22),M["wood"],0.02)
cylinder("Service_door_handle",(2.19,0.92,1.24),0.045,0.035,M["metal"],16)

# Main entrance door leaf held open against left return, leaving a walkable entry.
box("Front_door_leaf",(-3.15,-3.27,1.38),(0.08,0.95,2.55),M["wood"],0.025)
box("Front_door_inset_panel",(-3.10,-3.27,1.38),(0.035,0.70,2.15),M["paint"],0.018)
cylinder("Front_door_knob",(-3.04,-2.92,1.30),0.055,0.05,M["metal"],16)

# Windows with frames and sill.
for x in (-3.87,3.87):
    y=1.25
    box("Window_frame_%s"%x,(x,y,2.05),(0.12,1.65,1.25),M["wood"],0.025)
    box("Window_glass_%s"%x,(x-0.02,y,2.05),(0.05,1.42,1.02),M["glass"],0.008)
    box("Window_mid_rail_%s"%x,(x-0.04,y,2.05),(0.04,1.46,0.06),M["metal"],0.006)
    box("Window_sill_%s"%x,(x-0.05,y,1.39),(0.22,1.85,0.12),M["concrete"],0.018)

# Two pitched corrugated roof halves and timber fascia/rafters.
corrugated_roof("Corrugated_roof_north",1)
corrugated_roof("Corrugated_roof_south",-1)
for x in (-4.3,-2.2,0,2.2,4.3):
    box("Rafter_%s"%x,(x,0,3.63),(0.12,8.25,0.16),M["wood"],0.015)
box("Ridge_cap",(0,0,4.69),(9.0,0.18,0.13),M["metal"],0.025)
for y in (-4.35,4.35):
    box("Fascia_%s"%y,(0,y,3.77),(9.0,0.13,0.22),M["wood"],0.02)
# Gutters and downpipe.
cylinder("Front_gutter",(0,-4.42,3.72),0.085,8.9,M["metal"],24).rotation_euler[1]=math.pi/2
cylinder("Downpipe",(4.18,-4.32,2.0),0.055,3.35,M["metal"],16)

# Shopfront awning: canopy and striped valance.
box("Awning_frame",(0,-4.25,2.95),(5.9,1.45,0.10),M["metal"],0.025)
box("Awning_cloth",(0,-4.28,3.03),(6.0,1.48,0.055),M["cloth"],0.012)
for i in range(12):
    x=-2.75+i*0.5
    box("Awning_valance_%02d"%i,(x,-5.02,2.85),(0.48,0.07,0.30),M["cream"] if i%2 else M["cloth"],0.012)
for x in (-2.7,2.7):
    box("Awning_support_%s"%x,(x,-4.1,2.20),(0.09,0.09,1.45),M["metal"],0.012)

# Sign board and lettering.
box("Shop_sign_backing",(0,-3.72,3.62),(5.8,0.16,0.66),M["paint"],0.035)
def text_mesh(body, name, loc, size, mat, extrude=0.008):
    curve=bpy.data.curves.new(name,"FONT"); curve.body=body; curve.size=size; curve.extrude=extrude; curve.align_x="CENTER"; curve.align_y="CENTER"
    ob=bpy.data.objects.new(name,curve); bpy.context.collection.objects.link(ob); ob.location=loc; ob.rotation_euler=(math.pi/2,0,0)
    ob.data.materials.append(mat)
    bpy.context.view_layer.objects.active=ob; ob.select_set(True); bpy.ops.object.convert(target="MESH"); ob=bpy.context.object; ob.name=name
    return ob
text_mesh("KIVALA MARKET","Sign_Kivala_Market",(0,-3.82,3.72),0.40,M["cream"])
text_mesh("GENERAL DEALER  â€¢  EST. 2012","Sign_Subtitle",(0,-3.825,3.48),0.115,M["cream"],0.002)

# Counter and shop fittings.
box("Sales_counter_base",(-0.1,-2.15,0.78),(3.6,0.72,1.25),M["wood"],0.04)
box("Sales_counter_top",(-0.1,-2.12,1.43),(3.75,0.88,0.12),M["concrete"],0.025)
for x in (-1.5,1.3):
    box("Counter_front_trim_%s"%x,(x,-2.53,0.82),(0.08,0.035,0.9),M["paint"],0.01)
# Rear display shelving, stock cubbies, sacks and crates.
for z in (0.95,1.75,2.55):
    box("Rear_shelf_%s"%z,(-0.55,2.95,z),(3.4,0.42,0.10),M["wood"],0.018)
for x in (-2.1,-1.0,0.0,1.0):
    box("Shelf_upright_%s"%x,(x,2.95,1.82),(0.08,0.42,2.0),M["wood"],0.012)
for i,(x,z,mat) in enumerate([(-1.8,1.14,M["produce"]),(-0.9,1.14,M["green"]),(0.2,1.95,M["produce"]),(1.1,2.75,M["green"]),(-1.0,2.75,M["cream"])]):
    box("Stock_carton_%02d"%i,(x,2.70,z),(0.42,0.35,0.48),mat,0.025)
for i,x in enumerate((-2.65,2.7)):
    box("Grain_sack_%02d"%i,(x,1.65,0.58),(0.62,0.58,0.82),M["cream"],0.07)
# Beverage crates and outdoor produce boxes.
for i in range(3):
    box("Outdoor_crate_%02d"%i,(-4.8+i*0.72,-4.25,0.42),(0.62,0.62,0.72),M["wood"],0.035)
for i in range(2):
    box("Produce_box_%02d"%i,(4.65+i*0.72,-4.15,0.38),(0.65,0.68,0.66),M["green"],0.03)

# Roof water tank on a simple steel stand.
for x in (-2.7,2.7):
    for y in (1.0,2.8):
        box("Tank_stand_leg_%s_%s"%(x,y),(x,y,4.12),(0.09,0.09,0.9),M["metal"],0.012)
box("Tank_stand_crossbeam",(0,1.9,4.40),(5.6,0.10,0.10),M["metal"],0.012)
cylinder("Roof_water_tank",(0,1.9,4.93),0.88,1.0,M["metal"],32)
cylinder("Tank_lid",(0,1.9,5.46),0.91,0.10,M["dark"],32)
cylinder("Tank_fill_cap",(0,1.9,5.54),0.20,0.12,M["metal"],24)

# Exterior security grille and utility details.
for z in (0.55,0.72,0.89):
    box("Side_vent_louvre_%s"%z,(-4.03,-1.8,z),(0.06,0.8,0.045),M["metal"],0.008)
box("Electric_meter",(4.04,2.7,1.75),(0.14,0.32,0.46),M["cream"],0.025)
cylinder("Meter_dial",(4.13,2.7,1.80),0.095,0.025,M["dark"],24)

# Ground surface for preview only; excluded from export.
ground_mat = bpy.data.materials.new("Preview_Ground"); ground_mat.diffuse_color=(0.20,0.24,0.18,1)
bpy.ops.mesh.primitive_plane_add(size=32, location=(0,0,-0.04)); ground=bpy.context.object; ground.name="PREVIEW_GROUND"; ground.data.materials.append(ground_mat)

# Lighting, camera and render.
world=bpy.data.worlds.new("Kivala_World") if not bpy.data.worlds else bpy.data.worlds[0]
bpy.context.scene.world=world; world.use_nodes=True
world.node_tree.nodes["Background"].inputs[0].default_value=(0.28,0.34,0.42,1)
world.node_tree.nodes["Background"].inputs[1].default_value=0.45
ld=bpy.data.lights.new("Warm_Sun","SUN"); lo=bpy.data.objects.new("Warm_Sun",ld); bpy.context.collection.objects.link(lo); lo.rotation_euler=(math.radians(28),math.radians(-22),math.radians(-28)); ld.energy=2.0; ld.angle=math.radians(18)
cd=bpy.data.cameras.new("Asset_Camera"); cam=bpy.data.objects.new("Asset_Camera",cd); bpy.context.collection.objects.link(cam); cam.location=(13,-17,10); target=Vector((0,-0.3,2.1)); cam.rotation_euler=(target-Vector(cam.location)).to_track_quat('-Z','Y').to_euler(); cd.lens=48
scene=bpy.context.scene; scene.camera=cam
scene.render.engine="BLENDER_WORKBENCH"; scene.display.shading.light="STUDIO"; scene.display.shading.color_type="MATERIAL"; scene.display.shading.show_shadows=True; scene.display.shading.show_cavity=True
scene.render.resolution_x=1200; scene.render.resolution_y=900; scene.render.resolution_percentage=85
scene.render.image_settings.file_format="PNG"; scene.render.filepath=os.path.join(OUT,"rural_market_shop_preview.png")
scene.view_settings.view_transform="AgX"
# Save the editable scene before rendering, so export can continue if the preview backend is unavailable.
bpy.ops.wm.save_as_mainfile(filepath=SRC)
bpy.ops.render.render(write_still=True)

# Save the editable source with preview ground and lighting.
bpy.ops.wm.save_as_mainfile(filepath=SRC)

# Export only production geometry (no preview ground, camera or lights).
bpy.ops.object.select_all(action="DESELECT")
for ob in bpy.context.scene.objects:
    if ob.type in {"MESH","FONT","CURVE"} and ob.name != "PREVIEW_GROUND":
        ob.select_set(True)
        bpy.context.view_layer.objects.active=ob
        if ob.type != "MESH":
            bpy.ops.object.convert(target="MESH")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"rural_market_shop.glb"), export_format="GLB", use_selection=True, export_apply=True, export_materials="EXPORT", export_texcoords=True, export_normals=True, export_yup=True, export_cameras=False, export_lights=False)

# Technical manifest.
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name!="PREVIEW_GROUND"]
triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
manifest={
 "asset_id":"KYL-ARCH-RURAL-MARKET-001",
 "name":"Kivala Rural Market Shop",
 "category":"architecture/commercial/rural_market",
 "version":"1.0.0",
 "source_blend":os.path.relpath(SRC,ROOT),
 "godot_glb":os.path.relpath(os.path.join(OUT,"rural_market_shop.glb"),ROOT),
 "preview":os.path.relpath(os.path.join(OUT,"rural_market_shop_preview.png"),ROOT),
 "mesh_objects":len(meshes),
 "triangles":triangles,
 "materials":sorted({m.name for o in meshes for m in o.data.materials if m}),
 "texture_maps_per_material":["basecolor","normal","roughness"],
 "textures":sorted(os.listdir(TEX)),
 "features":["open storefront","walkable front entrance","interior counter","display shelving","service room","pitched corrugated roof","roof water tank","awning","signage","windows","gutters","downpipe","exterior crates","utility meter"],
 "scale_meters":{"width":8.5,"depth":7.5,"height_approx":5.6},
 "collision":"Godot StaticBody3D wrapper with explicit box collision primitives is authored separately",
 "lod":"not yet authored",
 "rigging":"not applicable",
 "verification":"Blender source render and GLB export; Godot import/load verification pending"
}
with open(os.path.join(OUT,"asset_manifest.json"),"w",encoding="utf-8") as f: json.dump(manifest,f,indent=2)
print("ASSET_BUILD_OK",json.dumps({"meshes":len(meshes),"triangles":triangles,"glb":os.path.join(OUT,"rural_market_shop.glb"),"blend":SRC}))




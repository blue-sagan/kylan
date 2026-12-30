import bpy, math, os, json, random
from mathutils import Vector
from array import array

ROOT = r"C:\KYLAN"
SRC_DIR = os.path.join(ROOT, "art_source", "wildlife")
OUT = os.path.join(ROOT, "godot", "assets", "wildlife", "large_mammals", "african_elephant")
os.makedirs(SRC_DIR, exist_ok=True)
os.makedirs(OUT, exist_ok=True)
SRC = os.path.join(SRC_DIR, "african_elephant_v3.blend")
GLB = os.path.join(OUT, "african_elephant_v3.glb")
LOD = os.path.join(OUT, "african_elephant_v3_lod1.glb")
PREVIEW = os.path.join(OUT, "african_elephant_v3_preview.png")
MANIFEST = os.path.join(OUT, "asset_manifest_v3.json")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for datablocks in (bpy.data.materials, bpy.data.meshes, bpy.data.curves, bpy.data.actions, bpy.data.armatures):
    pass

# Build compact, embedded PBR maps for a weathered African elephant hide.
def make_pbr(name, base, roughness, size=256, variation=0.045):
    rng = random.Random(name)
    base_pixels = array("f")
    normal_pixels = array("f")
    rough_pixels = array("f")
    phase = rng.random() * 6.283
    for y in range(size):
        v = y / size
        for x in range(size):
            u = x / size
            n = (math.sin((u * 8 + phase) * 1.7) * math.sin((v * 6 + phase) * 1.4) * variation * 0.7
                 + math.sin((u * 23 + v * 17 + phase) * 0.9) * variation * 0.22
                 + rng.uniform(-variation * 0.20, variation * 0.20))
            f = max(0.55, min(1.3, 1.0 + n))
            base_pixels.extend((max(0,min(1,base[0]*f)), max(0,min(1,base[1]*f)), max(0,min(1,base[2]*f)), 1.0))
            nx, ny, nz = -n * 1.2, -n * 0.8, 1.0
            ll = math.sqrt(nx*nx + ny*ny + nz*nz)
            normal_pixels.extend((0.5+0.5*nx/ll, 0.5+0.5*ny/ll, 0.5+0.5*nz/ll, 1.0))
            rr = max(0.05, min(1.0, roughness + n * 0.25))
            rough_pixels.extend((rr, rr, rr, 1.0))
    images = {}
    for suffix, pixels, color_space in (
        ("basecolor", base_pixels, "sRGB"),
        ("normal", normal_pixels, "Non-Color"),
        ("roughness", rough_pixels, "Non-Color")
    ):
        img = bpy.data.images.new(name + "_" + suffix, width=size, height=size, alpha=True)
        img.colorspace_settings.name = color_space
        img.pixels[:] = list(pixels)
        img.filepath_raw = os.path.join(OUT, name + "_" + suffix + ".png")
        img.file_format = "PNG"
        img.save()
        images[suffix] = img
    mat = bpy.data.materials.new("MAT_" + name.upper())
    mat.diffuse_color = (*base, 1.0)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    bs = nodes.get("Principled BSDF")
    bs.inputs["Roughness"].default_value = roughness
    uv = nodes.new("ShaderNodeTexCoord")
    uv.location = (-800, 100)
    for key, yloc in (("basecolor", 220), ("normal", -80), ("roughness", -340)):
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = images[key]
        tex.location = (-560, yloc)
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

SKIN = make_pbr("elephant_skin", (0.28, 0.275, 0.255), 0.94, 512, 0.055)
EAR = make_pbr("elephant_ear_inner", (0.28, 0.17, 0.15), 0.93, 512, 0.035)
IVORY = bpy.data.materials.new("MAT_IVORY")
IVORY.diffuse_color = (0.88, 0.79, 0.58, 1)
IVORY.use_nodes = True
IVORY.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.88, 0.79, 0.58, 1)
IVORY.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.32
NAIL = bpy.data.materials.new("MAT_TOENAIL")
NAIL.diffuse_color = (0.34, 0.32, 0.28, 1)
NAIL.use_nodes = True
NAIL.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.34, 0.32, 0.28, 1)
NAIL.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.75
EYE = bpy.data.materials.new("MAT_EYE")
EYE.diffuse_color = (0.035, 0.022, 0.014, 1)
EYE.use_nodes = True
EYE.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.035, 0.022, 0.014, 1)
EYE.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.12
HIGHLIGHT = bpy.data.materials.new("MAT_EYE_HIGHLIGHT")
HIGHLIGHT.diffuse_color = (0.95, 0.88, 0.70, 1)
HIGHLIGHT.use_nodes = True
HIGHLIGHT.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.95, 0.88, 0.70, 1)

mesh_objects = []
def smooth(obj):
    if obj.type == "MESH":
        for p in obj.data.polygons:
            p.use_smooth = True
    return obj

def uv_sphere(name, loc, scale, mat, segments=32, rings=20):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if mat: o.data.materials.append(mat)
    smooth(o)
    mesh_objects.append(o)
    return o

def tapered_segment(name, a, b, r1, r2, mat, vertices=24):
    va, vb = Vector(a), Vector(b)
    d = vb - va
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=r1, radius2=r2, depth=d.length, location=(va+vb)*0.5)
    o = bpy.context.object
    o.name = name
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = d.to_track_quat("Z", "Y")
    if mat: o.data.materials.append(mat)
    smooth(o)
    bevel = o.modifiers.new("Soft anatomical transitions", "BEVEL")
    bevel.width = min(r1, r2) * 0.16
    bevel.segments = 2
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    mesh_objects.append(o)
    return o

def curve_mesh(name, points, bevel, mat, resolution=10, radii=None):
    curve = bpy.data.curves.new(name + "_Curve", "CURVE")
    curve.dimensions = "3D"
    curve.resolution_u = resolution
    curve.bevel_depth = bevel
    curve.bevel_resolution = 4
    spline = curve.splines.new("BEZIER")
    spline.bezier_points.add(len(points)-1)
    for index, (p, co) in enumerate(zip(spline.bezier_points, points)):
        p.co = co
        p.handle_left_type = "AUTO"
        p.handle_right_type = "AUTO"
        if radii is not None and index < len(radii):
            p.radius = radii[index]
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.object
    smooth(obj)
    mesh_objects.append(obj)
    return obj

def join_remesh(objects, name, voxel_size=0.04, smooth_iterations=3):
    global mesh_objects
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    joined = bpy.context.object
    joined.name = name
    remesh = joined.modifiers.new("VoxelUnion", "REMESH")
    remesh.mode = "VOXEL"
    remesh.voxel_size = voxel_size
    bpy.ops.object.modifier_apply(modifier=remesh.name)
    relax = joined.modifiers.new("SurfaceRelax", "SMOOTH")
    relax.factor = 0.7
    relax.iterations = smooth_iterations
    bpy.ops.object.modifier_apply(modifier=relax.name)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    smooth(joined)
    mesh_objects = [obj for obj in mesh_objects if obj not in objects]
    mesh_objects.append(joined)
    return joined


def make_continuous_trunk(points):
    curve = bpy.data.curves.new("Elephant_Trunk_Continuous_Curve", "CURVE")
    curve.dimensions = "3D"
    curve.resolution_u = 24
    curve.bevel_depth = 0.235
    curve.bevel_resolution = 8
    spline = curve.splines.new("BEZIER")
    spline.bezier_points.add(len(points)-1)
    trunk_radii = [1.15, 1.0, 0.84, 0.70, 0.59, 0.48, 0.38]
    for index, (point, co) in enumerate(zip(spline.bezier_points, points)):
        point.co = co
        point.handle_left_type = "AUTO"
        point.handle_right_type = "AUTO"
        point.radius = trunk_radii[index]
    obj = bpy.data.objects.new("Elephant_Trunk_Continuous", curve)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(SKIN)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.object
    smooth(obj)
    mesh_objects.append(obj)
    return obj


# Body proportions: adult African savannah elephant, facing -Y.
body_core = uv_sphere("Elephant_Torso_Core", (0, 0.20, 1.98), (1.06, 1.82, 1.08), SKIN, 48, 32)
shoulder_mass = uv_sphere("Elephant_Shoulder_Mass", (0, -0.72, 2.04), (1.03, 0.92, 1.05), SKIN, 40, 28)
rump_mass = uv_sphere("Elephant_Rump_Mass", (0, 1.18, 1.98), (0.98, 0.92, 0.98), SKIN, 40, 28)
body = join_remesh([body_core, shoulder_mass, rump_mass], "Elephant_Torso", 0.045, 4)
head_core = uv_sphere("Elephant_Head_Core", (0, -1.25, 2.45), (0.78, 0.80, 0.84), SKIN, 40, 28)
brow_mass = uv_sphere("Elephant_Brow_Mass", (0, -1.60, 2.78), (0.62, 0.34, 0.31), SKIN, 32, 20)
cheek_left = uv_sphere("Elephant_Cheek_Mass_L", (-0.54, -1.46, 2.20), (0.36, 0.38, 0.46), SKIN, 28, 18)
cheek_right = uv_sphere("Elephant_Cheek_Mass_R", (0.54, -1.46, 2.20), (0.36, 0.38, 0.46), SKIN, 28, 18)
head = join_remesh([head_core, brow_mass, cheek_left, cheek_right], "Elephant_Head", 0.032, 3)
lower_jaw = uv_sphere("Elephant_Lower_Jaw", (0, -1.38, 2.02), (0.50, 0.48, 0.27), SKIN, 32, 20)
mouth_line = curve_mesh("Elephant_Mouth_Line", [(-0.34,-1.73,1.96),(0,-1.82,1.92),(0.34,-1.73,1.96)], 0.016, EYE, 8)

# Large African ears with a broad outer lobe and darker inner surface.
ear_l = uv_sphere("Elephant_Ear_L", (-0.82, -1.05, 2.58), (0.64, 0.12, 0.80), SKIN, 40, 28)
ear_l.rotation_euler[1] = -0.16
ear_r = uv_sphere("Elephant_Ear_R", (0.82, -1.05, 2.58), (0.64, 0.12, 0.80), SKIN, 40, 28)
ear_r.rotation_euler[1] = 0.16
ear_inner_l = uv_sphere("Elephant_Ear_Inner_L", (-0.82, -1.175, 2.58), (0.49, 0.035, 0.62), EAR, 32, 20)
ear_inner_r = uv_sphere("Elephant_Ear_Inner_R", (0.82, -1.175, 2.58), (0.49, 0.035, 0.62), EAR, 32, 20)
ear_inner_l.rotation_euler[1] = -0.16
ear_inner_r.rotation_euler[1] = 0.16

# Eyes, eyelids and highlights.
for side, x in (("L", -0.62), ("R", 0.62)):
    uv_sphere("Elephant_EyeSocket_" + side, (x, -1.73, 2.55), (0.09, 0.06, 0.085), SKIN, 24, 16)
    uv_sphere("Elephant_Eye_" + side, (x, -1.77, 2.56), (0.035, 0.022, 0.040), EYE, 24, 16)
    uv_sphere("Elephant_EyeCatch_" + side, (x-0.008, -1.789, 2.575), (0.008, 0.005, 0.008), HIGHLIGHT, 12, 8)

# Trunk is articulated in six tapered sections with a flexible tip.
trunk_points = [
    (0.0, -1.70, 2.34), (0.0, -1.93, 2.08), (0.0, -2.13, 1.78),
    (0.0, -2.31, 1.45), (0.0, -2.43, 1.10), (0.0, -2.48, 0.77),
    (0.0, -2.43, 0.52)
]
trunk_mesh = make_continuous_trunk(trunk_points)
uv_sphere("Elephant_Trunk_Tip", trunk_points[-1], (0.15, 0.15, 0.16), SKIN, 24, 16)
# Two small nostril openings on the trunk tip.
for side, x in (("L", -0.07), ("R", 0.07)):
    uv_sphere("Trunk_Nostril_" + side, (x, -2.53, 0.55), (0.025, 0.025, 0.035), EYE, 12, 8)

# Long, gently curved ivory tusks, characteristic of an adult African elephant.
tusk_l = curve_mesh("Elephant_Tusk_L", [(-0.58,-1.76,2.12),(-0.82,-2.06,2.18),(-1.02,-2.36,2.42),(-1.03,-2.60,2.78)], 0.105, IVORY, 12, [1.15,0.90,0.55,0.08])
tusk_r = curve_mesh("Elephant_Tusk_R", [(0.58,-1.76,2.12),(0.82,-2.06,2.18),(1.02,-2.36,2.42),(1.03,-2.60,2.78)], 0.105, IVORY, 12, [1.15,0.90,0.55,0.08])

# Four heavy legs with tapered ankles, broad feet and visible toenails.
leg_defs = [
    ("front_L", -0.66, -0.88, 2.00),
    ("front_R",  0.66, -0.88, 2.00),
    ("rear_L",  -0.64,  1.16, 1.92),
    ("rear_R",   0.64,  1.16, 1.92)
]
for name, x, y, topz in leg_defs:
    leg_segment = tapered_segment("Elephant_Leg_Segment_" + name, (x,y,topz), (x*1.02,y-0.02,0.43), 0.39, 0.30, SKIN, 32)
    foot_mass = uv_sphere("Elephant_Foot_Mass_" + name, (x*1.02,y-0.10,0.28), (0.38,0.43,0.25), SKIN, 32, 20)
    join_remesh([leg_segment, foot_mass], "Elephant_Leg_" + name, 0.025, 2)
    for toe in range(3):
        tx = x*1.02 + (toe-1)*0.17
        uv_sphere("Elephant_Toenail_" + name + "_" + str(toe), (tx,y-0.43,0.24), (0.042,0.060,0.050), NAIL, 16, 10)

# Tail with tuft.
tail = curve_mesh("Elephant_Tail", [(0,1.62,2.34),(0,1.92,1.96),(0,2.05,1.48),(0,2.12,1.13)], 0.075, SKIN)
uv_sphere("Elephant_Tail_Tuft", (0,2.12,1.08), (0.10,0.13,0.22), SKIN, 20, 14)

# Subtle anatomical skin folds around shoulders and legs as thin curved ridges.
for side, x in (("L",-0.93),("R",0.93)):
    for i in range(3):
        z = 1.72 + i*0.17
        curve_mesh("Shoulder_Fold_%s_%d" % (side,i), [(x,-0.96,z),(x*1.04,-0.72,z+0.04),(x,-0.48,z)], 0.018, SKIN, 8)

# Armature with body, head, ears, trunk, legs and tail.
arm_data = bpy.data.armatures.new("AfricanElephant_Rig")
rig = bpy.data.objects.new("AfricanElephant_Rig", arm_data)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bones = {}
def add_bone(name, head_pos, tail_pos, parent=None, connected=False):
    b = arm_data.edit_bones.new(name)
    b.head = head_pos
    b.tail = tail_pos
    if parent:
        b.parent = arm_data.edit_bones[parent]
        b.use_connect = connected
    bones[name] = b
    return b
add_bone("root", (0,0,0), (0,0,1.0))
add_bone("body", (0,0.35,1.4), (0,0.35,2.3), "root")
add_bone("head", (0,-0.95,2.30), (0,-1.35,2.75), "body")
add_bone("ear.L", (-0.72,-1.05,2.45), (-1.05,-1.05,2.65), "head")
add_bone("ear.R", (0.72,-1.05,2.45), (1.05,-1.05,2.65), "head")
for i in range(len(trunk_points)-1):
    add_bone("trunk_%02d" % (i+1), trunk_points[i], trunk_points[i+1], "head" if i==0 else "trunk_%02d" % i)
for name, x, y, topz in leg_defs:
    add_bone("leg_" + name, (x,y,topz), (x,y,topz-0.65), "body")
add_bone("tail", (0,1.55,2.28), (0,1.94,1.78), "body")
bpy.ops.object.mode_set(mode="OBJECT")

# Parent each mesh rigidly to the anatomical bone it represents; articulated trunk sections
# and limbs remain independently animated while preserving a light, stable rig.
def attach(obj, bone_name):
    world = obj.matrix_world.copy()
    obj.parent = rig
    obj.parent_type = "BONE"
    obj.parent_bone = bone_name
    obj.matrix_world = world


def bind_trunk_mesh(obj):
    world = obj.matrix_world.copy()
    obj.parent = rig
    obj.matrix_world = world
    armature_modifier = obj.modifiers.new("AfricanElephant_Trunk_Armature", "ARMATURE")
    armature_modifier.object = rig
    groups = [obj.vertex_groups.new(name="trunk_%02d" % (i+1)) for i in range(len(trunk_points)-1)]
    segments = [(Vector(trunk_points[i]), Vector(trunk_points[i+1])) for i in range(len(trunk_points)-1)]
    for vertex in obj.data.vertices:
        point = obj.matrix_world @ vertex.co
        best_index, best_t, best_distance = 0, 0.0, float("inf")
        for i, (a, b) in enumerate(segments):
            ab = b - a
            t = max(0.0, min(1.0, (point-a).dot(ab) / max(ab.length_squared, 1e-8)))
            closest = a + ab*t
            distance = (point-closest).length_squared
            if distance < best_distance:
                best_index, best_t, best_distance = i, t, distance
        first_weight = 1.0 - best_t
        second_weight = best_t
        if best_index + 1 < len(groups):
            groups[best_index].add([vertex.index], first_weight, "REPLACE")
            groups[best_index+1].add([vertex.index], second_weight, "REPLACE")
        else:
            groups[best_index].add([vertex.index], 1.0, "REPLACE")

for obj in mesh_objects:
    n = obj.name.lower()
    if n == "elephant_trunk_continuous":
        bind_trunk_mesh(obj)
        continue
    bone = "body"
    if "head" in n or "cheek" in n or "brow" in n or "eye" in n or "socket" in n or "tusk" in n or "jaw" in n or "mouth" in n:
        bone = "head"
    elif "ear_" in n:
        bone = "ear.L" if "_l" in n.lower() else "ear.R"
    elif "trunk_segment_01" in n:
        bone = "trunk_01"
    elif "trunk_segment_02" in n:
        bone = "trunk_02"
    elif "trunk_segment_03" in n:
        bone = "trunk_03"
    elif "trunk_segment_04" in n:
        bone = "trunk_04"
    elif "trunk_segment_05" in n:
        bone = "trunk_05"
    elif "trunk_segment_06" in n or "trunk_tip" in n or "nostril" in n:
        bone = "trunk_06"
    elif "trunk_joint_" in n:
        joint_index = int(n.rsplit("_", 1)[1])
        bone = "trunk_%02d" % joint_index
    elif "leg_front_l" in n or "foot_front_l" in n or "toenail_front_l" in n:
        bone = "leg_front_L"
    elif "leg_front_r" in n or "foot_front_r" in n or "toenail_front_r" in n:
        bone = "leg_front_R"
    elif "leg_rear_l" in n or "foot_rear_l" in n or "toenail_rear_l" in n:
        bone = "leg_rear_L"
    elif "leg_rear_r" in n or "foot_rear_r" in n or "toenail_rear_r" in n:
        bone = "leg_rear_R"
    elif "tail" in n:
        bone = "tail"
    elif "shoulder_fold_l" in n:
        bone = "body"
    elif "shoulder_fold_r" in n:
        bone = "body"
    attach(obj, bone)

# Two looping actions: slow breathing/ear/trunk idle and a measured walking gait.
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode="POSE")
for pb in rig.pose.bones:
    pb.rotation_mode = "XYZ"

def key_action(name, frames, values):
    action = bpy.data.actions.new(name)
    rig.animation_data_create()
    rig.animation_data.action = action
    for frame, pose in zip(frames, values):
        bpy.context.scene.frame_set(frame)
        for bone_name, rot in pose.items():
            pb = rig.pose.bones.get(bone_name)
            if pb:
                pb.rotation_euler = rot
                pb.keyframe_insert(data_path="rotation_euler", frame=frame, group=bone_name)
    # Blender 5.x stores action curves in layered action slots; default Bezier interpolation is retained.
    action.use_fake_user = True
    return action

key_action("Elephant_Idle", [1,24,48], [
    {"body":(0,0,0), "head":(0.015,0,0), "ear.L":(0,0,-0.035), "ear.R":(0,0,0.035), "trunk_02":(0.015,0,0), "trunk_04":(-0.02,0,0), "tail":(0.02,0,0)},
    {"body":(0.012,0,0), "head":(-0.015,0,0), "ear.L":(0,0,0.04), "ear.R":(0,0,-0.04), "trunk_02":(-0.025,0,0), "trunk_04":(0.025,0,0), "tail":(-0.025,0,0)},
    {"body":(0,0,0), "head":(0.015,0,0), "ear.L":(0,0,-0.035), "ear.R":(0,0,0.035), "trunk_02":(0.015,0,0), "trunk_04":(-0.02,0,0), "tail":(0.02,0,0)}
])
key_action("Elephant_Walk", [1,13,25,37,49], [
    {"leg_front_L":(0.24,0,0), "leg_front_R":(-0.24,0,0), "leg_rear_L":(-0.20,0,0), "leg_rear_R":(0.20,0,0), "body":(0.025,0,0), "head":(0.035,0,0), "trunk_02":(0.05,0,0), "tail":(0.03,0,0)},
    {"leg_front_L":(0,0,0), "leg_front_R":(0,0,0), "leg_rear_L":(0,0,0), "leg_rear_R":(0,0,0), "body":(-0.02,0,0), "head":(-0.02,0,0), "trunk_02":(-0.035,0,0), "tail":(-0.02,0,0)},
    {"leg_front_L":(-0.24,0,0), "leg_front_R":(0.24,0,0), "leg_rear_L":(0.20,0,0), "leg_rear_R":(-0.20,0,0), "body":(0.025,0,0), "head":(0.035,0,0), "trunk_02":(0.05,0,0), "tail":(0.03,0,0)},
    {"leg_front_L":(0,0,0), "leg_front_R":(0,0,0), "leg_rear_L":(0,0,0), "leg_rear_R":(0,0,0), "body":(-0.02,0,0), "head":(-0.02,0,0), "trunk_02":(-0.035,0,0), "tail":(-0.02,0,0)},
    {"leg_front_L":(0.24,0,0), "leg_front_R":(-0.24,0,0), "leg_rear_L":(-0.20,0,0), "leg_rear_R":(0.20,0,0), "body":(0.025,0,0), "head":(0.035,0,0), "trunk_02":(0.05,0,0), "tail":(0.03,0,0)}
])
bpy.ops.object.mode_set(mode="OBJECT")

# Ensure the idle action is the default in Blender's source file.
rig.animation_data.action = bpy.data.actions.get("Elephant_Idle")
bpy.context.scene.frame_start = 1
bpy.context.scene.frame_end = 48
bpy.context.scene.render.fps = 24

# Main export: rigged full-detail model with both animation actions.
bpy.ops.object.select_all(action="DESELECT")
for obj in mesh_objects:
    obj.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(
    filepath=GLB, export_format="GLB", use_selection=True,
    export_animations=True, export_animation_mode="ACTIONS",
    export_skins=True, export_apply=True, export_yup=True
)

# LOD1: duplicate all visible mesh pieces, decimate each independently, preserve bone parenting.
lod_objects = []
for obj in mesh_objects:
    dup = obj.copy()
    dup.data = obj.data.copy()
    dup.name = obj.name + "_LOD1"
    bpy.context.collection.objects.link(dup)
    world = obj.matrix_world.copy()
    dup.parent = obj.parent
    dup.parent_type = obj.parent_type
    dup.parent_bone = obj.parent_bone
    dup.matrix_world = world
    mod = dup.modifiers.new("LOD1_Decimate", "DECIMATE")
    mod.ratio = 0.52
    bpy.context.view_layer.objects.active = dup
    try:
        bpy.ops.object.modifier_apply(modifier=mod.name)
    except Exception:
        dup.modifiers.remove(mod)
    lod_objects.append(dup)
bpy.ops.object.select_all(action="DESELECT")
for obj in lod_objects:
    obj.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(
    filepath=LOD, export_format="GLB", use_selection=True,
    export_animations=True, export_animation_mode="ACTIONS",
    export_skins=True, export_apply=True, export_yup=True
)
for obj in lod_objects:
    bpy.data.objects.remove(obj, do_unlink=True)

# Save editable Blender source with camera, lighting and a simple neutral studio floor.
floor_mat = bpy.data.materials.new("MAT_PREVIEW_GROUND")
floor_mat.diffuse_color = (0.16,0.18,0.16,1)
floor_mat.use_nodes = True
floor_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.16,0.18,0.16,1)
floor_mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.95
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,0))
floor = bpy.context.object
floor.name = "Preview_Ground"
floor.data.materials.append(floor_mat)
bpy.ops.object.camera_add(location=(7.4,-10.5,6.1))
cam = bpy.context.object
cam.name = "Preview_Camera"
target = Vector((0,-0.25,1.55))
cam.rotation_euler = (target - cam.location).to_track_quat("-Z","Y").to_euler()
cam.data.type = "ORTHO"
cam.data.ortho_scale = 7.6
bpy.context.scene.camera = cam
for name, loc, power, size in [
    ("Key", (1,-6,8), 2200, 5.0),
    ("Fill", (-6,-1,4), 1650, 4.0),
    ("Rim", (2,5,6), 2400, 3.0)
]:
    bpy.ops.object.light_add(type="AREA", location=loc)
    light = bpy.context.object
    light.name = name
    light.data.energy = power
    light.data.shape = "DISK"
    light.data.size = size
    light.rotation_euler = (Vector((0,0,1.5))-light.location).to_track_quat("-Z","Y").to_euler()
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 8
scene.cycles.use_denoising = True
scene.render.resolution_x = 800
scene.render.resolution_y = 600
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = PREVIEW
scene.world.color = (0.12,0.12,0.12)
scene.view_settings.view_transform = "AgX"
# Restore the idle pose, save the editable source, then render on CPU (Intel UHD 620 has no usable Vulkan device).
rig.animation_data.action = bpy.data.actions.get("Elephant_Idle")
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=SRC)
bpy.ops.render.render(write_still=True)
triangles = 0
for obj in mesh_objects:
    if obj.type == "MESH":
        triangles += sum(max(0, len(p.vertices)-2) for p in obj.data.polygons)
manifest = {
    "asset_id": "KYL-WLD-ELEPHANT-001",
    "name": "African Savannah Elephant",
    "category": "wildlife/large_mammals/african_elephant",
    "species": "Loxodonta africana",
    "habitats": ["savannah", "woodland", "riverine", "lakeside"],
    "source_blend": "art_source/wildlife/african_elephant_v3.blend",
    "godot_glb": "godot/assets/wildlife/large_mammals/african_elephant/african_elephant_v3.glb",
    "lod1_glb": "godot/assets/wildlife/large_mammals/african_elephant/african_elephant_v3_lod1.glb",
    "preview": "godot/assets/wildlife/large_mammals/african_elephant/african_elephant_v3_preview.png",
    "texture_maps": ["elephant_skin_basecolor.png", "elephant_skin_normal.png", "elephant_skin_roughness.png", "elephant_ear_inner_basecolor.png", "elephant_ear_inner_normal.png", "elephant_ear_inner_roughness.png"],
    "texture_resolution": "512x512",
    "rig": "AfricanElephant_Rig; articulated trunk, ears, four legs, head and tail",
    "animations": ["Elephant_Idle", "Elephant_Walk"],
    "lod_ratio": 0.52,
    "triangles_estimate": triangles,
    "scale_meters_approx": {"height": 3.2, "body_length": 3.4},
    "collision_recommendation": "CapsuleShape3D radius 0.82 m, height 3.35 m; scene test confirms resource presence, physical fit pending live test",
    "verification": "Blender source, rigged GLB, LOD1 GLB and rendered preview generated. Godot import, animation playback, collision and habitat AI verification pending.",
    "production_status": "MODELLED_AND_EXPORTED_PENDING_GODOT_QA"
}
with open(MANIFEST, "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2)
print("ELEPHANT_ASSET_BUILD_COMPLETE")
print("SOURCE=" + SRC)
print("GLB=" + GLB)
print("LOD1=" + LOD)
print("PREVIEW=" + PREVIEW)
print("TRIANGLES_ESTIMATE=" + str(triangles))
print("MESH_OBJECTS=" + str(len(mesh_objects)))

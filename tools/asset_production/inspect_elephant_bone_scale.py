import bpy
bpy.ops.import_scene.gltf(filepath=r'C:\KYLAN\art_source\wildlife\animated_cc0\african_elephant_animated_cc0.glb')
arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o.name=='African Elephant')
print('MESH_DIMS',tuple(round(v,4) for v in mesh.dimensions),'MESH_LOC',tuple(round(v,4) for v in mesh.location),'MESH_WORLD',tuple(round(v,4) for v in mesh.matrix_world.translation))
for name in ['Hips','Spine','Chest','Neck','Head','FrontLeftUpperLeg','FrontLeftLowerLeg','FrontLeftFoot','HindLeftUpperLeg','HindLeftLowerLeg','HindLeftFoot']:
    b=arm.data.bones.get(name)
    if b: print('BONE',name,'HEAD',tuple(round(v,4) for v in b.head_local),'TAIL',tuple(round(v,4) for v in b.tail_local))
points=[mesh.matrix_world @ __import__('mathutils').Vector(c) for c in mesh.bound_box]
print('MESH_BOUNDS_Z',min(p.z for p in points),max(p.z for p in points),'HEIGHT',max(p.z for p in points)-min(p.z for p in points))

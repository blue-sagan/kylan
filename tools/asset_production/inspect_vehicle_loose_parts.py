import bpy, os
from mathutils import Vector
SRC=r'C:\KYLAN\art_source\vehicles\mint_cc0\military_utility_4x4.glb'
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=SRC)
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.ops.object.select_all(action='DESELECT'); mesh.select_set(True); bpy.context.view_layer.objects.active=mesh
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
print('PART_COUNT',len([o for o in bpy.context.scene.objects if o.type=='MESH']))
for o in [o for o in bpy.context.scene.objects if o.type=='MESH']:
 pts=[o.matrix_world @ Vector(c) for c in o.bound_box]
 center=(min(p.x for p in pts)+max(p.x for p in pts))/2,(min(p.y for p in pts)+max(p.y for p in pts))/2,(min(p.z for p in pts)+max(p.z for p in pts))/2
 tri=sum(max(0,len(poly.vertices)-2) for poly in o.data.polygons)
 print('PART',o.name,'TRIS',tri,'DIMS',tuple(round(v,3) for v in o.dimensions),'CENTER',tuple(round(v,3) for v in center),'MATS',[m.name for m in o.data.materials])

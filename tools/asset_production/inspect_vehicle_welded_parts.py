import bpy, os
from mathutils import Vector
BASE=r'C:\KYLAN\art_source\vehicles\mint_cc0'
for name in ['military_utility_4x4','lifted_pickup_truck','silver_luxury_suv']:
 bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=os.path.join(BASE,name+'.glb'))
 mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
 bpy.ops.object.select_all(action='DESELECT'); mesh.select_set(True); bpy.context.view_layer.objects.active=mesh
 bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
 try: bpy.ops.mesh.merge_by_distance(distance=0.0005)
 except: bpy.ops.mesh.remove_doubles(threshold=0.0005)
 bpy.ops.object.mode_set(mode='OBJECT')
 welded_verts=len(mesh.data.vertices)
 bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 print('=== WELDED',name,'PARTS',len(objs),'WELDED_VERTS',welded_verts,'===')
 for o in objs:
  pts=[o.matrix_world @ Vector(c) for c in o.bound_box]
  center=Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts)))
  maximum=Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)))
  center=(center+maximum)*0.5
  tri=sum(max(0,len(poly.vertices)-2) for poly in o.data.polygons)
  print('PART',o.name,'TRIS',tri,'VERTS',len(o.data.vertices),'DIMS',tuple(round(v,3) for v in o.dimensions),'CENTER',tuple(round(v,3) for v in center))

import bpy, os
BASE=r'C:\KYLAN\art_source\vehicles\mint_cc0'
for name in ['military_utility_4x4','lifted_pickup_truck','white_luxury_suv']:
 p=os.path.join(BASE,name+'.glb')
 bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=p)
 print('=== VEHICLE',name,'===')
 for o in bpy.context.scene.objects:
  if o.type in {'MESH','EMPTY','ARMATURE'}:
   tri=sum(max(0,len(poly.vertices)-2) for poly in o.data.polygons) if o.type=='MESH' else 0
   print('NODE',o.name,o.type,'PARENT',o.parent.name if o.parent else None,'TRIS',tri,'DIMS',tuple(round(v,3) for v in o.dimensions),'LOC',tuple(round(v,3) for v in o.location),'ROT',tuple(round(v,3) for v in o.rotation_euler))
 for m in bpy.data.materials:
  if m.use_nodes:
   for n in m.node_tree.nodes:
    if n.type=='TEX_IMAGE' and n.image: print('TEXTURE',m.name,n.image.name,tuple(n.image.size),n.image.filepath)

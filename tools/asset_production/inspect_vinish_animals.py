import bpy, os
BASE=r'C:\KYLAN\art_source\wildlife\vinish_wildlife_ccby4\wildlife'
for species in ['giraffe','zebra','rhino','hippo']:
 bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=os.path.join(BASE,species+'.glb'))
 print('=== SPECIES',species,'===')
 for o in bpy.context.scene.objects:
  if o.type in {'MESH','EMPTY','ARMATURE'}:
   tri=sum(max(0,len(p.vertices)-2) for p in o.data.polygons) if o.type=='MESH' else 0
   print('NODE',o.name,o.type,'PARENT',o.parent.name if o.parent else None,'TRIS',tri,'DIMS',tuple(round(v,3) for v in o.dimensions),'LOC',tuple(round(v,3) for v in o.location))
 for a in bpy.data.actions: print('ACTION',a.name,'RANGE',tuple(round(v,2) for v in a.frame_range),'CURVES',len(a.fcurves) if hasattr(a,'fcurves') else 'layered')
 for m in bpy.data.materials:
  if m.use_nodes:
   for n in m.node_tree.nodes:
    if n.type=='TEX_IMAGE' and n.image: print('TEXTURE',m.name,n.image.name,tuple(n.image.size))

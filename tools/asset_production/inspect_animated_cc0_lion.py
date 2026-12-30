import bpy
SRC=r'C:\KYLAN\art_source\wildlife\animated_cc0\african_lion_animated_cc0.glb'
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=SRC)
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
armatures=[o for o in bpy.context.scene.objects if o.type=='ARMATURE']
print('LION_MESHES',len(meshes),'ARMATURES',len(armatures))
for o in bpy.context.scene.objects:
 if o.type in {'MESH','ARMATURE','EMPTY'}:
  tri=sum(max(0,len(p.vertices)-2) for p in o.data.polygons) if o.type=='MESH' else 0
  print('NODE',o.name,o.type,'PARENT',o.parent.name if o.parent else None,'TRIANGLES',tri,'DIMS',tuple(round(v,3) for v in o.dimensions))
for arm in armatures: print('BONES',len(arm.data.bones),[b.name for b in arm.data.bones])
for a in bpy.data.actions: print('ACTION',a.name,'RANGE',tuple(round(v,2) for v in a.frame_range),'FCURVES',len(a.fcurves) if hasattr(a,'fcurves') else 'layered')
for m in bpy.data.materials:
 if m.use_nodes:
  for n in m.node_tree.nodes:
   if n.type=='TEX_IMAGE': print('IMAGE',m.name,n.image.name if n.image else None,tuple(n.image.size) if n.image else None)

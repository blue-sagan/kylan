import bpy
p=r'C:\KYLAN\godot\assets\wildlife\large_mammals\african_elephant\african_elephant_cc0_animated_lods.glb'
bpy.ops.import_scene.gltf(filepath=p)
for o in bpy.context.scene.objects:
 if o.type in {'MESH','ARMATURE','EMPTY'}: print('NODE',o.name,o.type,'PARENT',o.parent.name if o.parent else None,'HIDE',o.hide_viewport,o.hide_render)
for a in bpy.data.actions: print('ACTION',a.name,tuple(a.frame_range))
for m in bpy.data.materials:
 if m.use_nodes:
  for n in m.node_tree.nodes:
   if n.type=='TEX_IMAGE': print('TEXTURE',m.name,n.image.name if n.image else None,tuple(n.image.size) if n.image else None)

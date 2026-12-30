import bpy
bpy.ops.wm.open_mainfile(filepath=r'C:\KYLAN\art_source\wildlife\animated_cc0\african_elephant_cc0_production.blend')
for mat in bpy.data.materials:
 print('MATERIAL',mat.name,'NODES',mat.use_nodes,'DIFFUSE',tuple(round(v,3) for v in mat.diffuse_color))
 if mat.use_nodes:
  nt=mat.node_tree
  for node in nt.nodes:
   if node.type=='BSDF_PRINCIPLED':
    inp=node.inputs.get('Base Color')
    print(' PRINCIPLED',node.name,'BASE_LINKED',bool(inp and inp.is_linked),'BASE_VALUE',tuple(round(v,3) for v in inp.default_value) if inp else None,'LINKS',[(l.from_node.name,l.from_socket.name) for l in inp.links] if inp else [])
   elif node.type=='TEX_IMAGE':
    print(' IMAGE',node.name,node.image.name if node.image else None,tuple(node.image.size) if node.image else None,node.image.colorspace_settings.name if node.image else None)
for action in bpy.data.actions:
 print('ACTION',action.name,tuple(action.frame_range))

import bpy, numpy as np
p=r'C:\KYLAN\art_source\wildlife\animated_cc0\african_lion_cc0_production.blend'
bpy.ops.wm.open_mainfile(filepath=p)
for m in bpy.data.materials:
 print('MAT',m.name)
 if m.use_nodes:
  for n in m.node_tree.nodes:
   print('NODE',n.name,n.type)
   if n.type=='TEX_IMAGE' and n.image:
    a=np.asarray(n.image.pixels[:],dtype=np.float32).reshape((-1,4))
    print(' IMAGE',n.image.name,'MEAN',a[:,:3].mean(axis=0),'P95',np.percentile(a[:,:3],95,axis=0),'SIZE',tuple(n.image.size))
   if n.type=='BSDF_PRINCIPLED':
    s=n.inputs.get('Base Color')
    print(' BASE_LINKS',[(l.from_node.name,l.from_socket.name) for l in s.links])

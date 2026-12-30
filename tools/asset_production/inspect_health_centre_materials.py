import bpy
for m in bpy.data.materials:
    if not m.use_nodes: continue
    p=m.node_tree.nodes.get("Principled BSDF")
    if not p: continue
    links=[(l.from_node.name,l.from_socket.name,l.to_socket.name) for l in m.node_tree.links if l.to_node==p]
    print("MAT",m.name,"base",tuple(m.diffuse_color),"links",links)
for o in [x for x in bpy.context.scene.objects if x.type=="MESH"][:8]:
    print("MESH",o.name,"uv_layers",len(o.data.uv_layers),"verts",len(o.data.vertices))

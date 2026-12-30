import bpy, os
p = r'C:\KYLAN\art_source\wildlife\reference_assets\african-elephant-innerscene-cc0.glb'
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
res = bpy.ops.import_scene.gltf(filepath=p)
print('IMPORT_RESULT', res)
mesh_count = 0
triangles = 0
for obj in bpy.context.scene.objects:
    if obj.type == 'MESH':
        mesh_count += 1
        tris = sum(max(0, len(poly.vertices)-2) for poly in obj.data.polygons)
        triangles += tris
        print('MESH', obj.name, 'VERTS', len(obj.data.vertices), 'TRIS', tris, 'DIMS', tuple(round(v,3) for v in obj.dimensions), 'MATERIALS', len(obj.data.materials))
    elif obj.type == 'ARMATURE':
        print('ARMATURE', obj.name, 'BONES', len(obj.data.bones))
print('TOTAL_MESHES', mesh_count, 'TOTAL_TRIANGLES', triangles)
print('ACTIONS', [(a.name, len(a.fcurves) if hasattr(a, 'fcurves') else 'layered') for a in bpy.data.actions])
for mat in bpy.data.materials:
    if mat.use_nodes:
        imgs = [n.image for n in mat.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image]
        print('MATERIAL', mat.name, 'IMAGES', [(i.name, tuple(i.size)) for i in imgs])

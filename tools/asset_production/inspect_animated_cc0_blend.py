import bpy
p=r'C:\KYLAN\art_source\wildlife\animated_cc0\african_elephant_animated_cc0.blend'
bpy.ops.wm.open_mainfile(filepath=p)
for obj in bpy.data.objects:
    if obj.type in {'MESH','ARMATURE','EMPTY'}:
        print('OBJECT',obj.name,'TYPE',obj.type,'PARENT',obj.parent.name if obj.parent else None,'DIMS',tuple(round(v,3) for v in obj.dimensions),'LOC',tuple(round(v,3) for v in obj.location),'SCALE',tuple(round(v,3) for v in obj.scale),'HIDE_RENDER',obj.hide_render,'HIDE_VIEWPORT',obj.hide_viewport,'VISIBLE',obj.visible_get())
        if obj.type=='MESH':
            print('  VERTS',len(obj.data.vertices),'FACES',len(obj.data.polygons),'MATERIALS',[m.name for m in obj.data.materials])
for mat in bpy.data.materials:
    print('MATERIAL',mat.name,'USE_NODES',mat.use_nodes,'DIFFUSE',tuple(round(v,3) for v in mat.diffuse_color))
    if mat.use_nodes:
        for n in mat.node_tree.nodes:
            if n.type=='TEX_IMAGE':
                print('  IMAGE_NODE',n.name,'IMAGE',n.image.name if n.image else None,'SIZE',tuple(n.image.size) if n.image else None,'COLORSPACE',n.image.colorspace_settings.name if n.image else None)
            elif n.type in {'BSDF_PRINCIPLED','NORMAL_MAP','BUMP'}:
                print('  NODE',n.type,n.name)
for image in bpy.data.images:
    print('IMAGE',image.name,'SIZE',tuple(image.size),'SOURCE',image.source,'PACKED',bool(image.packed_file),'PATH',image.filepath)
for action in bpy.data.actions:
    print('ACTION',action.name,'RANGE',tuple(action.frame_range))

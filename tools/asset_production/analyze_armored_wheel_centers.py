import bpy, os, math
from mathutils import Vector
SRC=r'C:\KYLAN\art_source\vehicles\mint_cc0\military_utility_4x4.glb'
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=SRC)
mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
root=bpy.data.objects.new('Root',None); bpy.context.collection.objects.link(root)
world=mesh.matrix_world.copy(); mesh.parent=root; mesh.matrix_world=world
root.scale=(2.3,2.3,2.3); root.location.z=1.173; bpy.context.view_layer.update()
centers=[mesh.matrix_world @ poly.center for poly in mesh.data.polygons]
print('BOUNDS',tuple(round(v,3) for v in mesh.dimensions),'CENTER',tuple(round(v,3) for v in mesh.matrix_world.translation))
for cx in [-0.8,0.8]:
 for cy in [-1.5,-1.3,-1.1,1.1,1.3,1.5]:
  best=[]
  for cz in [i/100 for i in range(25,86,5)]:
   count=sum(1 for p in centers if abs(p.x-cx)<0.28 and math.hypot(p.y-cy,p.z-cz)<0.48)
   best.append((count,cz))
  best.sort(reverse=True)
  print('WHEEL_CANDIDATE',cx,cy,best[:4])

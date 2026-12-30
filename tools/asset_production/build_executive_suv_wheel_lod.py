import bpy, os, math
OUT=r'C:\KYLAN\godot\assets\vehicles\kivala_executive_suv\kivala_executive_suv_wheel_lod1.glb'
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
def mat(name,color,metallic,rough):
 m=bpy.data.materials.new(name); m.diffuse_color=(*color,1); m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=(*color,1); p.inputs['Metallic'].default_value=metallic; p.inputs['Roughness'].default_value=rough
 return m
rubber=mat('ExecutiveSUV_LOD_Rubber',(0.025,0.028,0.03),0.0,0.92)
alloy=mat('ExecutiveSUV_LOD_Alloy',(0.42,0.45,0.48),0.82,0.32)
# Cylinder primitive is Z-axis; rotate to X-axis for VehicleWheel3D.
bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=0.437,height=0.13,rotation=(0,math.radians(90),0))
tire=bpy.context.object; tire.name='SUV_Wheel_LOD_Tire'; tire.data.materials.append(rubber)
# Slightly inset alloy hub on each outer side.
for x in [-0.071,0.071]:
 bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=0.245,depth=0.012,location=(x,0,0),rotation=(0,math.radians(90),0))
 hub=bpy.context.object; hub.name='SUV_Wheel_LOD_Alloy'; hub.data.materials.append(alloy)
 bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=0.075,depth=0.015,location=(x*1.12,0,0),rotation=(0,math.radians(90),0))
 cap=bpy.context.object; cap.name='SUV_Wheel_LOD_Cap'; cap.data.materials.append(alloy)
# Join as one reusable LOD mesh.
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=tire
bpy.ops.object.join()
os.makedirs(os.path.dirname(OUT),exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_texcoords=True,export_normals=True,export_cameras=False,export_lights=False)
print('EXPORTED_LOW_POLY_WHEEL_LOD',OUT,os.path.getsize(OUT),'TRIS',sum(max(0,len(p.vertices)-2) for p in tire.data.polygons))

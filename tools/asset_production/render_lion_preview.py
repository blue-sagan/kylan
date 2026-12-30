import bpy
p=r'C:\KYLAN\art_source\wildlife\animated_cc0\african_lion_cc0_production.blend'
out=r'C:\KYLAN\godot\assets\wildlife\large_mammals\african_lion\african_lion_cc0_production_preview.png'
bpy.ops.wm.open_mainfile(filepath=p)
energies={'QA_Key':500,'QA_Fill':240,'QA_Rim':320}
for obj in bpy.data.objects:
 if obj.type=='LIGHT' and obj.name in energies:
  obj.data.energy=energies[obj.name]
if bpy.context.scene.world and bpy.context.scene.world.use_nodes:
 bpy.context.scene.world.node_tree.nodes['Background'].inputs['Strength'].default_value=0.20
scene=bpy.context.scene
scene.cycles.samples=16
scene.render.resolution_x=900
scene.render.resolution_y=700
scene.render.resolution_percentage=100
scene.render.filepath=out
scene.view_settings.look='AgX - Medium High Contrast'
bpy.ops.wm.save_as_mainfile(filepath=p)
bpy.ops.render.render(write_still=True)
print('LION_PREVIEW',out)

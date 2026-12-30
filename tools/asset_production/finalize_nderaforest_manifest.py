import json, os
p=r"C:\KYLAN\godot\assets\outposts\nderaforest_bandit_hideout\asset_manifest.json"
with open(p,encoding="utf-8") as f:m=json.load(f)
m.update({
 "mesh_objects":106,
 "triangles":20034,
 "lod":"LOD0 20,034 triangles; LOD1 11,002 triangles (45.1% fewer than LOD0); switch at 100m; hidden beyond 2.3km",
 "lod0_triangles":20034,
 "lod1_glb":"godot/assets/outposts/nderaforest_bandit_hideout/nderaforest_bandit_hideout_lod1.glb",
 "lod1_triangles":11002,
 "lod1_reduction_vs_lod0_percent":45.1,
 "collision":"Godot StaticBody3D with 21 BoxShape3D collision shapes; 2.6m central entrance is collision-free and barricade beam segments are collidable",
 "godot_scene":"godot/scenes/assets/nderaforest_bandit_hideout.tscn",
 "world_placement_scene":"godot/scenes/main.tscn",
 "world_placement_script":"godot/scripts/bandit_outpost_placement.gd",
 "world_placement_map_km":[15.375,10.375],
 "region":"Ndera Forest",
 "ground_elevation_m":1444.1,
 "forest_clearing_radius_m":75,
 "lod_switch_m":100,
 "max_visibility_distance_m":2300,
 "godot_preview":"docs/asset_reports/nderaforest_hideout_godot_preview.png",
 "verification":"PASS: Blender source and LOD0/LOD1 GLB exports; Godot import; 106 LOD0 mesh components; 1 LOD1 mesh; 9 PBR material definitions; 21 collision shapes; 100m LOD switch; 2.3km visibility culling; central entrance-clear and barricade-collision physics queries; validated Ndera Forest placement at 15.375,10.375km and 1444.1m elevation; 75m vegetation clearing test.",
 "production_status":"First forest bandit hideout integrated into the live world; further outpost variants, faction AI and territory-control gameplay remain.",
 "known_limitations":["No bandit NPCs or territory-control AI are included in this asset","No animated fire, cooking or camp activity","Tent interior collision and player traversal need a manual walkthrough","Day/night camp lighting and fire effects remain","Additional roadside and rural outpost variants are outstanding","Not a final AAA art sign-off"]
})
with open(p,"w",encoding="utf-8",newline="\n") as f:json.dump(m,f,indent=2,ensure_ascii=False);f.write("\n")
print("NDERA_OUTPOST_MANIFEST_UPDATED",p)

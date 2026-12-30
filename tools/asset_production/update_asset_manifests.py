import json, os
ROOT=r"C:\KYLAN"
shop_path=os.path.join(ROOT,"godot","assets","architecture","rural_market_shop","asset_manifest.json")
with open(shop_path,encoding="utf-8") as f: shop=json.load(f)
shop.update({
 "mesh_objects":93,
 "triangles":22692,
 "lod":"LOD0 22,692 triangles; LOD1 14,175 triangles (37.5% fewer than LOD0); switch at 85m",
 "lod0_triangles":22692,
 "lod1_triangles":14175,
 "lod1_reduction_vs_lod0_percent":37.5,
 "collision":"Godot StaticBody3D with 16 aligned BoxShape3D collision shapes; open central storefront entrance is collision-free and rear wall is collidable",
 "godot_scene":"godot/scenes/assets/rural_market_shop.tscn",
 "world_placement_scene":"godot/scenes/main.tscn",
 "world_placement_script":"godot/scripts/rural_market_shop_placement.gd",
 "world_placement_map_km":[18.217,15.163],
 "godot_preview":"docs/asset_reports/kalo_market_cluster_godot_preview.png",
 "verification":"PASS: Blender source and LOD0/LOD1 GLB exports; 36 non-black 512x512 PBR maps; Godot import; 93 LOD0 meshes; 1 LOD1 mesh; 12 materials; 16 aligned collision shapes; 85m LOD switch; entrance-clear and rear-wall collision physics queries; live Kalo world placement.",
 "production_status":"First commercial architecture asset integrated into Kalo; further art polish and gameplay interaction remain.",
 "known_limitations":["No animated/interactive door yet","Interior lighting needs final integration with the world lighting system","Player traversal needs a manual in-game walkthrough","Fine art polish, wear variation and distance/occlusion profiling remain","Not a completed building library or final AAA art sign-off"]
})
with open(shop_path,"w",encoding="utf-8",newline="\n") as f: json.dump(shop,f,indent=2,ensure_ascii=False); f.write("\n")

stall_path=os.path.join(ROOT,"godot","assets","props","kivala_market_stall","asset_manifest.json")
with open(stall_path,encoding="utf-8") as f: stall=json.load(f)
stall.update({
 "mesh_objects":94,
 "triangles":20856,
 "lod":"LOD0 20,856 triangles; LOD1 10,980 triangles (47.4% fewer than LOD0); switch at 85m",
 "lod0_triangles":20856,
 "lod1_glb":"godot/assets/props/kivala_market_stall/kivala_market_stall_lod1.glb",
 "lod1_triangles":10980,
 "lod1_reduction_vs_lod0_percent":47.4,
 "collision":"Godot StaticBody3D with 8 BoxShape3D collision shapes for four support posts, sales counter, rear display table, side screen and customer bench",
 "godot_scene":"godot/scenes/assets/kivala_market_stall.tscn",
 "world_placement_scene":"godot/scenes/main.tscn",
 "world_placement_script":"godot/scripts/market_stall_placement.gd",
 "world_placement_map_km":[18.231,15.163],
 "godot_materials_verified":8,
 "godot_preview":"docs/asset_reports/kalo_market_cluster_godot_preview.png",
 "verification":"PASS: Blender source and LOD0/LOD1 GLB exports; Godot import; 94 LOD0 meshes; 1 LOD1 mesh; 8 imported materials; 8 collision shapes; 85m LOD switch; customer entrance-clear and support-post collision physics queries; live Kalo world placement 14m from market shop.",
 "production_status":"First market-prop asset integrated into the Kalo market cluster; further market population and gameplay interaction remain.",
 "known_limitations":["No vendor NPC or produce interaction yet","No dynamic hanging scale or produce physics","Lighting must be integrated with the world day/night system","Manual player traversal and final art polish remain","Not a completed market or town asset library"]
})
with open(stall_path,"w",encoding="utf-8",newline="\n") as f: json.dump(stall,f,indent=2,ensure_ascii=False); f.write("\n")
print("ASSET_MANIFESTS_UPDATED",shop_path,stall_path)

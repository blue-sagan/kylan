import json, os
p=r"C:\KYLAN\godot\assets\architecture\rural_market_shop\asset_manifest.json"
with open(p,encoding="utf-8") as f: m=json.load(f)
m.update({
 "collision":"Godot StaticBody3D wrapper with 10 BoxShape3D collision shapes",
 "lod":"LOD0 22,584 triangles; LOD1 14,137 triangles (37.4% fewer than LOD0), one mesh draw unit; switch at 85m",
 "lod0_triangles":22584,
 "lod1_glb":"godot/assets/architecture/rural_market_shop/rural_market_shop_lod1.glb",
 "lod1_triangles":14137,
 "lod1_reduction_vs_lod0_percent":37.4,
 "godot_scene":"godot/scenes/assets/rural_market_shop.tscn",
 "world_placement_scene":"godot/scenes/main.tscn",
 "world_placement_script":"godot/scripts/rural_market_shop_placement.gd",
 "world_placement_map_km":[18.217,15.163],
 "godot_preview":"docs/asset_reports/rural_market_shop_godot_preview.png",
 "verification":"PASS: Blender source and LOD0/LOD1 GLB exports; 36 non-black 512x512 PBR maps; Godot import; 92 LOD0 meshes; 1 LOD1 mesh; 12 materials; 10 collision shapes; 85m LOD switch; live Kalo world placement. In-engine preview captured and inspected.",
 "production_status":"First production asset integrated into Kalo; further art polish and gameplay interaction remain. This does not represent completion of the wider asset library.",
 "known_limitations":["No animated/interactive door yet","Interior lighting needs final integration with the world lighting system","LOD/collision behavior still needs an in-game player traversal test","Final art polish and distance/occlusion profiling remain"]
})
with open(p,"w",encoding="utf-8",newline="\n") as f: json.dump(m,f,indent=2,ensure_ascii=False); f.write("\n")
print("MANIFEST_UPDATED",p)

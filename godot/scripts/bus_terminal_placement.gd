extends Node3D

const TERMINAL_SCENE: PackedScene = preload("res://scenes/assets/kivala_regional_bus_terminal.tscn")
const TARGET_MAP_KM := Vector2(20.15, 16.10)
const SEARCH_STEP_KM := 0.08
const SEARCH_ANGLES := 24
const MIN_OTHER_ASSET_CLEARANCE := 65.0

var placed_terminal: Node3D

func _ready() -> void:
	call_deferred("_place_terminal")

func _place_terminal() -> void:
	var world := get_parent()
	if world == null:
		push_warning("Bus terminal placement has no world parent.")
		return
	for _frame in range(180):
		var elevation: Array = world.get("elevation")
		if elevation.size() == 121 and world.get_node_or_null("KaloCity") != null:
			break
		await get_tree().process_frame
	var elevation: Array = world.get("elevation")
	var city := world.get_node_or_null("KaloCity")
	if elevation.size() != 121 or city == null:
		push_warning("Bus terminal placement skipped: Kalo terrain or city geometry did not initialize.")
		return
	var selected := Vector2(-1.0,-1.0)
	var selected_position := Vector3.ZERO
	var radius := 0.25
	while radius <= 2.4 and selected.x < 0.0:
		for i in range(SEARCH_ANGLES):
			var angle := TAU*float(i)/float(SEARCH_ANGLES)
			var candidate := TARGET_MAP_KM+Vector2(cos(angle),sin(angle))*radius
			if candidate.x < 0.5 or candidate.x > 29.5 or candidate.y < 0.5 or candidate.y > 29.5:
				continue
			if not bool(city.call("_is_inside_city",candidate)):
				continue
			var col := clampi(floori(candidate.x*4.0),0,119)
			var row := clampi(floori(candidate.y*4.0),0,119)
			var fx := candidate.x*4.0-float(col)
			var fy := candidate.y*4.0-float(row)
			var ground := float(world.call("_height_at_cell_offset",row,col,fx,fy))
			var pos: Vector3 = world.call("_world_position",candidate.x,candidate.y,ground+0.04)
			if not _clear_of_city_geometry(city,pos):
				continue
			if not _clear_of_existing_placements(world,pos):
				continue
			selected=candidate
			selected_position=pos
			break
		radius+=SEARCH_STEP_KM
	if selected.x < 0.0:
		push_warning("Bus terminal placement found no safe Kalo transport parcel; reusable scene remains available.")
		return
	placed_terminal=TERMINAL_SCENE.instantiate() as Node3D
	if placed_terminal == null:
		push_error("Kivala Regional Bus Terminal failed to instantiate.")
		return
	placed_terminal.name="Kalo_RegionalBusTerminal"
	add_child(placed_terminal)
	placed_terminal.global_position=selected_position
	print("Kivala Regional Bus Terminal placed in Kalo at map %.3f, %.3f km." % [selected.x,selected.y])

func _clear_of_city_geometry(city: Node, pos: Vector3) -> bool:
	var buildings: Array=city.get("_building_transforms")
	for t: Transform3D in buildings:
		var radius=sqrt(pow(t.basis.x.length()*0.5,2)+pow(t.basis.z.length()*0.5,2))+30.0
		if Vector2(t.origin.x-pos.x,t.origin.z-pos.z).length()<radius:
			return false
	var roads: Array=city.get("_road_transforms")
	for t: Transform3D in roads:
		var local: Vector3=t.affine_inverse()*pos
		if absf(local.x)<0.5+30.0/maxf(1.0,t.basis.x.length()) and absf(local.z)<0.5+30.0/maxf(1.0,t.basis.z.length()):
			return false
	return true

func _clear_of_existing_placements(world: Node,pos: Vector3) -> bool:
	for name in ["RuralMarketShopPlacement","MarketStallPlacement","VehiclePlacement","ExecutiveSUVPlacement","BanditOutpostPlacement","HealthCentrePlacement","PrimarySchoolPlacement","ProduceDepotPlacement"]:
		var placement=world.get_node_or_null(name)
		if placement==null:continue
		for child in placement.get_children():
			if child is Node3D and child.global_position.distance_to(pos)<MIN_OTHER_ASSET_CLEARANCE:
				return false
	return true

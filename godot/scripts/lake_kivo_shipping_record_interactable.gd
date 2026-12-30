extends Node3D
class_name KylanLakeKivoShippingRecordInteractable

const MISSION_ID := "M04B_DEAD_CURRENT"
var _progression: Node
var _interaction_enabled := true

func configure(progression: Node) -> void:
	_progression = progression

func _ready() -> void:
	add_to_group("campaign_objectives")
	_build_terminal()

func set_interaction_enabled(enabled: bool) -> void:
	_interaction_enabled = enabled
	var body := get_node_or_null("InteractionCollider") as StaticBody3D
	if body != null:
		body.collision_layer = 1 if enabled else 0
		body.collision_mask = 1 if enabled else 0

func interact_with_player(player: Node) -> bool:
	if not _interaction_enabled or not is_instance_valid(player) or not player is Node3D or not is_instance_valid(_progression):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 3.5:
		return false
	if str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != MISSION_ID or int(_progression.get("current_objective_index")) != 0:
		return false
	if not bool(_progression.call("record_mission_choice",MISSION_ID,"shipping_record_traced",true)):
		return false
	_progression.call("record_mission_choice",MISSION_ID,"contractor_radio_channel_identified",true)
	return bool(_progression.call("advance_objective",MISSION_ID,0))

func _build_terminal() -> void:
	var desk := MeshInstance3D.new()
	desk.name = "ShippingLedgerDesk"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.2,1.0,1.4)
	desk.mesh = mesh
	desk.position.y = 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.34,0.3,0.23)
	desk.material_override = material
	add_child(desk)
	var display := MeshInstance3D.new()
	display.name = "ShippingManifestDisplay"
	var screen := BoxMesh.new()
	screen.size = Vector3(1.2,0.75,0.1)
	display.mesh = screen
	display.position = Vector3(0.0,1.15,-0.12)
	var screen_material := StandardMaterial3D.new()
	screen_material.albedo_color = Color(0.12,0.32,0.36)
	screen_material.emission_enabled = true
	screen_material.emission = Color(0.04,0.16,0.2)
	display.material_override = screen_material
	add_child(display)
	var label := Label3D.new()
	label.text = "KIVO PORT // SHIPPING LEDGER"
	label.font_size = 18
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.0
	label.outline_size = 5
	add_child(label)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position.y = 1.0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.2
	shape.shape = sphere
	body.add_child(shape)
	add_child(body)

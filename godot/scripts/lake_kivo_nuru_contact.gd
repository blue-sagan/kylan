extends Node3D
class_name KylanLakeKivoNuruContact

const MISSION_ID := "M04B_DEAD_CURRENT"
var _progression: Node
var _interaction_enabled := true

func configure(progression: Node) -> void:
	_progression = progression

func _ready() -> void:
	add_to_group("campaign_objectives")
	_build_character()

func set_interaction_enabled(enabled: bool) -> void:
	_interaction_enabled = enabled

func interact_with_player(player: Node) -> bool:
	if not _interaction_enabled or not is_instance_valid(player) or not player is Node3D or not is_instance_valid(_progression):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 4.0 or str(_progression.get("active_mission_id")) != MISSION_ID or str(_progression.get("progression_state")) != "active":
		return false
	if bool(_progression.call("get_mission_choice",MISSION_ID,"nuru_contacted",false)):
		return false
	_progression.call("record_mission_choice",MISSION_ID,"nuru_contacted",true)
	_progression.call("record_mission_choice",MISSION_ID,"civilian_trust_delta",1)
	print("Nuru's fishing cooperative contact explains how the ferry outage isolated the eastern families.")
	return true

func _build_character() -> void:
	var body := MeshInstance3D.new()
	body.name = "NuruFieldClothes"
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.32
	mesh.height = 1.35
	body.mesh = mesh
	body.position.y = 0.92
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.2,0.32,0.34)
	body.material_override = material
	add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position.y = 1.78
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.35,0.22,0.16)
	head.material_override = skin
	add_child(head)
	var collider := StaticBody3D.new()
	collider.name = "InteractionCollider"
	collider.position.y = 0.9
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.85
	shape.shape = sphere
	collider.add_child(shape)
	add_child(collider)
	var label := Label3D.new()
	label.text = "NURU // FISHING COOPERATIVE"
	label.font_size = 18
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.25
	label.outline_size = 5
	add_child(label)

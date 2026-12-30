extends Node3D
class_name KylanActFiveObjectiveInteractable

var _progression: Node
var mission_id := ""
var objective_index := 0
var choice_key := ""
var display_label := ""

func configure(progression: Node,mission: String,index: int,key: String,label_text: String) -> void:
	_progression = progression
	mission_id = mission
	objective_index = index
	choice_key = key
	display_label = label_text

func _ready() -> void:
	add_to_group("campaign_objectives")
	var prop := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.1,1.0,0.55)
	prop.mesh = mesh
	prop.position.y = 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.32,0.34,0.28)
	prop.material_override = material
	add_child(prop)
	var label := Label3D.new()
	label.text = display_label
	label.font_size = 18
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.8
	label.outline_size = 5
	add_child(label)
	var body := StaticBody3D.new()
	body.name = "InteractionCollider"
	body.position.y = 0.9
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	shape.shape = sphere
	body.add_child(shape)
	add_child(body)

func set_interaction_enabled(enabled: bool) -> void:
	var body := get_node_or_null("InteractionCollider") as StaticBody3D
	if body != null:
		body.collision_layer = 1 if enabled else 0
		body.collision_mask = 1 if enabled else 0

func interact_with_player(player: Node) -> bool:
	if not is_instance_valid(player) or not player is Node3D or not is_instance_valid(_progression):
		return false
	if (player as Node3D).global_position.distance_to(global_position) > 3.5 or str(_progression.get("progression_state")) != "active" or str(_progression.get("active_mission_id")) != mission_id or int(_progression.get("current_objective_index")) != objective_index:
		return false
	if not bool(_progression.call("record_mission_choice",mission_id,choice_key,true)):
		return false
	if objective_index == 2:
		if mission_id == "M05A_NDOVU_JUNCTION":
			_progression.call("record_mission_choice",mission_id,"worker_support",1)
			_progression.call("record_mission_choice",mission_id,"civilian_trust",1)
			_progression.call("record_mission_choice",mission_id,"grace_trust",1)
		elif mission_id == "M05B_FUEL_FOR_THE_FIRE":
			_progression.call("record_mission_choice",mission_id,"delivery_protected",true)
			_progression.call("record_mission_choice",mission_id,"public_impact_recorded",true)
			var recipient := str(_progression.call("get_mission_choice",mission_id,"recipient",""))
			_progression.call("record_mission_choice",mission_id,"faction_balance",recipient)
			if recipient == "green_front_relief":
				_progression.call("record_mission_choice",mission_id,"civilian_trust",2)
		elif mission_id == "M05C_SOLDIER_OATH":
			var grace_trust := int(_progression.call("get_mission_choice",mission_id,"grace_trust",0))
			var civilian_trust := int(_progression.call("get_mission_choice","M05A_NDOVU_JUNCTION","civilian_trust",0))
			civilian_trust = maxi(civilian_trust,int(_progression.call("get_mission_choice","M05B_FUEL_FOR_THE_FIRE","civilian_trust",0)))
			_progression.call("record_mission_choice",mission_id,"witnesses_protected",true)
			_progression.call("record_mission_choice",mission_id,"grace_ally",grace_trust >= 2 and civilian_trust >= 2)
		if not bool(_progression.call("advance_objective",mission_id,objective_index)):
			return false
		return bool(_progression.call("complete_active_mission","default"))
	return bool(_progression.call("advance_objective",mission_id,objective_index))

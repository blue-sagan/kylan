extends CanvasLayer
class_name KylanGameHUD

var _player: Node
var _weapon: Node
var _save_system: Node
var _pause_panel: PanelContainer
var _health_bar: ProgressBar
var _health_text: Label
var _ammo_text: Label
var _mission_text: Label
var _objective_text: Label
var _status_text: Label
var _reticle: Label
var _hit_marker: Label
var _hit_marker_remaining := 0.0
var _pause_title: Label
var _resume_button: Button
var _save_button: Button
var _load_button: Button
var _restart_button: Button
var _defeated: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_layout()

func bind_player(player: Node) -> void:
	_player = player
	_refresh_health()

func bind_weapon(weapon: Node) -> void:
	_weapon = weapon
	if _weapon != null and _weapon.has_signal("ammo_changed"):
		if not _weapon.is_connected("ammo_changed", _on_ammo_changed):
			_weapon.connect("ammo_changed", _on_ammo_changed)
		_on_ammo_changed(int(_weapon.get("ammo_in_mag")), int(_weapon.get("reserve_ammo")))
	if _weapon != null and _weapon.has_signal("target_hit"):
		if not _weapon.is_connected("target_hit", _on_target_hit):
			_weapon.connect("target_hit", _on_target_hit)

func bind_save_system(save_system: Node) -> void:
	_save_system = save_system


func bind_mission_director(director: Node) -> void:
	if director == null:
		return
	if director.has_signal("mission_updated"):
		director.connect("mission_updated", _on_mission_updated)
		_on_mission_updated(
			str(director.get("mission_title")),
			str(director.get("objective_text")),
			str(director.get("mission_state"))
		)
	if director.has_signal("mission_completed"):
		director.connect("mission_completed", _on_mission_completed)

func bind_campaign_progression(progression: Node) -> void:
	if progression == null:
		return
	if progression.has_signal("mission_updated") and not progression.is_connected("mission_updated", _on_mission_updated):
		progression.connect("mission_updated", _on_mission_updated)
	if str(progression.get("progression_state")) == "active" or str(progression.get("progression_state")) == "failed":
		_on_mission_updated(
			str(progression.call("get_current_mission_title")),
			str(progression.call("get_current_objective")),
			str(progression.get("progression_state"))
		)


func _process(delta: float) -> void:
	_refresh_health()
	if _hit_marker_remaining > 0.0:
		_hit_marker_remaining = maxf(0.0, _hit_marker_remaining - maxf(delta, 0.0))
		if _hit_marker_remaining <= 0.0:
			if _hit_marker != null:
				_hit_marker.visible = false
			if _reticle != null:
				_reticle.visible = true

func _build_layout() -> void:
	var overlay := Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	var mission_panel := PanelContainer.new()
	mission_panel.name = "MissionPanel"
	mission_panel.position = Vector2(24.0, 24.0)
	mission_panel.custom_minimum_size = Vector2(430.0, 102.0)
	_apply_panel_style(mission_panel)
	overlay.add_child(mission_panel)
	var mission_box := VBoxContainer.new()
	mission_panel.add_child(mission_box)
	_mission_text = Label.new()
	_mission_text.text = "KYLAN  //  FIELD OPERATIONS"
	_mission_text.add_theme_font_size_override("font_size", 18)
	_mission_text.add_theme_color_override("font_color", Color(0.95, 0.72, 0.32))
	mission_box.add_child(_mission_text)
	_objective_text = Label.new()
	_objective_text.text = "Establishing mission link..."
	_objective_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_text.add_theme_font_size_override("font_size", 15)
	_objective_text.add_theme_color_override("font_color", Color(0.91, 0.93, 0.95))
	mission_box.add_child(_objective_text)

	var health_panel := PanelContainer.new()
	health_panel.name = "HealthPanel"
	health_panel.anchor_top = 1.0
	health_panel.anchor_bottom = 1.0
	health_panel.offset_left = 24.0
	health_panel.offset_top = -94.0
	health_panel.offset_right = 340.0
	health_panel.offset_bottom = -24.0
	_apply_panel_style(health_panel)
	overlay.add_child(health_panel)
	var health_box := VBoxContainer.new()
	health_panel.add_child(health_box)
	_health_text = Label.new()
	_health_text.text = "VITALS  100 / 100"
	_health_text.add_theme_font_size_override("font_size", 15)
	health_box.add_child(_health_text)
	_health_bar = ProgressBar.new()
	_health_bar.min_value = 0.0
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.show_percentage = false
	_health_bar.custom_minimum_size = Vector2(280.0, 14.0)
	health_box.add_child(_health_bar)

	var ammo_panel := PanelContainer.new()
	ammo_panel.name = "AmmoPanel"
	ammo_panel.anchor_left = 1.0
	ammo_panel.anchor_right = 1.0
	ammo_panel.anchor_top = 1.0
	ammo_panel.anchor_bottom = 1.0
	ammo_panel.offset_left = -220.0
	ammo_panel.offset_right = -24.0
	ammo_panel.offset_top = -86.0
	ammo_panel.offset_bottom = -24.0
	_apply_panel_style(ammo_panel)
	overlay.add_child(ammo_panel)
	_ammo_text = Label.new()
	_ammo_text.text = "RIFLE  12 / 48"
	_ammo_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ammo_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ammo_text.add_theme_font_size_override("font_size", 20)
	ammo_panel.add_child(_ammo_text)

	var reticle := Label.new()
	reticle.name = "Reticle"
	_reticle = reticle
	reticle.text = "+"
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.position = Vector2(-7.0, -14.0)
	reticle.add_theme_font_size_override("font_size", 24)
	reticle.add_theme_color_override("font_color", Color(0.98, 0.95, 0.80))
	overlay.add_child(reticle)

	_hit_marker = Label.new()
	_hit_marker.name = "HitMarker"
	_hit_marker.text = "×"
	_hit_marker.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_hit_marker.position = Vector2(-12.0, -19.0)
	_hit_marker.add_theme_font_size_override("font_size", 30)
	_hit_marker.add_theme_color_override("font_color", Color(1.0, 0.72, 0.30))
	_hit_marker.visible = false
	overlay.add_child(_hit_marker)

	_status_text = Label.new()
	_status_text.name = "Status"
	_status_text.text = ""
	_status_text.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_status_text.position = Vector2(-150.0, 150.0)
	_status_text.size = Vector2(300.0, 40.0)
	_status_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_text.add_theme_font_size_override("font_size", 22)
	_status_text.add_theme_color_override("font_color", Color(0.96, 0.77, 0.34))
	overlay.add_child(_status_text)

	_pause_panel = PanelContainer.new()
	_pause_panel.name = "PausePanel"
	_pause_panel.anchor_left = 0.5
	_pause_panel.anchor_top = 0.5
	_pause_panel.anchor_right = 0.5
	_pause_panel.anchor_bottom = 0.5
	_pause_panel.offset_left = -180.0
	_pause_panel.offset_top = -160.0
	_pause_panel.offset_right = 180.0
	_pause_panel.offset_bottom = 160.0
	_pause_panel.visible = false
	_pause_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_panel_style(_pause_panel)
	overlay.add_child(_pause_panel)
	var pause_box := VBoxContainer.new()
	pause_box.name = "PauseButtons"
	pause_box.add_theme_constant_override("separation", 12)
	_pause_panel.add_child(pause_box)
	_pause_title = Label.new()
	_pause_title.name = "PauseTitle"
	_pause_title.text = "FIELD OPERATIONS  //  PAUSED"
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_title.add_theme_font_size_override("font_size", 20)
	_pause_title.add_theme_color_override("font_color", Color(0.95, 0.72, 0.32))
	pause_box.add_child(_pause_title)
	var pause_hint := Label.new()
	pause_hint.text = "Progress is saved locally on this PC."
	pause_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_hint.add_theme_font_size_override("font_size", 13)
	pause_box.add_child(pause_hint)
	_resume_button = _add_pause_button(pause_box, "PauseResume", "RESUME  [ESC]", resume_game)
	_save_button = _add_pause_button(pause_box, "PauseSave", "SAVE GAME  [F5]", _save_from_pause)
	_load_button = _add_pause_button(pause_box, "PauseLoad", "LOAD GAME  [F9]", _load_from_pause)
	_restart_button = _add_pause_button(pause_box, "PauseRestart", "RESTART MISSION", _restart_mission)


func _add_pause_button(parent: VBoxContainer, control_name: String, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = control_name
	button.text = title
	button.custom_minimum_size = Vector2(300.0, 42.0)
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func pause_game() -> void:
	if get_tree().paused:
		return
	get_tree().paused = true
	_pause_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func resume_game() -> void:
	if _defeated:
		return
	get_tree().paused = false
	if _pause_panel != null:
		_pause_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _restart_mission() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _trigger_defeat() -> void:
	if _defeated:
		return
	_defeated = true
	_mission_text.text = "KYLAN  //  MISSION FAILED"
	_objective_text.text = "You were eliminated. Load a saved game or restart the mission."
	_status_text.text = "MISSION FAILED"
	_pause_title.text = "MISSION FAILED"
	_resume_button.visible = false
	_save_button.visible = false
	_pause_panel.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _save_from_pause() -> void:
	if _save_system != null and _save_system.has_method("save_game"):
		var succeeded := bool(_save_system.call("save_game"))
		_status_text.text = "GAME SAVED" if succeeded else "SAVE FAILED"


func _load_from_pause() -> void:
	if _save_system != null and _save_system.has_method("load_game"):
		var succeeded := bool(_save_system.call("load_game"))
		if succeeded:
			_defeated = float(_player.call("get_health")) <= 0.0
			_status_text.text = "GAME LOADED"
			if not _defeated:
				_resume_button.visible = true
				_save_button.visible = true
				_pause_title.text = "FIELD OPERATIONS  //  PAUSED"
				resume_game()
		else:
			_status_text.text = "NO SAVE FOUND"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if get_tree().paused:
			resume_game()
		else:
			pause_game()
		get_viewport().set_input_as_handled()


func _apply_panel_style(panel: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.045, 0.065, 0.86)
	style.border_color = Color(0.72, 0.49, 0.22, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	panel.add_theme_stylebox_override("panel", style)

func _refresh_health() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if not _player.has_method("get_health") or not _player.has_method("get_max_health"):
		return
	var health := float(_player.call("get_health"))
	var maximum := maxf(1.0, float(_player.call("get_max_health")))
	_health_bar.max_value = maximum
	_health_bar.value = health
	_health_text.text = "VITALS  %d / %d" % [roundi(health), roundi(maximum)]
	if health <= 0.0:
		_trigger_defeat()

func _on_target_hit(_target: Node, _damage: float) -> void:
	if _hit_marker == null:
		return
	_hit_marker_remaining = 0.18
	_hit_marker.visible = true
	if _reticle != null:
		_reticle.visible = false


func _on_ammo_changed(current: int, reserve: int) -> void:
	if _ammo_text != null:
		_ammo_text.text = "RIFLE  %02d / %02d" % [current, reserve]

func _on_mission_updated(title: String, objective: String, state: String) -> void:
	_mission_text.text = "KYLAN  //  " + title
	_objective_text.text = objective
	match state:
		"completed":
			_status_text.text = "MISSION COMPLETE"
		"failed":
			_status_text.text = "MISSION FAILED"
		_:
			# A newly active mission must not inherit the previous mission's banner.
			_status_text.text = ""

func _on_mission_completed() -> void:
	_status_text.text = "MISSION COMPLETE"
	_objective_text.text = "Perimeter secured. Return to command."

extends Control
class_name KylanMainMenu

const GAME_SCENE := "res://scenes/main.tscn"
const SETTINGS_PATH := "user://kylan_settings.cfg"
const GRAPHICS_PRESETS := ["Minimum", "Low", "Balanced", "High", "Cinematic"]

var _root_panel: PanelContainer
var _main_buttons: VBoxContainer
var _settings_panel: PanelContainer
var _credits_panel: PanelContainer
var _master_slider: HSlider
var _music_slider: HSlider
var _effects_slider: HSlider
var _sensitivity_slider: HSlider
var _subtitles_toggle: CheckButton
var _fullscreen_toggle: CheckButton
var _preset_select: OptionButton
var _status_label: Label
var _settings := {
	"master_volume": 0.85,
	"music_volume": 0.75,
	"effects_volume": 0.9,
	"mouse_sensitivity": 0.0025,
	"subtitles": true,
	"fullscreen": false,
	"graphics_preset": "Minimum"
}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_interface()
	load_settings()
	_apply_settings()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _build_interface() -> void:
	var background := ColorRect.new()
	background.name = "MenuBackdrop"
	background.color = Color(0.025, 0.045, 0.06, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.name = "MenuCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_panel = PanelContainer.new()
	_root_panel.name = "MainPanel"
	_root_panel.custom_minimum_size = Vector2(480, 560)
	_root_panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(_root_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_root_panel.add_child(column)
	var title := Label.new()
	title.text = "KYLAN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(0.88, 0.68, 0.36))
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "SHADOWS OF KIVALA"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", Color(0.78, 0.82, 0.82))
	column.add_child(subtitle)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 12
	column.add_child(spacer)
	_main_buttons = VBoxContainer.new()
	_main_buttons.name = "MainMenuButtons"
	_main_buttons.add_theme_constant_override("separation", 10)
	column.add_child(_main_buttons)
	_add_button(_main_buttons, "NewGameButton", "NEW GAME", _start_new_game)
	_add_button(_main_buttons, "ContinueButton", "CONTINUE", _continue_game)
	_add_button(_main_buttons, "SettingsButton", "SETTINGS", open_settings)
	_add_button(_main_buttons, "CreditsButton", "CREDITS", _show_credits)
	_add_button(_main_buttons, "ExitButton", "EXIT", _exit_game)
	_status_label = Label.new()
	_status_label.name = "MenuStatus"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.text = "A country on the edge. A story waiting to be told."
	column.add_child(_status_label)
	_settings_panel = _build_settings_panel()
	_settings_panel.name = "SettingsPanel"
	_settings_panel.visible = false
	add_child(_settings_panel)
	_settings_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_settings_panel.position = Vector2(-250, -290)
	_settings_panel.custom_minimum_size = Vector2(500, 580)
	_credits_panel = _build_credits_panel()
	_credits_panel.name = "CreditsPanel"
	_credits_panel.visible = false
	add_child(_credits_panel)
	_credits_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_credits_panel.position = Vector2(-250, -180)
	_credits_panel.custom_minimum_size = Vector2(500, 360)

func _build_settings_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var heading := Label.new()
	heading.text = "SETTINGS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	column.add_child(heading)
	_master_slider = _add_slider(column, "Master volume", 0.0, 1.0, 0.05)
	_music_slider = _add_slider(column, "Music volume", 0.0, 1.0, 0.05)
	_effects_slider = _add_slider(column, "Effects volume", 0.0, 1.0, 0.05)
	_sensitivity_slider = _add_slider(column, "Mouse sensitivity", 0.0005, 0.01, 0.0001)
	var preset_row := HBoxContainer.new()
	var preset_label := Label.new()
	preset_label.text = "Graphics preset"
	preset_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preset_row.add_child(preset_label)
	_preset_select = OptionButton.new()
	_preset_select.name = "GraphicsPreset"
	for preset in GRAPHICS_PRESETS:
		_preset_select.add_item(preset)
	preset_row.add_child(_preset_select)
	column.add_child(preset_row)
	_subtitles_toggle = CheckButton.new()
	_subtitles_toggle.text = "Subtitles"
	column.add_child(_subtitles_toggle)
	_fullscreen_toggle = CheckButton.new()
	_fullscreen_toggle.text = "Fullscreen"
	column.add_child(_fullscreen_toggle)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	var apply := _add_button(buttons, "ApplySettingsButton", "APPLY", _apply_settings_from_ui)
	apply.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back := _add_button(buttons, "BackSettingsButton", "BACK", _close_settings)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(buttons)
	return panel

func _build_credits_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	var column := VBoxContainer.new()
	panel.add_child(column)
	var heading := Label.new()
	heading.text = "CREDITS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	column.add_child(heading)
	var copy := Label.new()
	copy.text = "KYLAN: SHADOWS OF KIVALA\nAn original fictional world inspired by East African landscapes and communities.\n\nCreated by Melyqra Tech.\nBuilt with Godot Engine and Rust."
	copy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(copy)
	_add_button(column, "BackCreditsButton", "BACK", func(): _credits_panel.visible = false)
	return panel

func _add_slider(parent: VBoxContainer, title: String, minimum: float, maximum: float, step: float) -> HSlider:
	var group := VBoxContainer.new()
	var label := Label.new()
	label.text = title
	group.add_child(label)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.add_child(slider)
	parent.add_child(group)
	return slider

func _add_button(parent: Container, control_name: String, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = control_name
	button.text = caption
	button.custom_minimum_size = Vector2(260, 42)
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.06, 0.075, 0.97)
	style.border_color = Color(0.72, 0.49, 0.22, 0.95)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	return style

func open_settings() -> void:
	_settings_panel.visible = true
	_root_panel.visible = false
	_credits_panel.visible = false

func _close_settings() -> void:
	_settings_panel.visible = false
	_root_panel.visible = true

func _show_credits() -> void:
	_credits_panel.visible = true
	_root_panel.visible = false
	_settings_panel.visible = false

func get_graphics_preset_options() -> Array:
	return GRAPHICS_PRESETS.duplicate()

func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	for key in _settings:
		_settings[key] = config.get_value("settings", key, _settings[key])
	if is_instance_valid(_master_slider):
		_master_slider.value = float(_settings.master_volume)
		_music_slider.value = float(_settings.music_volume)
		_effects_slider.value = float(_settings.effects_volume)
		_sensitivity_slider.value = float(_settings.mouse_sensitivity)
		_subtitles_toggle.button_pressed = bool(_settings.subtitles)
		_fullscreen_toggle.button_pressed = bool(_settings.fullscreen)
		_preset_select.select(maxi(0, GRAPHICS_PRESETS.find(str(_settings.graphics_preset))))

func save_settings() -> bool:
	var config := ConfigFile.new()
	for key in _settings:
		config.set_value("settings", key, _settings[key])
	return config.save(SETTINGS_PATH) == OK

func _apply_settings_from_ui() -> void:
	_settings.master_volume = _master_slider.value
	_settings.music_volume = _music_slider.value
	_settings.effects_volume = _effects_slider.value
	_settings.mouse_sensitivity = _sensitivity_slider.value
	_settings.subtitles = _subtitles_toggle.button_pressed
	_settings.fullscreen = _fullscreen_toggle.button_pressed
	_settings.graphics_preset = GRAPHICS_PRESETS[_preset_select.selected]
	if save_settings():
		_apply_settings()
		_status_label.text = "SETTINGS SAVED"
	else:
		_status_label.text = "COULD NOT SAVE SETTINGS"

func _apply_settings() -> void:
	_apply_audio_bus("Master", float(_settings.master_volume))
	_apply_audio_bus("Music", float(_settings.music_volume))
	_apply_audio_bus("SFX", float(_settings.effects_volume))
	if bool(_settings.fullscreen):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var scale := 0.75
	var max_fps := 30
	match str(_settings.graphics_preset):
		"Low":
			scale = 0.85
			max_fps = 45
		"Balanced":
			scale = 1.0
			max_fps = 60
		"High":
			scale = 1.0
			max_fps = 60
		"Cinematic":
			scale = 1.0
			max_fps = 60
	if get_viewport() != null:
		get_viewport().scaling_3d_scale = scale
	Engine.max_fps = max_fps

func _apply_audio_bus(bus_name: String, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))

func _start_new_game() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)

func _continue_game() -> void:
	if not FileAccess.file_exists("user://kylan_savegame.json"):
		_status_label.text = "NO SAVE FOUND â€” START A NEW GAME"
		return
	get_tree().change_scene_to_file(GAME_SCENE)
	await get_tree().scene_changed
	var save_system := get_tree().current_scene.find_child("SaveSystem", true, false)
	if save_system == null or not bool(save_system.call("load_game")):
		_status_label.text = "SAVE COULD NOT BE LOADED"

func _exit_game() -> void:
	get_tree().quit()

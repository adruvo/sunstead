class_name SettingsScreen
extends Control
## Settings overlay used from the main menu and the pause menu. Every change applies at
## once; the file is written when the screen closes.

signal closed

const UI_SCALES: Array[float] = [0.8, 0.9, 1.0, 1.1, 1.25, 1.5]
const LANGUAGE_CODES: PackedStringArray = ["", "en", "sk"]
const LANGUAGE_NAMES: PackedStringArray = ["SETTINGS_LANGUAGE_SYSTEM", "English", "Slovenčina"]
const WINDOW_MODES: PackedStringArray = [
	"SETTINGS_WINDOW_WINDOWED", "SETTINGS_WINDOW_BORDERLESS", "SETTINGS_WINDOW_FULLSCREEN"
]
const QUALITIES: PackedStringArray = [
	"SETTINGS_QUALITY_LOW",
	"SETTINGS_QUALITY_DECK",
	"SETTINGS_QUALITY_HIGH",
	"SETTINGS_QUALITY_ULTRA"
]
const SHADOW_LEVELS: PackedStringArray = [
	"SETTINGS_LEVEL_LOW", "SETTINGS_LEVEL_MEDIUM", "SETTINGS_LEVEL_HIGH"
]

var _first_control: Control
var _controls: Dictionary[String, Control] = {}
var _bindings: BindingList
var _closing: bool = false

@onready var _content: MarginContainer = %Content
@onready var _rows: VBoxContainer = %Rows
@onready var _hints: HintBar = %Hints
@onready var _reset: Button = %Reset
@onready var _back: Button = %Back


func _ready() -> void:
	_build_rows()
	_back.pressed.connect(close)
	_reset.pressed.connect(_on_reset)
	_hints.set_hints(
		[&"ui_left", &"ui_accept", &"ui_cancel"], ["HINT_CHANGE", "HINT_SELECT", "HINT_BACK"]
	)
	Events.input_device_changed.connect(_on_device_changed)
	UiOverlay.focus(_first_control)
	Juice.fade_in(self, 0.16)
	Juice.slide_in(_content, Vector2(0.0, 40.0), 0.3)


func _unhandled_input(event: InputEvent) -> void:
	if _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		close()


func close() -> void:
	if _closing:
		return
	_closing = true
	Settings.save()
	UiOverlay.close(self)
	closed.emit()


func is_listening() -> bool:
	return _bindings.is_listening()


## The control of a row by its title key, for tests and focus.
func control_for(title: String) -> Control:
	return _controls.get(title)


func _build_rows() -> void:
	var data: SettingsData = Settings.data
	_section("SETTINGS_GRAPHICS")
	_first_control = _cycle("SETTINGS_QUALITY", QUALITIES, int(data.quality), _on_quality)
	_cycle("SETTINGS_WINDOW_MODE", WINDOW_MODES, int(data.window_mode), _on_window_mode)
	_switch("SETTINGS_VSYNC", data.vsync, Settings.set_vsync)
	_slider(
		"SETTINGS_RENDER_SCALE",
		data.render_scale,
		Vector2(SettingsData.RENDER_SCALE_MIN, SettingsData.RENDER_SCALE_MAX),
		Settings.set_render_scale
	)
	_cycle("SETTINGS_SHADOWS", SHADOW_LEVELS, data.shadow_quality, Settings.set_shadow_quality)
	_switch("SETTINGS_SSAO", data.ssao, Settings.set_ssao)
	_switch("SETTINGS_GLOW", data.glow, Settings.set_glow)

	_section("SETTINGS_AUDIO")
	_slider("SETTINGS_MASTER", data.master_volume, Vector2(0.0, 1.0), Settings.set_master_volume)
	_slider("SETTINGS_MUSIC", data.music_volume, Vector2(0.0, 1.0), Settings.set_music_volume)
	_slider("SETTINGS_SFX", data.sfx_volume, Vector2(0.0, 1.0), Settings.set_sfx_volume)
	_slider(
		"SETTINGS_AMBIENCE", data.ambience_volume, Vector2(0.0, 1.0), Settings.set_ambience_volume
	)

	_section("SETTINGS_INTERFACE")
	var language: int = maxi(LANGUAGE_CODES.find(data.language), 0)
	_cycle("SETTINGS_LANGUAGE", LANGUAGE_NAMES, language, _on_language)
	var scales: PackedStringArray = PackedStringArray()
	for scale_option: float in UI_SCALES:
		scales.append("%d%%" % roundi(scale_option * 100.0))
	_cycle("SETTINGS_UI_SCALE", scales, _nearest_scale(data.ui_scale), _on_ui_scale)
	_switch("SETTINGS_SHOW_NUMBERS", data.show_numbers, Settings.set_show_numbers)
	_switch("SETTINGS_COLOR_SAFE", data.color_safe_palette, Settings.set_color_safe_palette)
	_switch("SETTINGS_REDUCED_MOTION", data.reduced_motion, Settings.set_reduced_motion)
	_button("SETTINGS_HINTS", "SETTINGS_HINTS_RESET", _on_reset_hints)

	_section("SETTINGS_CONTROLS")
	_slider(
		"SETTINGS_CURSOR_SPEED",
		data.cursor_speed,
		Vector2(SettingsData.CURSOR_SPEED_MIN, SettingsData.CURSOR_SPEED_MAX),
		Settings.set_cursor_speed
	)
	_switch("SETTINGS_INVERT_ORBIT", data.invert_orbit, Settings.set_invert_orbit)
	_bindings = BindingList.new()
	_rows.add_child(_bindings)
	_button("", "SETTINGS_RESET_CONTROLS", _on_reset_controls)


func _section(title: String) -> void:
	var label: Label = Label.new()
	label.theme_type_variation = &"SectionLabel"
	label.text = title
	label.uppercase = true
	var holder: MarginContainer = MarginContainer.new()
	holder.add_theme_constant_override("margin_top", 22 if _rows.get_child_count() > 0 else 0)
	holder.add_theme_constant_override("margin_left", 8)
	holder.add_child(label)
	_rows.add_child(holder)


func _row(title: String, control: Control) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"RowPanel"
	var box: HBoxContainer = HBoxContainer.new()
	box.custom_minimum_size = Vector2(0.0, 60.0)
	panel.add_child(box)
	var label: Label = Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(control)
	_rows.add_child(panel)


## A slider over limits.x..limits.y that shows its value as a percent.
func _slider(title: String, value: float, limits: Vector2, setter: Callable) -> HSlider:
	var holder: HBoxContainer = HBoxContainer.new()
	holder.add_theme_constant_override("separation", 20)
	var slider: HSlider = HSlider.new()
	slider.min_value = limits.x
	slider.max_value = limits.y
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(380.0, 44.0)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(slider)
	var shown: Label = Label.new()
	shown.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	shown.custom_minimum_size = Vector2(96.0, 0.0)
	shown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shown.size_flags_vertical = Control.SIZE_FILL
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shown.text = _percent(value)
	holder.add_child(shown)
	slider.value_changed.connect(_on_slider_changed.bind(shown, setter))
	_row(title, holder)
	_controls[title] = slider
	return slider


func _on_slider_changed(value: float, shown: Label, setter: Callable) -> void:
	shown.text = _percent(value)
	setter.call(value)
	Audio.play_ui(&"ui_hover")


func _switch(title: String, value: bool, setter: Callable) -> CheckButton:
	var toggle: CheckButton = CheckButton.new()
	toggle.button_pressed = value
	toggle.toggled.connect(setter)
	_row(title, toggle)
	_controls[title] = toggle
	return toggle


func _cycle(
	title: String, options: PackedStringArray, current: int, handler: Callable
) -> OptionCycle:
	var cycle: OptionCycle = OptionCycle.new()
	cycle.set_options(options, current)
	cycle.selected.connect(handler)
	_row(title, cycle)
	_controls[title] = cycle
	return cycle


func _button(title: String, text: String, handler: Callable) -> Button:
	var button: Button = Button.new()
	button.theme_type_variation = &"SmallButton"
	button.text = text
	button.pressed.connect(handler)
	_row(title, button)
	_controls[text] = button
	return button


func _on_quality(index: int) -> void:
	Settings.set_quality(index as SettingsData.Quality)
	var data: SettingsData = Settings.data
	var scale_slider: HSlider = _controls["SETTINGS_RENDER_SCALE"]
	scale_slider.set_value_no_signal(data.render_scale)
	var shown: Label = scale_slider.get_parent().get_child(1)
	shown.text = _percent(data.render_scale)
	var shadows: OptionCycle = _controls["SETTINGS_SHADOWS"]
	shadows.set_options(SHADOW_LEVELS, data.shadow_quality)
	var ssao: CheckButton = _controls["SETTINGS_SSAO"]
	ssao.set_pressed_no_signal(data.ssao)
	var glow: CheckButton = _controls["SETTINGS_GLOW"]
	glow.set_pressed_no_signal(data.glow)


func _on_window_mode(index: int) -> void:
	Settings.set_window_mode(index as SettingsData.WindowMode)


func _on_ui_scale(index: int) -> void:
	Settings.set_ui_scale(UI_SCALES[index])


func _on_language(index: int) -> void:
	Settings.set_language(LANGUAGE_CODES[index])
	_bindings.refresh()


func _on_device_changed(_device: int) -> void:
	_bindings.refresh()


func _on_reset_hints() -> void:
	Settings.reset_hints()
	Events.toast_requested.emit("TOAST_HINTS_RESET")


func _on_reset_controls() -> void:
	Settings.reset_bindings()
	_bindings.refresh()
	Events.toast_requested.emit("TOAST_CONTROLS_RESET")


func _on_reset() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"SETTINGS_RESET_TITLE", "SETTINGS_RESET_TEXT", "SETTINGS_RESET_CONFIRM"
	)
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(_on_reset_answer)


func _on_reset_answer(confirmed: bool) -> void:
	if not confirmed:
		return
	Settings.reset_to_defaults()
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_controls.clear()
	_build_rows()
	UiOverlay.focus(_first_control)
	Events.toast_requested.emit("TOAST_SETTINGS_RESET")


static func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


static func _nearest_scale(value: float) -> int:
	var best: int = 0
	for index: int in UI_SCALES.size():
		if absf(UI_SCALES[index] - value) < absf(UI_SCALES[best] - value):
			best = index
	return best

class_name BindingList
extends VBoxContainer
## Rows of rebindable actions, one keyboard and one gamepad binding each. Pressing a button
## waits for the next key, or the next pad button, stick push or trigger pull; Escape
## cancels.

const BUTTON_SIZE: Vector2 = Vector2(230.0, 52.0)
const MODIFIER_KEYS: Array[Key] = [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]
## How far a stick or trigger must move to count as the new binding.
const AXIS_PUSH: float = 0.6

var _buttons: Dictionary[StringName, Array] = {}
var _listening_action: StringName = &""
var _listening_device: int = InputGlyphs.Device.KEYBOARD


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_header()
	for action: StringName in Settings.REMAPPABLE_ACTIONS:
		_row(action)
	refresh()


func _input(event: InputEvent) -> void:
	if _listening_action == &"" or not event.is_pressed() or event.is_echo():
		return
	var is_key: bool = event is InputEventKey
	var is_axis: bool = (
		event is InputEventJoypadMotion
		and absf((event as InputEventJoypadMotion).axis_value) >= AXIS_PUSH
	)
	var is_pad: bool = event is InputEventJoypadButton or is_axis
	if not (is_key or is_pad):
		return
	get_viewport().set_input_as_handled()
	if is_key and MODIFIER_KEYS.has((event as InputEventKey).physical_keycode):
		return
	var action: StringName = _listening_action
	if is_key and event.is_action(&"ui_cancel"):
		_listening_action = &""
		refresh()
		return
	if is_pad != (_listening_device == InputGlyphs.Device.GAMEPAD):
		Audio.play_ui(&"ui_error")
		return
	_listening_action = &""
	Settings.rebind(action, clean_event(event))
	Audio.play_ui(&"ui_confirm")
	refresh()


func is_listening() -> bool:
	return _listening_action != &""


## First focusable button, for focus wiring by the screen.
func first_button() -> Button:
	var first: Array = _buttons[Settings.REMAPPABLE_ACTIONS[0]]
	return first[0]


func refresh() -> void:
	for action: StringName in _buttons:
		var pair: Array = _buttons[action]
		for device: int in [InputGlyphs.Device.KEYBOARD, InputGlyphs.Device.GAMEPAD]:
			var button: Button = pair[device]
			if action == _listening_action and device == _listening_device:
				var waiting: String = (
					"SETTINGS_PRESS_KEY" if device == 0 else "SETTINGS_PRESS_BUTTON"
				)
				button.text = tr(waiting)
				continue
			var glyph: String = InputGlyphs.action_text(action, device)
			button.text = glyph if not glyph.is_empty() else "-"


func _header() -> void:
	var box: HBoxContainer = HBoxContainer.new()
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	for title: String in ["SETTINGS_KEYBOARD", "SETTINGS_GAMEPAD"]:
		var label: Label = Label.new()
		label.theme_type_variation = &"DimLabel"
		label.text = title
		label.custom_minimum_size = Vector2(BUTTON_SIZE.x, 0.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(label)
	var holder: MarginContainer = MarginContainer.new()
	holder.add_theme_constant_override("margin_right", 20)
	holder.add_child(box)
	add_child(holder)


func _row(action: StringName) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"RowPanel"
	var box: HBoxContainer = HBoxContainer.new()
	box.custom_minimum_size = Vector2(0.0, 60.0)
	panel.add_child(box)
	var label: Label = Label.new()
	label.text = "ACTION_" + String(action).to_upper()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(label)
	var pair: Array = []
	for device: int in [InputGlyphs.Device.KEYBOARD, InputGlyphs.Device.GAMEPAD]:
		var button: Button = Button.new()
		button.name = "%s_%s" % [action, "key" if device == 0 else "pad"]
		button.theme_type_variation = &"SmallButton"
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.custom_minimum_size = BUTTON_SIZE
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(_on_pressed.bind(action, device))
		box.add_child(button)
		pair.append(button)
	_buttons[action] = pair
	add_child(panel)


func _on_pressed(action: StringName, device: int) -> void:
	_listening_action = action
	_listening_device = device
	refresh()


## Copy with only what identifies the binding (key, modifiers or pad button), so the saved
## file stays small and stable.
static func clean_event(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var source: InputEventKey = event
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = source.physical_keycode
		if key.physical_keycode == KEY_NONE:
			key.keycode = source.keycode
		key.ctrl_pressed = source.ctrl_pressed
		key.shift_pressed = source.shift_pressed
		key.alt_pressed = source.alt_pressed
		return key
	if event is InputEventJoypadButton:
		var pad_source: InputEventJoypadButton = event
		var pad: InputEventJoypadButton = InputEventJoypadButton.new()
		pad.button_index = pad_source.button_index
		return pad
	if event is InputEventJoypadMotion:
		var axis_source: InputEventJoypadMotion = event
		var axis: InputEventJoypadMotion = InputEventJoypadMotion.new()
		axis.axis = axis_source.axis
		axis.axis_value = signf(axis_source.axis_value)
		return axis
	return event

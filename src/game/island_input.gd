class_name IslandInput
extends Node
## Turns raw input into the island's intents. Mouse, keys and pad all end up here; the
## island scene only listens to the signals.

signal pointer_moved(screen: Vector2)
signal cursor_stepped(direction: Vector2i)
signal place_requested
signal rotate_requested(step: int)
signal card_requested(step: int)
signal hour_requested(step: int)
signal day_requested
signal undo_requested
signal orbit_requested(step: int)
signal zoom_requested(amount: float)
signal pan_requested(screen: Vector2)
signal pause_requested

const FIRST_REPEAT: float = 0.26
const REPEAT: float = 0.085
const PAN_SPEED: float = 14.0
const PAD_ZOOM_SPEED: float = 0.9
const WHEEL_ZOOM: float = 0.07
const DRAG_ORBIT_PIXELS: float = 110.0
const CURSOR_ACTIONS: Dictionary[StringName, Vector2i] = {
	&"cursor_up": Vector2i(0, -1),
	&"cursor_down": Vector2i(0, 1),
	&"cursor_left": Vector2i(-1, 0),
	&"cursor_right": Vector2i(1, 0),
}

var enabled: bool = true
var cursor_speed: float = 1.0
var _held: Vector2i = Vector2i.ZERO
var _repeat_left: float = 0.0
var _drag_orbit: float = 0.0
var _hour_repeat: float = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		_handled()
		pause_requested.emit()
		return
	if not enabled:
		return
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		_mouse_motion(motion)
		return
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if _mouse_button(button):
			_handled()
			return
	var intents: Dictionary[StringName, Callable] = {
		&"place": place_requested.emit,
		&"rotate": rotate_requested.emit.bind(1),
		&"next_card": card_requested.emit.bind(1),
		&"prev_card": card_requested.emit.bind(-1),
		&"timelapse": day_requested.emit,
		&"undo": undo_requested.emit,
		&"orbit_left": orbit_requested.emit.bind(-1),
		&"orbit_right": orbit_requested.emit.bind(1),
	}
	for action: StringName in intents:
		if event.is_action_pressed(action, false, true):
			_handled()
			intents[action].call()
			return
	if event is not InputEventKey:
		return
	if event.is_action_pressed(&"hour_back", true, true):
		_handled()
		hour_requested.emit(-1)
	elif event.is_action_pressed(&"hour_forward", true, true):
		_handled()
		hour_requested.emit(1)


func _process(delta: float) -> void:
	if not enabled:
		_held = Vector2i.ZERO
		return
	var pan: Vector2 = Input.get_vector(&"pan_left", &"pan_right", &"pan_down", &"pan_up")
	if pan != Vector2.ZERO:
		pan_requested.emit(pan * PAN_SPEED * delta)
	var zoom: float = Input.get_axis(&"zoom_in", &"zoom_out")
	if absf(zoom) > 0.05:
		zoom_requested.emit(zoom * PAD_ZOOM_SPEED * delta)
	_step_cursor(delta)
	_pad_hour(delta)


func _step_cursor(delta: float) -> void:
	var held: Vector2i = Vector2i.ZERO
	for action: StringName in CURSOR_ACTIONS:
		if Input.is_action_pressed(action):
			held += CURSOR_ACTIONS[action]
	if held == Vector2i.ZERO:
		_held = held
		return
	if held != _held:
		_held = held
		_repeat_left = FIRST_REPEAT / cursor_speed
		cursor_stepped.emit(held)
		return
	_repeat_left -= delta
	if _repeat_left <= 0.0:
		_repeat_left = REPEAT / cursor_speed
		cursor_stepped.emit(held)


## Triggers are axes: holding one keeps moving the hour (keys repeat on their own).
func _pad_hour(delta: float) -> void:
	var direction: float = Input.get_axis(&"hour_back", &"hour_forward")
	if absf(direction) < 0.5 or not _from_pad():
		_hour_repeat = 0.0
		return
	_hour_repeat -= delta
	if _hour_repeat <= 0.0:
		_hour_repeat = 0.18
		hour_requested.emit(1 if direction > 0.0 else -1)


func _from_pad() -> bool:
	return InputHints.device == InputGlyphs.Device.GAMEPAD


func _mouse_motion(motion: InputEventMouseMotion) -> void:
	if motion.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_drag_orbit += motion.relative.x
		if absf(_drag_orbit) > DRAG_ORBIT_PIXELS:
			orbit_requested.emit(1 if _drag_orbit > 0.0 else -1)
			_drag_orbit = 0.0
		return
	if motion.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		pan_requested.emit(Vector2(-motion.relative.x, motion.relative.y) * 0.03)
		return
	pointer_moved.emit(motion.position)


func _mouse_button(button: InputEventMouseButton) -> bool:
	if not button.pressed:
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_drag_orbit = 0.0
		return false
	match button.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if button.shift_pressed:
				rotate_requested.emit(-1)
			else:
				zoom_requested.emit(-WHEEL_ZOOM)
			return true
		MOUSE_BUTTON_WHEEL_DOWN:
			if button.shift_pressed:
				rotate_requested.emit(1)
			else:
				zoom_requested.emit(WHEEL_ZOOM)
			return true
	return false


func _handled() -> void:
	get_viewport().set_input_as_handled()

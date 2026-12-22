class_name InputBuffer
extends RefCounted
## Keeps the key and pad button presses made while a screen cannot take them yet (a scene
## fading out, an island still loading), so they reach the next screen instead of being
## lost. Mouse buttons are not kept: a click belongs to the spot it was made on.

## More presses than this during one change are not intent but mashing.
const LIMIT: int = 4

var _events: Array[InputEvent] = []
## Keys and buttons whose press is kept: their release is kept too, other releases not.
var _down: Array[String] = []
var _presses: int = 0


## Keeps the event when it is a key or pad button press (or the release of a kept press).
## Returns true when the event belongs to the buffer and the caller should swallow it.
func capture(event: InputEvent) -> bool:
	var id: String = _id_of(event)
	if id.is_empty():
		return event is InputEventMouseButton
	if event.is_echo():
		return true
	if event.is_pressed():
		if _presses < LIMIT:
			_presses += 1
			_events.append(event)
			_down.append(id)
		return true
	if id in _down:
		_down.erase(id)
		_events.append(event)
	return true


## The kept events in the order they came, and an empty buffer.
func take() -> Array[InputEvent]:
	var kept: Array[InputEvent] = _events.duplicate()
	clear()
	return kept


func clear() -> void:
	_events.clear()
	_down.clear()
	_presses = 0


func size() -> int:
	return _events.size()


## A name for the key or button of an event, "" for events that are not kept.
static func _id_of(event: InputEvent) -> String:
	if event is InputEventKey:
		var key: InputEventKey = event
		return "key_%d" % (key.physical_keycode if key.physical_keycode != 0 else key.keycode)
	if event is InputEventJoypadButton:
		var button: InputEventJoypadButton = event
		return "pad_%d_%d" % [button.device, button.button_index]
	return ""

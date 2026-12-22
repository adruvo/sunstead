extends Node
## Changes scenes with a fade and hosts the global overlay (fade, toasts).
## Knows scene paths, nothing about game rules.
## Keys and pad buttons pressed while a scene fades out or the next one is still getting
## ready are kept (InputBuffer) and handed to the next screen as soon as it can take
## them: a screen that needs time after it opens says so with accepts_input().

signal scene_changed(path: String)

const MAIN_MENU: String = "res://src/ui/main_menu/main_menu.tscn"
const GAME: String = "res://src/game/island.tscn"
const FINALE: String = "res://src/ui/finale/finale.tscn"
const FADE_SECONDS: float = 0.22
const OVERLAY_LAYER: int = 100
## A screen that never says it is ready gets the input after this long anyway.
const READY_LIMIT_SECONDS: float = 15.0

var is_transitioning: bool = false

var _holding: bool = false
var _buffer: InputBuffer = InputBuffer.new()
var _fade_tween: Tween

var _layer: CanvasLayer
var _fade: ColorRect
var _toast: Toast


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = OVERLAY_LAYER
	add_child(_layer)
	_toast = Toast.new()
	_layer.add_child(_toast)
	_fade = ColorRect.new()
	_fade.color = Palette.BACKGROUND_DEEP
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_layer.add_child(_fade)
	Events.toast_requested.connect(_toast.show_message)
	DevTools.attach_if_requested(self)


func go_to_menu() -> void:
	go_to(MAIN_MENU)


func go_to_game() -> void:
	go_to(GAME)


func go_to_finale() -> void:
	go_to(FINALE)


## Fades out, swaps the scene, fades in. Calls made while fading out are ignored; a call
## made while the new scene fades in (a kept press) starts the next change at once.
func go_to(path: String) -> void:
	if is_transitioning:
		return
	is_transitioning = true
	_hold_input()
	await _fade_to(1.0)
	get_tree().paused = false
	var error: Error = get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("Cannot open scene %s: %s" % [path, error_string(error)])
	await get_tree().scene_changed
	is_transitioning = false
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_release_when_ready.call_deferred()
	_fade_to(0.0)
	scene_changed.emit(path)


## True while presses are being kept for the next screen.
func is_holding_input() -> bool:
	return _holding


## Runs before any screen sees the event (no screen uses _input for its controls), so a
## kept or swallowed event never reaches the old screen's buttons or the island.
func _input(event: InputEvent) -> void:
	if _holding and _buffer.capture(event):
		get_viewport().set_input_as_handled()


func _hold_input() -> void:
	_holding = true
	_buffer.clear()
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP


## Waits until the new screen can take input, then gives it the kept presses, one per
## frame so every press and release is seen as its own event.
func _release_when_ready() -> void:
	var waited: float = 0.0
	while not _scene_accepts_input():
		if waited > READY_LIMIT_SECONDS:
			push_error("The screen did not get ready for input in %d s" % READY_LIMIT_SECONDS)
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	_holding = false
	for event: InputEvent in _buffer.take():
		Input.parse_input_event(event)
		await get_tree().process_frame


func _scene_accepts_input() -> bool:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return false
	if scene.has_method(&"accepts_input"):
		var answer: Variant = scene.call(&"accepts_input")
		return answer is bool and answer == true
	return true


## Text of the toast on screen, "" when none is shown.
func toast_text() -> String:
	return _toast.current_text()


func quit_game() -> void:
	Settings.save()
	Save.save_game()
	Platform.backend.shutdown()
	get_tree().quit()


func _fade_to(alpha: float) -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var seconds: float = FADE_SECONDS * (0.5 if Juice.reduced_motion else 1.0)
	seconds *= absf(alpha - _fade.modulate.a)
	_fade_tween.tween_property(_fade, "modulate:a", alpha, maxf(seconds, 0.01))
	await _fade_tween.finished

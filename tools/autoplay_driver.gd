class_name AutoplayDriver
extends RefCounted
## Real input for tools/autoplay.gd: keys, pad buttons, mouse moves and clicks go through
## Input.parse_input_event exactly like a player's, plus screenshots and checks.

const OUT_DIR: String = "res://out/autoplay"

var failed: bool = false
var shots: int = 0
var _tree: SceneTree
var _suffix: String


func _init(tree: SceneTree, suffix: String) -> void:
	_tree = tree
	_suffix = suffix
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	FileAccess.open("res://out/.gdignore", FileAccess.WRITE).close()


func wait(seconds: float) -> void:
	await _tree.create_timer(seconds, true, false, true).timeout


## Waits until a condition holds, at most a number of seconds, checking every frame.
func until(condition: Callable, seconds: float = 20.0) -> void:
	var waited: float = 0.0
	while condition.call() != true and waited < seconds:
		await _tree.process_frame
		waited += _tree.root.get_process_delta_time()


## Press and release on separate frames, then give the game a moment to react. Each wait
## is at least one frame, so slow renderers (CI) spend two frames per key, not three.
## A tap: press and release queued in the same frame, like click() and for the same
## reason (a focus change between them drops the press of a focused button). Every tapped
## action in the game is read from events, so a one-frame tap reaches it.
func key(keycode: Key, shift: bool = false, ctrl: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.shift_pressed = shift
		event.ctrl_pressed = ctrl
		event.pressed = pressed
		Input.parse_input_event(event)
	await wait(0.2)


## Holds keys down together for a while (panning).
func hold(keys: Array[Key], seconds: float) -> void:
	for pressed: bool in [true, false]:
		for keycode: Key in keys:
			var event: InputEventKey = InputEventKey.new()
			event.keycode = keycode
			event.physical_keycode = keycode
			event.pressed = pressed
			Input.parse_input_event(event)
		if pressed:
			await wait(seconds)
	await wait(0.05)


## A pad press held for a few frames: the pad cursor polls its d-pad actions, so a
## one-frame tap would not move it.
func pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait(0.05 if pressed else 0.15)


## screen is in viewport pixels (what Camera3D.unproject_position gives); events want
## window pixels, which differ when the window is not the base size.
func mouse_to(screen: Vector2) -> void:
	var window: Vector2 = _tree.root.get_final_transform() * screen
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = window
	event.global_position = window
	Input.parse_input_event(event)
	await wait(0.05)


## Press and release in the same frame. A window that loses focus between the two (another
## program opening a window on a busy machine) drops the button's mouse focus, and Godot
## then never emits pressed: that lost the "Set sail" click of the 1920x1080 endless run.
## Both events queued together reach the button in order, whatever the window does.
func click(screen: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await mouse_to(screen)
	var window: Vector2 = _tree.root.get_final_transform() * screen
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.position = window
		event.global_position = window
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
	await wait(0.2)


func shot(label: String) -> String:
	await RenderingServer.frame_post_draw
	var image: Image = _tree.root.get_viewport().get_texture().get_image()
	shots += 1
	var file: String = "%s/%s_%02d_%s.png" % [OUT_DIR, _suffix, shots, label]
	var error: Error = image.save_png(ProjectSettings.globalize_path(file))
	if error != OK:
		fail("cannot save %s" % file)
	print("AUTOPLAY shot %s at %.1f s" % [label, Time.get_ticks_msec() / 1000.0])
	return file


## Saves frames into out/autoplay/<name>/ every interval for a number of frames.
func frames(name: String, count: int, interval: float) -> void:
	var folder: String = "%s/%s_%s" % [OUT_DIR, _suffix, name]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for index: int in count:
		await RenderingServer.frame_post_draw
		var image: Image = _tree.root.get_viewport().get_texture().get_image()
		image.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		image.save_png(ProjectSettings.globalize_path("%s/%03d.png" % [folder, index]))
		await wait(interval)


func scene_named(scene_name: String) -> Node:
	var scene: Node = _tree.current_scene
	if scene == null or scene.name != scene_name:
		fail("expected scene %s, got %s" % [scene_name, scene.name if scene else "null"])
		return null
	return scene


func expect(condition: bool, message: String) -> void:
	if not condition:
		fail(message)


func fail(message: String) -> void:
	failed = true
	printerr("AUTOPLAY FAIL: %s" % message)

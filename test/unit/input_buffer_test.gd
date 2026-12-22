extends GdUnitTestSuite
## InputBuffer: presses made while a screen changes are kept for the next screen.


func _key(code: Key, pressed: bool, echo: bool = false) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	return event


func _pad(button: JoyButton, pressed: bool) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	return event


func test_presses_and_their_releases_are_kept_in_order() -> void:
	var buffer: InputBuffer = InputBuffer.new()
	assert_bool(buffer.capture(_key(KEY_ENTER, true))).is_true()
	assert_bool(buffer.capture(_pad(JOY_BUTTON_A, true))).is_true()
	assert_bool(buffer.capture(_key(KEY_ENTER, false))).is_true()
	assert_bool(buffer.capture(_pad(JOY_BUTTON_A, false))).is_true()
	var kept: Array[InputEvent] = buffer.take()
	assert_int(kept.size()).is_equal(4)
	assert_bool(kept[0] is InputEventKey and kept[0].is_pressed()).is_true()
	assert_bool(kept[1] is InputEventJoypadButton).is_true()
	assert_bool(kept[2].is_pressed()).is_false()
	assert_int(buffer.size()).is_equal(0)


func test_a_release_without_its_press_and_echoes_are_swallowed_not_kept() -> void:
	var buffer: InputBuffer = InputBuffer.new()
	assert_bool(buffer.capture(_key(KEY_ENTER, false))).is_true()
	assert_bool(buffer.capture(_key(KEY_A, true, true))).is_true()
	assert_int(buffer.size()).is_equal(0)


func test_mouse_buttons_are_swallowed_and_motion_passes() -> void:
	var buffer: InputBuffer = InputBuffer.new()
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_bool(buffer.capture(click)).is_true()
	assert_bool(buffer.capture(InputEventMouseMotion.new())).is_false()
	assert_int(buffer.size()).is_equal(0)


func test_mashing_is_capped() -> void:
	var buffer: InputBuffer = InputBuffer.new()
	for index: int in InputBuffer.LIMIT + 5:
		buffer.capture(_key(KEY_SPACE, true))
		buffer.capture(_key(KEY_SPACE, false))
	assert_int(buffer.size()).is_equal(InputBuffer.LIMIT * 2)
	var presses: int = 0
	for event: InputEvent in buffer.take():
		if event.is_pressed():
			presses += 1
	assert_int(presses).is_equal(InputBuffer.LIMIT)

extends IsolatedSuite

var _path: String


func before_test() -> void:
	super()
	_path = create_temp_dir("settings_data").path_join("settings.cfg")
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	return event


func test_defaults() -> void:
	var data: SettingsData = SettingsData.new()
	assert_float(data.master_volume).is_equal(1.0)
	assert_bool(data.vsync).is_true()
	assert_float(data.ui_scale).is_equal(1.0)
	assert_str(data.language).is_equal("")
	assert_bool(data.reduced_motion).is_false()
	assert_bool(data.color_safe_palette).is_false()
	assert_int(data.window_mode).is_equal(SettingsData.WindowMode.WINDOWED)
	assert_float(data.ambience_volume).is_equal(0.8)
	assert_int(data.quality).is_equal(SettingsData.Quality.HIGH)
	assert_float(data.render_scale).is_equal(1.0)
	assert_int(data.shadow_quality).is_equal(2)
	assert_bool(data.ssao).is_true()
	assert_bool(data.glow).is_true()
	assert_float(data.cursor_speed).is_equal(1.0)
	assert_bool(data.invert_orbit).is_false()
	assert_bool(data.show_numbers).is_true()


func test_default_quality_suits_the_machine() -> void:
	assert_int(SettingsData.default_quality(true)).is_equal(SettingsData.Quality.DECK)
	assert_int(SettingsData.default_quality(false)).is_equal(SettingsData.Quality.HIGH)
	assert_int(SettingsData.default_window_mode(true)).is_equal(
		SettingsData.WindowMode.BORDERLESS_FULLSCREEN
	)
	assert_int(SettingsData.default_window_mode(false)).is_equal(SettingsData.WindowMode.WINDOWED)


func test_quality_presets_set_their_values() -> void:
	var data: SettingsData = SettingsData.new()
	data.apply_quality_preset(SettingsData.Quality.LOW)
	assert_int(data.quality).is_equal(SettingsData.Quality.LOW)
	assert_float(data.render_scale).is_equal(0.75)
	assert_int(data.shadow_quality).is_equal(0)
	assert_bool(data.ssao).is_false()
	assert_bool(data.glow).is_false()
	data.apply_quality_preset(SettingsData.Quality.DECK)
	assert_float(data.render_scale).is_equal(0.85)
	assert_int(data.shadow_quality).is_equal(1)
	assert_bool(data.ssao).is_false()
	assert_bool(data.glow).is_true()
	data.apply_quality_preset(SettingsData.Quality.ULTRA)
	assert_int(data.quality).is_equal(SettingsData.Quality.ULTRA)
	assert_float(data.render_scale).is_equal(1.0)
	assert_int(data.shadow_quality).is_equal(2)
	assert_bool(data.ssao).is_true()
	for preset: int in SettingsData.Quality.values():
		assert_bool(SettingsData.PRESETS.has(preset)).is_true()


func test_missing_keys_keep_the_values_already_set() -> void:
	var data: SettingsData = SettingsData.new()
	data.apply_quality_preset(SettingsData.Quality.DECK)
	data.read_config(ConfigFile.new())
	assert_int(data.quality).is_equal(SettingsData.Quality.DECK)
	assert_float(data.render_scale).is_equal(0.85)
	assert_bool(data.ssao).is_false()


func test_missing_file_keeps_defaults() -> void:
	var data: SettingsData = SettingsData.new()
	assert_int(data.load_from(_path)).is_not_equal(OK)
	assert_float(data.music_volume).is_equal(0.8)


func test_round_trip_of_every_value() -> void:
	var data: SettingsData = SettingsData.new()
	data.master_volume = 0.35
	data.music_volume = 0.1
	data.sfx_volume = 0.55
	data.window_mode = SettingsData.WindowMode.BORDERLESS_FULLSCREEN
	data.vsync = false
	data.ui_scale = 1.25
	data.language = "sk"
	data.reduced_motion = true
	data.color_safe_palette = true
	data.ambience_volume = 0.3
	data.quality = SettingsData.Quality.ULTRA
	data.render_scale = 0.6
	data.shadow_quality = 1
	data.ssao = false
	data.glow = false
	data.cursor_speed = 1.7
	data.invert_orbit = true
	data.show_numbers = false
	assert_int(data.save_to(_path)).is_equal(OK)
	var loaded: SettingsData = SettingsData.new()
	assert_int(loaded.load_from(_path)).is_equal(OK)
	assert_float(loaded.master_volume).is_equal_approx(0.35, 0.0001)
	assert_float(loaded.music_volume).is_equal_approx(0.1, 0.0001)
	assert_float(loaded.sfx_volume).is_equal_approx(0.55, 0.0001)
	assert_int(loaded.window_mode).is_equal(SettingsData.WindowMode.BORDERLESS_FULLSCREEN)
	assert_bool(loaded.vsync).is_false()
	assert_float(loaded.ui_scale).is_equal_approx(1.25, 0.0001)
	assert_str(loaded.language).is_equal("sk")
	assert_bool(loaded.reduced_motion).is_true()
	assert_bool(loaded.color_safe_palette).is_true()
	assert_float(loaded.ambience_volume).is_equal_approx(0.3, 0.0001)
	assert_int(loaded.quality).is_equal(SettingsData.Quality.ULTRA)
	assert_float(loaded.render_scale).is_equal_approx(0.6, 0.0001)
	assert_int(loaded.shadow_quality).is_equal(1)
	assert_bool(loaded.ssao).is_false()
	assert_bool(loaded.glow).is_false()
	assert_float(loaded.cursor_speed).is_equal_approx(1.7, 0.0001)
	assert_bool(loaded.invert_orbit).is_true()
	assert_bool(loaded.show_numbers).is_false()


func test_input_bindings_are_saved_as_events() -> void:
	var data: SettingsData = SettingsData.new()
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	data.set_binding("place", [_key(KEY_K), pad])
	data.save_to(_path)
	var loaded: SettingsData = SettingsData.new()
	loaded.load_from(_path)
	assert_bool(loaded.input_bindings.has("place")).is_true()
	var events: Array = loaded.input_bindings["place"]
	assert_int(events.size()).is_equal(2)
	var key: InputEventKey = events[0]
	var button: InputEventJoypadButton = events[1]
	assert_int(key.physical_keycode).is_equal(KEY_K)
	assert_int(button.button_index).is_equal(JOY_BUTTON_Y)
	loaded.clear_bindings()
	assert_dict(loaded.input_bindings).is_empty()


func test_bad_values_are_clamped_or_replaced() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "master", 7.0)
	config.set_value("audio", "music", -3)
	config.set_value("audio", "sfx", "loud")
	config.set_value("video", "window_mode", 42)
	config.set_value("video", "vsync", "yes")
	config.set_value("video", "ui_scale", 99.0)
	config.set_value("game", "language", 5)
	config.set_value("game", "reduced_motion", NAN)
	config.set_value("audio", "ambience", 4.0)
	config.set_value("video", "quality", -2)
	config.set_value("video", "render_scale", 0.1)
	config.set_value("video", "shadow_quality", 9)
	config.set_value("video", "ssao", 1)
	config.set_value("game", "cursor_speed", 50.0)
	config.set_value("game", "invert_orbit", "no")
	config.set_value("game", "show_numbers", [])
	config.set_value("input", "cursor_up", "not events")
	config.set_value("input", "cursor_down", [1, 2])
	var data: SettingsData = SettingsData.new()
	data.read_config(config)
	assert_float(data.master_volume).is_equal(1.0)
	assert_float(data.music_volume).is_equal(0.0)
	assert_float(data.sfx_volume).is_equal(1.0)
	assert_int(data.window_mode).is_equal(SettingsData.WindowMode.EXCLUSIVE_FULLSCREEN)
	assert_bool(data.vsync).is_true()
	assert_float(data.ui_scale).is_equal(SettingsData.UI_SCALE_MAX)
	assert_str(data.language).is_equal("")
	assert_bool(data.reduced_motion).is_false()
	assert_dict(data.input_bindings).is_empty()
	assert_float(data.ambience_volume).is_equal(1.0)
	assert_int(data.quality).is_equal(SettingsData.Quality.LOW)
	assert_float(data.render_scale).is_equal(SettingsData.RENDER_SCALE_MIN)
	assert_int(data.shadow_quality).is_equal(SettingsData.SHADOW_QUALITY_MAX)
	assert_bool(data.ssao).is_true()
	assert_float(data.cursor_speed).is_equal(SettingsData.CURSOR_SPEED_MAX)
	assert_bool(data.invert_orbit).is_false()
	assert_bool(data.show_numbers).is_true()


func test_garbage_file_keeps_defaults() -> void:
	var file: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("this is [not a config = = file")
	file.close()
	var data: SettingsData = SettingsData.new()
	data.load_from(_path)
	assert_float(data.master_volume).is_equal(1.0)


func test_reset_restores_defaults() -> void:
	var data: SettingsData = SettingsData.new()
	data.master_volume = 0.2
	data.language = "sk"
	data.apply_quality_preset(SettingsData.Quality.LOW)
	data.show_numbers = false
	data.set_binding("pause", [_key(KEY_P)])
	data.reset()
	assert_int(data.quality).is_equal(SettingsData.Quality.HIGH)
	assert_bool(data.ssao).is_true()
	assert_bool(data.show_numbers).is_true()
	assert_float(data.master_volume).is_equal(1.0)
	assert_str(data.language).is_equal("")
	assert_dict(data.input_bindings).is_empty()


func test_resolve_language() -> void:
	var supported: PackedStringArray = PackedStringArray(["en", "sk"])
	var data: SettingsData = SettingsData.new()
	assert_str(data.resolve_language("sk_SK", supported)).is_equal("sk")
	assert_str(data.resolve_language("de_DE", supported)).is_equal("en")
	data.language = "sk"
	assert_str(data.resolve_language("en_US", supported)).is_equal("sk")
	data.language = "xx"
	assert_str(data.resolve_language("en_US", supported)).is_equal("en")
	assert_str(data.resolve_language("en_US", PackedStringArray())).is_equal("en")

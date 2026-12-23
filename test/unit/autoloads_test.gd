extends IsolatedSuite
## The autoloads are thin, these tests prove they push values into the engine.

var _dir: String
var _device_changes: Array[int] = []
var _toasts: Array[String] = []


func before() -> void:
	_dir = create_temp_dir("autoloads")


func before_test() -> void:
	super()
	_device_changes = []
	_toasts = []
	var settings_path: String = _dir.path_join("settings.cfg")
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	Settings.use_path(settings_path)
	SaveStore.new(_dir.path_join("save.json")).delete_all()
	Save.use_path(_dir.path_join("save.json"))


func after() -> void:
	Settings.use_path(_dir.path_join("unused.cfg"))
	Settings.set_language("en")
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func _on_device(device: int) -> void:
	_device_changes.append(device)


func _on_toast(text: String) -> void:
	_toasts.append(text)


func _bus_db(bus: StringName) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))


func test_audio_bus_layout() -> void:
	for bus: StringName in [&"Master", &"Music", &"SFX", &"UI", &"Ambience"]:
		assert_int(AudioServer.get_bus_index(bus)).is_greater_equal(0)
	assert_str(String(AudioServer.get_bus_send(AudioServer.get_bus_index(&"UI")))).is_equal(
		"Master"
	)


func test_volume_settings_reach_the_buses() -> void:
	Settings.set_master_volume(0.5)
	Settings.set_music_volume(0.25)
	Settings.set_sfx_volume(0.0)
	Settings.set_ambience_volume(0.5)
	assert_float(_bus_db(&"Ambience")).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_float(_bus_db(&"Master")).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_float(_bus_db(&"Music")).is_equal_approx(linear_to_db(0.25), 0.01)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX"))).is_true()
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"UI"))).is_true()
	Settings.set_sfx_volume(1.0)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX"))).is_false()
	Settings.set_master_volume(9.0)
	assert_float(Settings.data.master_volume).is_equal(1.0)


func test_simple_settings_apply() -> void:
	Settings.set_ui_scale(1.25)
	assert_float(get_tree().root.content_scale_factor).is_equal_approx(1.25, 0.001)
	Settings.set_ui_scale(1.0)
	Settings.set_reduced_motion(true)
	assert_bool(Juice.reduced_motion).is_true()
	Settings.set_reduced_motion(false)
	Settings.set_color_safe_palette(true)
	assert_bool(Palette.color_safe).is_true()
	Settings.set_color_safe_palette(false)
	Settings.set_vsync(false)
	assert_bool(Settings.data.vsync).is_false()
	Settings.set_window_mode(SettingsData.WindowMode.WINDOWED)
	assert_int(Settings.data.window_mode).is_equal(SettingsData.WindowMode.WINDOWED)


func test_world_settings_are_stored_clamped_and_announced() -> void:
	var keys: Array[StringName] = []
	var record: Callable = func(key: StringName) -> void: keys.append(key)
	Events.setting_changed.connect(record)
	Settings.set_quality(SettingsData.Quality.LOW)
	assert_float(Settings.data.render_scale).is_equal(0.75)
	Settings.set_render_scale(3.0)
	assert_float(Settings.data.render_scale).is_equal(SettingsData.RENDER_SCALE_MAX)
	Settings.set_shadow_quality(-4)
	assert_int(Settings.data.shadow_quality).is_equal(0)
	Settings.set_ssao(true)
	Settings.set_glow(true)
	Settings.set_cursor_speed(0.1)
	assert_float(Settings.data.cursor_speed).is_equal(SettingsData.CURSOR_SPEED_MIN)
	Settings.set_invert_orbit(true)
	Settings.set_show_numbers(false)
	Events.setting_changed.disconnect(record)
	(
		assert_array(keys)
		. is_equal(
			[
				&"quality",
				&"render_scale",
				&"shadow_quality",
				&"ssao",
				&"glow",
				&"cursor_speed",
				&"invert_orbit",
				&"show_numbers",
			]
		)
	)
	assert_bool(Settings.data.ssao and Settings.data.glow and Settings.data.invert_orbit).is_true()
	assert_bool(Settings.data.show_numbers).is_false()


func test_reset_hints_clears_seen_hints_and_saves() -> void:
	Progress.mark_hint(Save.data, "pack_choice")
	Settings.reset_hints()
	assert_bool(Progress.hint_seen(Save.data, "pack_choice")).is_false()
	Save.load_game()
	assert_bool(Progress.hint_seen(Save.data, "pack_choice")).is_false()


func test_every_remappable_action_exists() -> void:
	for action: StringName in Settings.REMAPPABLE_ACTIONS:
		assert_bool(InputMap.has_action(action)).override_failure_message(String(action)).is_true()
		assert_bool(InputMap.action_get_events(action).is_empty()).is_false()


func test_language_setting_changes_locale() -> void:
	Settings.set_language("sk")
	assert_str(TranslationServer.get_locale()).is_equal("sk")
	assert_str(Settings.current_language()).is_equal("sk")
	Settings.set_language("en")
	assert_str(tr("MENU_QUIT")).is_equal("Quit")


func test_settings_persist_and_are_applied_on_load() -> void:
	Settings.set_master_volume(0.4)
	Settings.set_language("sk")
	assert_int(Settings.save()).is_equal(OK)
	Settings.use_path(_dir.path_join("other.cfg"))
	assert_float(Settings.data.master_volume).is_equal(1.0)
	Settings.use_path(_dir.path_join("settings.cfg"))
	assert_float(Settings.data.master_volume).is_equal_approx(0.4, 0.001)
	assert_float(_bus_db(&"Master")).is_equal_approx(linear_to_db(0.4), 0.01)
	assert_str(TranslationServer.get_locale()).is_equal("sk")


## A stick push or trigger pull becomes a clean axis binding with its direction.
func test_binding_list_keeps_an_axis_with_its_direction() -> void:
	var push: InputEventJoypadMotion = InputEventJoypadMotion.new()
	push.axis = JOY_AXIS_TRIGGER_LEFT
	push.axis_value = 0.83
	var clean: InputEventJoypadMotion = BindingList.clean_event(push) as InputEventJoypadMotion
	assert_object(clean).is_not_null()
	assert_int(clean.axis).is_equal(JOY_AXIS_TRIGGER_LEFT)
	assert_float(clean.axis_value).is_equal(1.0)


func test_rebind_replaces_only_the_same_device_kind() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_K
	Settings.rebind(&"rotate", key)
	assert_str(InputGlyphs.action_text(&"rotate", InputGlyphs.Device.KEYBOARD)).is_equal("K")
	assert_str(InputGlyphs.action_text(&"rotate", InputGlyphs.Device.GAMEPAD)).is_equal("X")
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	Settings.rebind(&"rotate", pad)
	assert_str(InputGlyphs.action_text(&"rotate", InputGlyphs.Device.GAMEPAD)).is_equal("Y")
	assert_str(InputGlyphs.action_text(&"rotate", InputGlyphs.Device.KEYBOARD)).is_equal("K")
	Settings.rebind(&"no_such_action", key)


func test_bindings_survive_save_and_reset_restores_defaults() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_P
	Settings.rebind(&"pause", key)
	Settings.save()
	Settings.use_path(_dir.path_join("other.cfg"))
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.KEYBOARD)).is_equal("Escape")
	Settings.use_path(_dir.path_join("settings.cfg"))
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.KEYBOARD)).is_equal("P")
	Settings.reset_bindings()
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.KEYBOARD)).is_equal("Escape")
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.GAMEPAD)).is_equal("Start")


func test_reset_to_defaults() -> void:
	Settings.set_master_volume(0.1)
	Settings.set_reduced_motion(true)
	Settings.reset_to_defaults()
	assert_float(Settings.data.master_volume).is_equal(1.0)
	assert_bool(Juice.reduced_motion).is_false()
	assert_float(_bus_db(&"Master")).is_equal_approx(0.0, 0.01)


func _best() -> int:
	var island: Dictionary = Progress.island(Save.data, "emberhollow")
	return island["best"]


func test_save_autoload_round_trip() -> void:
	assert_int(_best()).is_equal(0)
	Progress.record_run(Save.data, "emberhollow", 33, 1)
	assert_int(Save.save_game()).is_equal(OK)
	Save.data = {}
	Save.load_game()
	assert_int(_best()).is_equal(33)


func test_save_autoload_reports_recovery_with_a_toast() -> void:
	Events.toast_requested.connect(_on_toast)
	DirAccess.copy_absolute("res://test/fixtures/saves/corrupt.json", _dir.path_join("save.json"))
	Save.load_game()
	await get_tree().process_frame
	await get_tree().process_frame
	Events.toast_requested.disconnect(_on_toast)
	assert_array(_toasts).contains(["TOAST_SAVE_RESET"])
	assert_int(_best()).is_equal(0)


func test_every_sound_file_loads() -> void:
	for sound: StringName in Audio.SOUNDS + Audio.MUSIC + Audio.AMBIENCE:
		assert_bool(Audio.has_sound(sound)).override_failure_message(String(sound)).is_true()
	assert_bool(Audio.has_sound(&"no_such_sound")).is_false()


func test_audio_plays_without_errors() -> void:
	Audio.play_ui(&"ui_click")
	Audio.play_sfx(&"place_stone", 0.1, -3.0)
	Audio.quiet_ui(0.01)
	Audio.play_ui(&"ui_hover")
	Audio.play_score(-5)
	Audio.play_score(4)
	Audio.play_score(99)
	Audio.play_music(&"music_menu")
	Audio.play_music(&"music_menu")
	assert_str(String(Audio.current_music())).is_equal("music_menu")
	Audio.play_music(&"music_island")
	assert_str(String(Audio.current_music())).is_equal("music_island")
	Audio.stop_music()
	assert_str(String(Audio.current_music())).is_equal("")


func test_loops_are_set_to_loop() -> void:
	for loop: StringName in Audio.MUSIC + Audio.AMBIENCE:
		var path: String = Audio.FOLDER + String(loop) + ".ogg"
		var stream: AudioStreamOggVorbis = load(path)
		assert_bool(stream.loop).override_failure_message(String(loop)).is_true()


func test_ambience_levels_are_clamped() -> void:
	var levels: Dictionary[StringName, float] = {&"amb_sea": 3.0, &"amb_birds": -1.0}
	Audio.set_ambience(levels)
	assert_float(Audio.ambience_level(&"amb_sea")).is_equal(1.0)
	assert_float(Audio.ambience_level(&"amb_birds")).is_equal(0.0)
	var quiet: Dictionary[StringName, float] = {&"amb_sea": 0.0}
	Audio.set_ambience(quiet)
	assert_float(Audio.ambience_level(&"amb_sea")).is_equal(0.0)
	assert_float(Audio.ambience_level(&"unknown")).is_equal(0.0)


func test_buttons_get_ui_sounds_automatically() -> void:
	var button: Button = auto_free(Button.new())
	add_child(button)
	assert_bool(button.pressed.is_connected(Audio.play_ui)).is_true()


func test_input_hints_follow_last_device() -> void:
	Events.input_device_changed.connect(_on_device)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)
	assert_str(InputHints.glyph(&"ui_accept")).is_equal("A")
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	assert_str(InputHints.glyph(&"ui_accept")).is_equal("Enter")
	Events.input_device_changed.disconnect(_on_device)
	assert_array(_device_changes).is_equal(
		[InputGlyphs.Device.GAMEPAD, InputGlyphs.Device.KEYBOARD]
	)


func test_scene_router_knows_existing_scenes() -> void:
	assert_bool(ResourceLoader.exists(SceneRouter.MAIN_MENU)).is_true()
	assert_bool(ResourceLoader.exists(SceneRouter.GAME)).is_true()
	assert_bool(SceneRouter.is_transitioning).is_false()
	assert_str(str(ProjectSettings.get_setting("application/run/main_scene"))).is_equal(
		SceneRouter.MAIN_MENU
	)


func test_toast_shows_message_from_event_bus() -> void:
	Events.toast_requested.emit("TOAST_NEW_BEST")
	assert_str(SceneRouter.toast_text()).is_equal("TOAST_NEW_BEST")

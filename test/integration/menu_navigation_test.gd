extends IsolatedSuite
## Walks the real main menu scene with simulated keyboard and gamepad input.

const MENU: String = "res://src/ui/main_menu/main_menu.tscn"

var _dir: String


func before() -> void:
	_dir = create_temp_dir("menu_navigation")


func before_test() -> void:
	super()
	var settings_path: String = _dir.path_join("settings.cfg")
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	Settings.use_path(settings_path)
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(_dir.path_join("save.json"))
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func after() -> void:
	Settings.set_reduced_motion(false)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func _focused() -> String:
	var owner_control: Control = get_viewport().gui_get_focus_owner()
	return String(owner_control.name) if owner_control != null else ""


func _key(runner: GdUnitSceneRunner, key: Key) -> void:
	runner.simulate_key_pressed(key)
	await runner.await_input_processed()
	await runner.simulate_frames(2)


func _pad(runner: GdUnitSceneRunner, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await runner.await_input_processed()
	await runner.simulate_frames(2)


func test_play_is_focused_first() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	assert_str(_focused()).is_equal("Play")


func test_keyboard_moves_focus_down_and_up() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Endless")
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Settings")
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Quit")
	await _key(runner, KEY_UP)
	assert_str(_focused()).is_equal("Settings")


func test_gamepad_moves_focus_and_switches_hints() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var hints: HintBar = runner.find_child("Hints")
	assert_array(Array(hints.shown_glyphs())).is_equal(["Enter", "Escape"])
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	assert_str(_focused()).is_equal("Endless")
	assert_array(Array(hints.shown_glyphs())).is_equal(["A", "B"])
	await _key(runner, KEY_UP)
	assert_array(Array(hints.shown_glyphs())).is_equal(["Enter", "Escape"])


func test_enter_opens_settings_and_escape_returns_focus() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	var screen: SettingsScreen = runner.find_child("SettingsScreen")
	assert_object(screen).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_instanceof(OptionCycle)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("SettingsScreen", true, false)).is_null()
	assert_str(_focused()).is_equal("Settings")


func test_gamepad_a_opens_settings_and_b_closes_it() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	await _pad(runner, JOY_BUTTON_A)
	assert_object(runner.find_child("SettingsScreen")).is_not_null()
	await _pad(runner, JOY_BUTTON_B)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("SettingsScreen", true, false)).is_null()


## Opens the settings screen with the menu's Settings button and focuses one row.
func _open_settings(runner: GdUnitSceneRunner, row: String) -> SettingsScreen:
	var button: Button = runner.find_child("Settings")
	button.pressed.emit()
	await runner.simulate_frames(3)
	var screen: SettingsScreen = runner.find_child("SettingsScreen")
	if not row.is_empty():
		screen.control_for(row).grab_focus()
	return screen


func test_settings_slider_changes_volume_with_keyboard() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _open_settings(runner, "SETTINGS_MASTER")
	await _key(runner, KEY_LEFT)
	await _key(runner, KEY_LEFT)
	assert_float(Settings.data.master_volume).is_equal_approx(0.9, 0.001)
	await _key(runner, KEY_ESCAPE)
	var saved: SettingsData = SettingsData.new()
	saved.load_from(_dir.path_join("settings.cfg"))
	assert_float(saved.master_volume).is_equal_approx(0.9, 0.001)


func test_settings_focus_cannot_escape_to_the_menu_below() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var screen: SettingsScreen = await _open_settings(runner, "")
	for step: int in 70:
		await _key(runner, KEY_DOWN)
		var focused: Control = get_viewport().gui_get_focus_owner()
		assert_bool(focused != null and screen.is_ancestor_of(focused)).is_true()


func test_quality_preset_updates_the_graphics_rows() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var screen: SettingsScreen = await _open_settings(runner, "SETTINGS_QUALITY")
	var quality: OptionCycle = screen.control_for("SETTINGS_QUALITY")
	assert_str(quality.current_text()).is_equal("SETTINGS_QUALITY_HIGH")
	await _key(runner, KEY_LEFT)
	await _key(runner, KEY_LEFT)
	assert_int(Settings.data.quality).is_equal(SettingsData.Quality.LOW)
	var ssao: CheckButton = screen.control_for("SETTINGS_SSAO")
	assert_bool(ssao.button_pressed).is_false()
	var render: HSlider = screen.control_for("SETTINGS_RENDER_SCALE")
	assert_float(render.value).is_equal_approx(0.75, 0.001)
	await _key(runner, KEY_RIGHT)
	await _key(runner, KEY_RIGHT)
	assert_bool(ssao.button_pressed).is_true()


func test_language_cycle_switches_texts_live() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var screen: SettingsScreen = await _open_settings(runner, "SETTINGS_LANGUAGE")
	var cycle: OptionCycle = screen.control_for("SETTINGS_LANGUAGE")
	assert_str(cycle.current_text()).is_equal("English")
	await _key(runner, KEY_RIGHT)
	assert_str(cycle.current_text()).is_equal("Slovenčina")
	assert_str(TranslationServer.get_locale()).is_equal("sk")
	assert_str(tr("MENU_PLAY")).is_equal("Hrať")
	await _key(runner, KEY_LEFT)
	assert_str(TranslationServer.get_locale()).is_equal("en")


func test_reset_hints_button_clears_seen_hints() -> void:
	Progress.mark_hint(Save.data, "pack_choice")
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _open_settings(runner, "SETTINGS_HINTS_RESET")
	await _key(runner, KEY_ENTER)
	assert_bool(Progress.hint_seen(Save.data, "pack_choice")).is_false()
	assert_str(SceneRouter.toast_text()).is_equal("TOAST_HINTS_RESET")


func test_rebinding_a_key_from_the_settings_screen() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var screen: SettingsScreen = await _open_settings(runner, "")
	var button: Button = screen.find_child("rotate_key", true, false)
	button.grab_focus()
	assert_str(button.text).is_equal("R")
	await _key(runner, KEY_ENTER)
	assert_bool(screen.is_listening()).is_true()
	await _key(runner, KEY_I)
	assert_bool(screen.is_listening()).is_false()
	assert_str(button.text).is_equal("I")
	assert_str(InputGlyphs.action_text(&"rotate", InputGlyphs.Device.KEYBOARD)).is_equal("I")
	assert_str(InputGlyphs.action_text(&"rotate", InputGlyphs.Device.GAMEPAD)).is_equal("X")
	await _key(runner, KEY_ENTER)
	await _key(runner, KEY_ESCAPE)
	assert_bool(screen.is_listening()).is_false()
	assert_str(button.text).is_equal("I")
	Settings.reset_bindings()


func test_rebinding_keeps_the_mouse_button_of_place() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_F
	Settings.rebind(&"place", key)
	var has_mouse: bool = false
	for event: InputEvent in InputMap.action_get_events(&"place"):
		has_mouse = has_mouse or event is InputEventMouseButton
	assert_bool(has_mouse).is_true()
	assert_str(InputGlyphs.action_text(&"place", InputGlyphs.Device.KEYBOARD)).is_equal("F")
	Settings.reset_bindings()


func test_escape_asks_before_quitting_and_cancel_is_default() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_ESCAPE)
	var dialog: ConfirmDialog = runner.find_child("ConfirmDialog")
	assert_object(dialog).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(dialog.cancel_button())
	await _key(runner, KEY_RIGHT)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(dialog.confirm_button())
	await _key(runner, KEY_LEFT)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("ConfirmDialog", true, false)).is_null()
	assert_str(_focused()).is_equal("Play")


func test_best_score_is_shown_from_save() -> void:
	Save.data = SaveMigrations.defaults()
	Progress.unlock(Save.data, "emberhollow")
	Progress.set_last_island(Save.data, "emberhollow")
	Progress.record_run(Save.data, "emberhollow", 12, 0)
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var label: Label = runner.find_child("BestScore")
	assert_str(label.text).is_equal("Emberhollow: best 12, 0 of 3 suns")
	Save.data = SaveMigrations.defaults()


## Play opens the season map on the last island; arrows walk the route, a closed island
## does not start, Escape goes back to Play.
func test_play_opens_the_island_map() -> void:
	Save.data = SaveMigrations.defaults()
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(2)
	var screen: IslandSelect = runner.find_child("IslandSelect", true, false)
	assert_object(screen).is_not_null()
	assert_str(_focused()).is_equal("Marker_firstlight_skerry")
	assert_str(String(screen.shown_island().id)).is_equal("firstlight_skerry")
	assert_bool(screen.play_button.disabled).is_false()
	await _key(runner, KEY_RIGHT)
	assert_str(_focused()).is_equal("Marker_willow_holm")
	assert_bool(screen.play_button.disabled).is_true()
	var chosen: Array[StringName] = []
	screen.island_chosen.connect(func(id: StringName) -> void: chosen.append(id))
	await _key(runner, KEY_ENTER)
	assert_array(chosen).is_empty()
	await _key(runner, KEY_LEFT)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("IslandSelect", true, false)).is_null()
	assert_str(_focused()).is_equal("Play")


## Endless and daily: the screen opens over the menu with today's island focused, the
## board shows the local rows, the season choice changes the island, Escape goes back.
func test_endless_screen_opens_and_closes() -> void:
	Save.data = SaveMigrations.defaults()
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	var screen: EndlessScreen = runner.find_child("EndlessScreen", true, false)
	assert_object(screen).is_not_null()
	assert_str(_focused()).is_equal("PlayDaily")
	assert_object(screen.daily).is_instanceof(DailyCard)
	assert_object(screen.endless).is_instanceof(EndlessCard)
	assert_str(screen.daily.play_button.text).is_equal("DAILY_PLAY")
	assert_bool(screen.daily.tabs[DailyBoard.View.TOP].button_pressed).is_true()
	var spring: StringName = screen.endless.island_id()
	screen.endless.season_buttons[Seasons.Season.WINTER].pressed.emit()
	assert_str(String(screen.endless.island_id())).starts_with("endless_winter_")
	assert_str(String(spring)).starts_with("endless_spring_")
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("EndlessScreen", true, false)).is_null()
	assert_str(_focused()).is_equal("Endless")


## A counted daily try cannot be played again the same day.
func test_a_counted_daily_try_is_done_for_the_day() -> void:
	Save.data = SaveMigrations.defaults()
	Progress.record_daily(Save.data, DailyBoard.today(), 222)
	Progress.mark_daily_sent(Save.data, DailyBoard.today())
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var button: Button = runner.find_child("Endless")
	button.pressed.emit()
	await runner.simulate_frames(3)
	var screen: EndlessScreen = runner.find_child("EndlessScreen", true, false)
	assert_bool(screen.daily.play_button.disabled).is_true()
	assert_str(screen.daily.play_button.text).is_equal("DAILY_DONE")
	assert_str(_focused()).is_equal("PlayEndless")
	Save.data = SaveMigrations.defaults()

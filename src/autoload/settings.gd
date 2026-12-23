extends Node
## Loads, applies and saves player settings. Values live in SettingsData; this node only
## pushes them into the engine. Applied once at boot, then on every change.

const DEFAULT_PATH: String = "user://settings.cfg"
const BUS_MASTER: StringName = &"Master"
const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"
const BUS_UI: StringName = &"UI"
const BUS_AMBIENCE: StringName = &"Ambience"
## Actions the player may rebind. ui_* actions stay fixed so menus always work.
const REMAPPABLE_ACTIONS: Array[StringName] = [
	&"place",
	&"rotate",
	&"next_card",
	&"prev_card",
	&"hour_back",
	&"hour_forward",
	&"timelapse",
	&"undo",
	&"orbit_left",
	&"orbit_right",
	&"zoom_in",
	&"zoom_out",
	&"pan_up",
	&"pan_down",
	&"pan_left",
	&"pan_right",
	&"cursor_up",
	&"cursor_down",
	&"cursor_left",
	&"cursor_right",
	&"pause",
]

var data: SettingsData = SettingsData.new()

var _path: String = DEFAULT_PATH
var _default_bindings: Dictionary[StringName, Array] = {}


func _ready() -> void:
	for action: StringName in REMAPPABLE_ACTIONS:
		if InputMap.has_action(action):
			_default_bindings[action] = InputMap.action_get_events(action)
	_load()
	apply_all()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


## Switches the settings file (tests use a throwaway path) and reloads from it.
func use_path(file_path: String) -> void:
	_path = file_path
	_load()
	apply_all()


func save() -> Error:
	return data.save_to(_path)


func reset_to_defaults() -> void:
	_reset_data()
	apply_all()
	save()


## True on a Steam Deck (Steam sets SteamDeck=1 there).
static func is_steam_deck() -> bool:
	return OS.get_environment("SteamDeck") == "1"


func apply_all() -> void:
	apply_audio()
	_apply_window()
	_apply_ui_scale()
	_apply_language()
	_apply_bindings()
	Juice.reduced_motion = data.reduced_motion
	Palette.color_safe = data.color_safe_palette
	Events.setting_changed.emit(&"")


func set_master_volume(value: float) -> void:
	data.master_volume = clampf(value, 0.0, 1.0)
	apply_audio()
	_changed(&"master_volume")


func set_music_volume(value: float) -> void:
	data.music_volume = clampf(value, 0.0, 1.0)
	apply_audio()
	_changed(&"music_volume")


func set_sfx_volume(value: float) -> void:
	data.sfx_volume = clampf(value, 0.0, 1.0)
	apply_audio()
	_changed(&"sfx_volume")


func set_ambience_volume(value: float) -> void:
	data.ambience_volume = clampf(value, 0.0, 1.0)
	apply_audio()
	_changed(&"ambience_volume")


## Sets a quality preset with its graphics values. The world applies them.
func set_quality(preset: SettingsData.Quality) -> void:
	data.apply_quality_preset(preset)
	_changed(&"quality")


func set_render_scale(value: float) -> void:
	data.render_scale = clampf(value, SettingsData.RENDER_SCALE_MIN, SettingsData.RENDER_SCALE_MAX)
	_changed(&"render_scale")


func set_shadow_quality(level: int) -> void:
	data.shadow_quality = clampi(level, 0, SettingsData.SHADOW_QUALITY_MAX)
	_changed(&"shadow_quality")


func set_ssao(enabled: bool) -> void:
	data.ssao = enabled
	_changed(&"ssao")


func set_glow(enabled: bool) -> void:
	data.glow = enabled
	_changed(&"glow")


func set_cursor_speed(value: float) -> void:
	data.cursor_speed = clampf(value, SettingsData.CURSOR_SPEED_MIN, SettingsData.CURSOR_SPEED_MAX)
	_changed(&"cursor_speed")


func set_invert_orbit(enabled: bool) -> void:
	data.invert_orbit = enabled
	_changed(&"invert_orbit")


func set_show_numbers(enabled: bool) -> void:
	data.show_numbers = enabled
	_changed(&"show_numbers")


## Shows every onboarding hint again and stores that at once.
func reset_hints() -> void:
	Progress.reset_hints(Save.data)
	Save.save_game()
	_changed(&"hints")


func set_window_mode(mode: SettingsData.WindowMode) -> void:
	data.window_mode = mode
	_apply_window()
	_changed(&"window_mode")


func set_vsync(enabled: bool) -> void:
	data.vsync = enabled
	_apply_window()
	_changed(&"vsync")


func set_ui_scale(value: float) -> void:
	data.ui_scale = clampf(value, SettingsData.UI_SCALE_MIN, SettingsData.UI_SCALE_MAX)
	_apply_ui_scale()
	_changed(&"ui_scale")


func set_language(locale: String) -> void:
	data.language = locale
	_apply_language()
	_changed(&"language")


func set_reduced_motion(enabled: bool) -> void:
	data.reduced_motion = enabled
	Juice.reduced_motion = enabled
	_changed(&"reduced_motion")


func set_color_safe_palette(enabled: bool) -> void:
	data.color_safe_palette = enabled
	Palette.color_safe = enabled
	_changed(&"color_safe_palette")


## Language in use right now ("en", "sk").
func current_language() -> String:
	return data.resolve_language(OS.get_locale(), GameConfig.SUPPORTED_LOCALES)


## Replaces the bindings of one kind (keys or gamepad) for an action. Bindings of the
## other kind and mouse buttons stay.
func rebind(action: StringName, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		push_warning("Cannot rebind unknown action %s" % action)
		return
	var replace_pad: bool = _is_pad(event)
	var events: Array[InputEvent] = []
	for existing: InputEvent in InputMap.action_get_events(action):
		var same_kind: bool = _is_pad(existing) if replace_pad else existing is InputEventKey
		if not same_kind:
			events.append(existing)
	events.append(event)
	data.set_binding(action, events)
	_apply_bindings()
	_changed(&"input_bindings")


func reset_bindings() -> void:
	data.clear_bindings()
	_apply_bindings()
	_changed(&"input_bindings")


## Pushes the volumes into the buses. Audio calls it again once it has made its buses.
func apply_audio() -> void:
	_set_bus(BUS_MASTER, data.master_volume)
	_set_bus(BUS_MUSIC, data.music_volume)
	_set_bus(BUS_SFX, data.sfx_volume)
	_set_bus(BUS_UI, data.sfx_volume)
	_set_bus(BUS_AMBIENCE, data.ambience_volume)


func _changed(key: StringName) -> void:
	Events.setting_changed.emit(key)


## Fresh defaults, with the quality preset and window that suit this machine.
func _reset_data() -> void:
	data.reset()
	data.apply_quality_preset(SettingsData.default_quality(is_steam_deck()))
	data.window_mode = SettingsData.default_window_mode(is_steam_deck())


## Loads the file over fresh defaults. A missing file keeps the defaults; any other read
## error is logged and also keeps them.
func _load() -> void:
	_reset_data()
	var error: Error = data.load_from(_path)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("Settings not read from %s: %s" % [_path, error_string(error)])


func _set_bus(bus: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.001)))


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _window_is_embedded():
		return
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED
	match data.window_mode:
		SettingsData.WindowMode.BORDERLESS_FULLSCREEN:
			mode = DisplayServer.WINDOW_MODE_FULLSCREEN
		SettingsData.WindowMode.EXCLUSIVE_FULLSCREEN:
			mode = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	var current: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var is_full: bool = (
		current == DisplayServer.WINDOW_MODE_FULLSCREEN
		or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
	# Leave maximized / user sized windows alone when the setting says windowed.
	if mode != current and (mode != DisplayServer.WINDOW_MODE_WINDOWED or is_full):
		DisplayServer.window_set_mode(mode)
	var vsync: DisplayServer.VSyncMode = (
		DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED
	)
	if DisplayServer.window_get_vsync_mode() != vsync:
		DisplayServer.window_set_vsync_mode(vsync)


func _window_is_embedded() -> bool:
	return Engine.is_embedded_in_editor()


func _apply_ui_scale() -> void:
	get_tree().root.content_scale_factor = data.ui_scale


func _apply_language() -> void:
	TranslationServer.set_locale(current_language())


func _apply_bindings() -> void:
	for action: StringName in _default_bindings:
		var events: Array = _default_bindings[action]
		var key: String = String(action)
		if data.input_bindings.has(key):
			events = data.input_bindings[key]
		InputMap.action_erase_events(action)
		for item: Variant in events:
			if item is InputEvent:
				var event: InputEvent = item
				InputMap.action_add_event(action, event)


static func _is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion

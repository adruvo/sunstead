class_name SettingsData
extends RefCounted
## Player settings as plain values, stored in a ConfigFile. No engine side effects here:
## the Settings autoload applies them.

enum WindowMode { WINDOWED, BORDERLESS_FULLSCREEN, EXCLUSIVE_FULLSCREEN }
## ULTRA renders like HIGH plus the world's extra effects (the world reads quality).
enum Quality { LOW, DECK, HIGH, ULTRA }

const SECTION_AUDIO: String = "audio"
const SECTION_VIDEO: String = "video"
const SECTION_GAME: String = "game"
const SECTION_INPUT: String = "input"
const UI_SCALE_MIN: float = 0.8
const UI_SCALE_MAX: float = 1.5
const RENDER_SCALE_MIN: float = 0.5
const RENDER_SCALE_MAX: float = 1.0
const SHADOW_QUALITY_MAX: int = 2
const CURSOR_SPEED_MIN: float = 0.5
const CURSOR_SPEED_MAX: float = 2.0
## Per preset: render scale, shadow quality (0 low, 1 medium, 2 high), SSAO, glow.
const PRESETS: Dictionary[Quality, Array] = {
	Quality.LOW: [0.75, 0, false, false],
	Quality.DECK: [0.85, 1, false, true],
	Quality.HIGH: [1.0, 2, true, true],
	Quality.ULTRA: [1.0, 2, true, true],
}

var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 1.0
var ambience_volume: float = 0.8
var quality: Quality = Quality.HIGH
var render_scale: float = 1.0
var shadow_quality: int = 2
var ssao: bool = true
var glow: bool = true
var window_mode: WindowMode = WindowMode.WINDOWED
var vsync: bool = true
var ui_scale: float = 1.0
## Empty means follow the system language.
var language: String = ""
var reduced_motion: bool = false
var color_safe_palette: bool = false
var cursor_speed: float = 1.0
var invert_orbit: bool = false
## Show the score change as a number next to the preview.
var show_numbers: bool = true
## Action name to Array[InputEvent]. Only actions the player changed are stored.
var input_bindings: Dictionary[String, Array] = {}


func reset() -> void:
	var fresh: SettingsData = SettingsData.new()
	master_volume = fresh.master_volume
	music_volume = fresh.music_volume
	sfx_volume = fresh.sfx_volume
	ambience_volume = fresh.ambience_volume
	quality = fresh.quality
	render_scale = fresh.render_scale
	shadow_quality = fresh.shadow_quality
	ssao = fresh.ssao
	glow = fresh.glow
	window_mode = fresh.window_mode
	vsync = fresh.vsync
	ui_scale = fresh.ui_scale
	language = fresh.language
	reduced_motion = fresh.reduced_motion
	color_safe_palette = fresh.color_safe_palette
	cursor_speed = fresh.cursor_speed
	invert_orbit = fresh.invert_orbit
	show_numbers = fresh.show_numbers
	input_bindings = {}


## The preset a fresh install starts with.
static func default_quality(is_deck: bool) -> Quality:
	return Quality.DECK if is_deck else Quality.HIGH


## The window a fresh install starts in: full screen at the native 1280x800 on a Steam Deck.
static func default_window_mode(is_deck: bool) -> WindowMode:
	return WindowMode.BORDERLESS_FULLSCREEN if is_deck else WindowMode.WINDOWED


## Sets the quality and the graphics values that belong to it.
func apply_quality_preset(preset: Quality) -> void:
	quality = preset
	var values: Array = PRESETS[preset]
	render_scale = values[0]
	shadow_quality = values[1]
	ssao = values[2]
	glow = values[3]


## Loads from a file. Missing file or missing keys keep defaults; bad values are clamped.
func load_from(file_path: String) -> Error:
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(file_path)
	if error != OK:
		return error
	read_config(config)
	return OK


func save_to(file_path: String) -> Error:
	DirAccess.make_dir_recursive_absolute(file_path.get_base_dir())
	return to_config().save(file_path)


func read_config(config: ConfigFile) -> void:
	master_volume = _unit(config.get_value(SECTION_AUDIO, "master", master_volume), master_volume)
	music_volume = _unit(config.get_value(SECTION_AUDIO, "music", music_volume), music_volume)
	sfx_volume = _unit(config.get_value(SECTION_AUDIO, "sfx", sfx_volume), sfx_volume)
	var ambience: Variant = config.get_value(SECTION_AUDIO, "ambience", ambience_volume)
	ambience_volume = _unit(ambience, ambience_volume)
	var level: int = _int(config.get_value(SECTION_VIDEO, "quality", quality), quality)
	quality = clampi(level, 0, Quality.size() - 1) as Quality
	var render: float = _float(
		config.get_value(SECTION_VIDEO, "render_scale", render_scale), render_scale
	)
	render_scale = clampf(render, RENDER_SCALE_MIN, RENDER_SCALE_MAX)
	var shadows: int = _int(
		config.get_value(SECTION_VIDEO, "shadow_quality", shadow_quality), shadow_quality
	)
	shadow_quality = clampi(shadows, 0, SHADOW_QUALITY_MAX)
	ssao = _bool(config.get_value(SECTION_VIDEO, "ssao", ssao), ssao)
	glow = _bool(config.get_value(SECTION_VIDEO, "glow", glow), glow)
	var mode: int = _int(config.get_value(SECTION_VIDEO, "window_mode", window_mode), 0)
	window_mode = clampi(mode, 0, WindowMode.size() - 1) as WindowMode
	vsync = _bool(config.get_value(SECTION_VIDEO, "vsync", vsync), vsync)
	var scale: float = _float(config.get_value(SECTION_VIDEO, "ui_scale", ui_scale), ui_scale)
	ui_scale = clampf(scale, UI_SCALE_MIN, UI_SCALE_MAX)
	var stored_language: Variant = config.get_value(SECTION_GAME, "language", language)
	language = str(stored_language) if stored_language is String else ""
	reduced_motion = _bool(config.get_value(SECTION_GAME, "reduced_motion", false), false)
	color_safe_palette = _bool(config.get_value(SECTION_GAME, "color_safe_palette", false), false)
	var speed: float = _float(config.get_value(SECTION_GAME, "cursor_speed", 1.0), 1.0)
	cursor_speed = clampf(speed, CURSOR_SPEED_MIN, CURSOR_SPEED_MAX)
	invert_orbit = _bool(config.get_value(SECTION_GAME, "invert_orbit", false), false)
	show_numbers = _bool(config.get_value(SECTION_GAME, "show_numbers", true), true)
	input_bindings = {}
	if config.has_section(SECTION_INPUT):
		for action: String in config.get_section_keys(SECTION_INPUT):
			var events: Array = _events(config.get_value(SECTION_INPUT, action, []))
			if not events.is_empty():
				input_bindings[action] = events


func to_config() -> ConfigFile:
	var config: ConfigFile = ConfigFile.new()
	config.set_value(SECTION_AUDIO, "master", master_volume)
	config.set_value(SECTION_AUDIO, "music", music_volume)
	config.set_value(SECTION_AUDIO, "sfx", sfx_volume)
	config.set_value(SECTION_AUDIO, "ambience", ambience_volume)
	config.set_value(SECTION_VIDEO, "quality", int(quality))
	config.set_value(SECTION_VIDEO, "render_scale", render_scale)
	config.set_value(SECTION_VIDEO, "shadow_quality", shadow_quality)
	config.set_value(SECTION_VIDEO, "ssao", ssao)
	config.set_value(SECTION_VIDEO, "glow", glow)
	config.set_value(SECTION_VIDEO, "window_mode", int(window_mode))
	config.set_value(SECTION_VIDEO, "vsync", vsync)
	config.set_value(SECTION_VIDEO, "ui_scale", ui_scale)
	config.set_value(SECTION_GAME, "language", language)
	config.set_value(SECTION_GAME, "reduced_motion", reduced_motion)
	config.set_value(SECTION_GAME, "color_safe_palette", color_safe_palette)
	config.set_value(SECTION_GAME, "cursor_speed", cursor_speed)
	config.set_value(SECTION_GAME, "invert_orbit", invert_orbit)
	config.set_value(SECTION_GAME, "show_numbers", show_numbers)
	for action: String in input_bindings:
		config.set_value(SECTION_INPUT, action, input_bindings[action])
	return config


func set_binding(action: String, events: Array[InputEvent]) -> void:
	var stored: Array = []
	for event: InputEvent in events:
		stored.append(event)
	input_bindings[action] = stored


func clear_bindings() -> void:
	input_bindings = {}


## Language to use: the stored one when supported, else the system one, else the first.
func resolve_language(system_locale: String, supported: PackedStringArray) -> String:
	if supported.has(language):
		return language
	var short: String = system_locale.substr(0, 2).to_lower()
	if supported.has(short):
		return short
	return supported[0] if not supported.is_empty() else "en"


static func _events(value: Variant) -> Array:
	var result: Array = []
	if value is Array:
		var items: Array = value
		for item: Variant in items:
			if item is InputEvent:
				result.append(item)
	return result


static func _unit(value: Variant, fallback: float) -> float:
	return clampf(_float(value, fallback), 0.0, 1.0)


static func _float(value: Variant, fallback: float) -> float:
	if value is float or value is int:
		var number: float = value
		return number if is_finite(number) else fallback
	return fallback


static func _int(value: Variant, fallback: int) -> int:
	if value is int or value is float:
		var number: float = value
		return int(number)
	return fallback


static func _bool(value: Variant, fallback: bool) -> bool:
	if value is bool:
		var flag: bool = value
		return flag
	return fallback

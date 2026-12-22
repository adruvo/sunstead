extends Node
## Plays the game's sounds: pooled effect and UI players, one crossfading music track and
## the ambience loops. Streams are the OGG files made by art/audio/build_audio.py.
## Buttons get hover and click sounds automatically. No game rules here.

const FOLDER: String = "res://assets/audio/"
const SOUNDS: Array[StringName] = [
	&"ui_hover",
	&"ui_click",
	&"ui_confirm",
	&"ui_back",
	&"ui_error",
	&"cursor_step",
	&"card_pick",
	&"rotate",
	&"place_timber",
	&"place_stone",
	&"place_earth",
	&"place_cloth",
	&"place_leaves",
	&"place_hives",
	&"place_glass",
	&"place_ice",
	&"invalid",
	&"loss",
	&"week_bell",
	&"pack_open",
	&"undo",
	&"timelapse_start",
	&"timelapse_end",
	&"season_end",
	&"score_0",
	&"score_1",
	&"score_2",
	&"score_3",
	&"score_4",
	&"score_5",
	&"score_6",
	&"score_7",
	&"score_8",
	&"score_9",
]
const MUSIC: Array[StringName] = [&"music_menu", &"music_island", &"music_end", &"music_finale"]
const AMBIENCE: Array[StringName] = [&"amb_sea", &"amb_wind", &"amb_birds", &"amb_crickets"]
const SCORE_STEPS: int = 10
const SFX_PLAYERS: int = 10
const UI_PLAYERS: int = 4
const MUSIC_FADE_SECONDS: float = 1.5
const SILENT_DB: float = -60.0
## How fast an ambience loop moves toward its level, in level units per second.
const AMBIENCE_EASE: float = 0.6

var _streams: Dictionary[StringName, AudioStream] = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _ui_players: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var _next_ui: int = 0
var _music: AudioStreamPlayer
var _music_name: StringName = &""
var _music_tween: Tween
var _ambience_players: Dictionary[StringName, AudioStreamPlayer] = {}
var _ambience_now: Dictionary[StringName, float] = {}
var _ambience_target: Dictionary[StringName, float] = {}
var _ui_quiet_until_msec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: StringName in [&"Music", &"SFX", &"UI", &"Ambience"]:
		_ensure_bus(bus)
	for index: int in SFX_PLAYERS:
		_sfx_players.append(_make_player(&"SFX"))
	for index: int in UI_PLAYERS:
		_ui_players.append(_make_player(&"UI"))
	_music = _make_player(&"Music")
	for sound: StringName in SOUNDS + MUSIC + AMBIENCE:
		_load(sound)
	for loop: StringName in MUSIC + AMBIENCE:
		_set_loop(loop)
	for loop: StringName in AMBIENCE:
		_ambience_now[loop] = 0.0
		_ambience_target[loop] = 0.0
	get_tree().node_added.connect(_on_node_added)
	# Settings ran before the Ambience bus existed.
	Settings.apply_audio()


func _process(delta: float) -> void:
	for loop: StringName in AMBIENCE:
		var level: float = move_toward(
			_ambience_now[loop], _ambience_target[loop], AMBIENCE_EASE * delta
		)
		_ambience_now[loop] = level
		_apply_ambience(loop, level)


func has_sound(sound: StringName) -> bool:
	return _streams.has(sound)


func play_sfx(sound: StringName, pitch_variation: float = 0.0, volume_db: float = 0.0) -> void:
	_next_sfx = _play(_sfx_players, _next_sfx, sound, pitch_variation, volume_db)


func play_ui(sound: StringName) -> void:
	if Time.get_ticks_msec() < _ui_quiet_until_msec:
		return
	_next_ui = _play(_ui_players, _next_ui, sound, 0.0, 0.0)


## Silences UI sounds briefly, used when a screen moves focus by itself.
func quiet_ui(seconds: float = 0.15) -> void:
	_ui_quiet_until_msec = Time.get_ticks_msec() + int(seconds * 1000.0)


## Plays one note of the rising score scale. step is clamped to the notes that exist.
func play_score(step: int) -> void:
	play_sfx(StringName("score_%d" % clampi(step, 0, SCORE_STEPS - 1)))


## Crossfades to a looping music piece from MUSIC. The same piece keeps playing.
func play_music(piece: StringName) -> void:
	if not _streams.has(piece):
		push_error("Unknown music: %s" % piece)
		return
	if piece == _music_name and _music.playing:
		return
	_music_name = piece
	var old: AudioStreamPlayer = _music
	_music = _make_player(&"Music")
	_music.stream = _streams[piece]
	_music.volume_db = SILENT_DB
	_music.play()
	_kill_music_tween()
	_music_tween = create_tween().set_parallel()
	_music_tween.tween_property(_music, "volume_db", 0.0, MUSIC_FADE_SECONDS)
	_fade_out_and_free(old)


func stop_music() -> void:
	_music_name = &""
	_kill_music_tween()
	var old: AudioStreamPlayer = _music
	_music = _make_player(&"Music")
	_fade_out_and_free(old)


func current_music() -> StringName:
	return _music_name


## Sets the target level (0..1) of ambience loops; keys not given keep their level.
func set_ambience(levels: Dictionary[StringName, float]) -> void:
	for loop: StringName in levels:
		if not _ambience_target.has(loop):
			push_error("Unknown ambience loop: %s" % loop)
			continue
		_ambience_target[loop] = clampf(levels[loop], 0.0, 1.0)


## Target level of one ambience loop, 0 for an unknown name.
func ambience_level(loop: StringName) -> float:
	return _ambience_target.get(loop, 0.0)


func _apply_ambience(loop: StringName, level: float) -> void:
	var player: AudioStreamPlayer = _ambience_players.get(loop)
	if level <= 0.001:
		if player != null and player.playing:
			player.stop()
		return
	if player == null:
		if not _streams.has(loop):
			return
		player = _make_player(&"Ambience")
		player.stream = _streams[loop]
		_ambience_players[loop] = player
	player.volume_db = linear_to_db(level)
	if not player.playing:
		player.play(randf() * player.stream.get_length())


func _play(
	players: Array[AudioStreamPlayer],
	next: int,
	sound: StringName,
	pitch_variation: float,
	volume_db: float
) -> int:
	if not _streams.has(sound):
		push_error("Unknown sound: %s" % sound)
		return next
	var player: AudioStreamPlayer = players[next]
	player.stream = _streams[sound]
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.volume_db = volume_db
	player.play()
	return (next + 1) % players.size()


func _load(sound: StringName) -> void:
	var path: String = FOLDER + String(sound) + ".ogg"
	if not ResourceLoader.exists(path):
		push_error("Missing sound file: %s" % path)
		return
	var stream: AudioStream = load(path)
	if stream == null:
		push_error("Cannot load sound: %s" % path)
		return
	_streams[sound] = stream


func _set_loop(sound: StringName) -> void:
	var stream: AudioStream = _streams.get(sound)
	if stream is AudioStreamOggVorbis:
		var ogg: AudioStreamOggVorbis = stream
		ogg.loop = true


func _kill_music_tween() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()


func _fade_out_and_free(player: AudioStreamPlayer) -> void:
	if not player.playing:
		player.queue_free()
		return
	var tween: Tween = create_tween()
	tween.tween_property(player, "volume_db", SILENT_DB, MUSIC_FADE_SECONDS)
	tween.tween_callback(player.queue_free)


func _make_player(bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _ensure_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, &"Master")


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button: BaseButton = node
		button.focus_entered.connect(play_ui.bind(&"ui_hover"))
		button.mouse_entered.connect(play_ui.bind(&"ui_hover"))
		button.pressed.connect(play_ui.bind(&"ui_click"))

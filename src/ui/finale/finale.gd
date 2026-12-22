class_name Finale
extends Control
## The end of the campaign, after the first sun on the last island: the player's own
## Longnight village through the longest night of the year. Dusk, the windows and the
## lanterns light one after another, snow, a long blue night, then the first sunrise of
## the new year; then the title, what the year held, and the credits. Any press skips to
## the title; at the title it returns to the menu.

## Timeline in seconds.
const DUSK_END: float = 16.0
const NIGHT_END: float = 28.0
const DAWN_END: float = 38.0
const TITLE_AT: float = 38.0
const RETURN_AT: float = 64.0
## Hours past midnight count on past 24, so the night runs forward into the next morning.
const START_HOUR: float = 14.0
const CAPTIONS: Array[Array] = [
	[1.5, 7.5, "FINALE_LONGEST_NIGHT"],
	[8.5, 15.0, "FINALE_WINDOWS"],
	[17.5, 26.5, "FINALE_TOTALS"],
	[29.5, 36.5, "FINALE_SUNRISE"],
]
const CREDITS: Array[String] = ["FINALE_THANKS", "FINALE_CREDITS_ART", "FINALE_CREDITS_TOOLS"]
const DRIFT_DEGREES: float = 3.0

## The run the scene shows. The island sets it before it opens the scene.
static var run_shown: RunState

var world: IslandWorld
var camera: CameraRig
var time: float = 0.0
var _run: RunState
var _caption: Label
var _title_box: VBoxContainer
var _shade: ColorRect
var _sunset: float = 16.0
var _sunrise: float = 8.0
var _bell_rung: bool = false
var _title_shown: bool = false
var _leaving: bool = false
var _start_focus: Vector3
var _end_focus: Vector3
var _end_zoom: float = 0.6


func _ready() -> void:
	_run = run_shown if run_shown != null else _stand_in_run()
	run_shown = null
	_build_world()
	_build_overlay()
	Audio.play_music(&"music_finale")
	Audio.set_ambience({&"amb_sea": 0.6, &"amb_wind": 0.7, &"amb_birds": 0.0, &"amb_crickets": 0.0})
	_set_time(0.0)


## Without a run (a broken hand-over) the scene still plays, over a village the greedy
## player builds on the last island.
static func _stand_in_run() -> RunState:
	push_warning("The finale opened without a run; it shows a village of its own")
	var stand_in: RunState = RunState.new(Islands.by_id(Islands.LONGNIGHT), 1)
	GreedyPlayer.new(5).play_out(stand_in, 60)
	return stand_in


func _build_world() -> void:
	var holder: Node3D = Node3D.new()
	holder.name = "Stage"
	add_child(holder)
	world = IslandWorld.new()
	world.name = "World"
	holder.add_child(world)
	world.setup(_run)
	camera = CameraRig.new()
	camera.name = "CameraRig"
	holder.add_child(camera)
	var field: Heightfield = _run.state.terrain.heightfield
	camera.set_bounds(Rect2(0.0, 0.0, field.width, field.depth))
	camera.heading = _run.island.view_heading
	camera.frame_island(world.frame_points(), true)
	_end_focus = camera.focus()
	_end_zoom = camera.zoom
	_start_focus = _landmark_point(_end_focus)
	camera.set_focus(_start_focus, true)
	camera.zoom = 0.18
	camera.snap()
	_sunset = _run.state.sun.sunset_hour()
	_sunrise = _run.state.sun.sunrise_hour()


func _landmark_point(fallback: Vector3) -> Vector3:
	for feature: IslandFeature in _run.state.terrain.features:
		if feature.kind == IslandFeature.Kind.LANDMARK:
			return feature.position + Vector3.UP * 0.8
	return fallback


func _build_overlay() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(Palette.BACKGROUND_DEEP, 0.0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	_caption = Label.new()
	_caption.theme_type_variation = &"TitleLabel"
	_caption.add_theme_font_size_override("font_size", 44)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.offset_left = -560.0
	_caption.offset_right = 560.0
	_caption.offset_top = -190.0
	_caption.offset_bottom = -80.0
	_caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_caption.modulate.a = 0.0
	add_child(_caption)
	_title_box = VBoxContainer.new()
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.add_theme_constant_override("separation", 14)
	_title_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.modulate.a = 0.0
	add_child(_title_box)
	var title: Label = _line("GAME_TITLE", &"TitleLabel")
	title.add_theme_font_size_override("font_size", 120)
	_line("FINALE_YEAR_TURNED", &"TitleLabel").add_theme_font_size_override("font_size", 40)
	_title_box.add_child(Control.new())
	for key: String in CREDITS:
		_line(key, &"HudLabel")
	var hints: HintBar = HintBar.new()
	hints.text_variation = &"HudSmallLabel"
	hints.set_hints([&"ui_accept"], ["HINT_CONTINUE"])
	hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hints.offset_left = -320.0
	hints.offset_top = -64.0
	hints.offset_right = -40.0
	hints.offset_bottom = -28.0
	hints.alignment = BoxContainer.ALIGNMENT_END
	add_child(hints)


func _line(key: String, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.text = key
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_box.add_child(label)
	return label


func _process(delta: float) -> void:
	if not _leaving:
		_set_time(time + delta)


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel")):
		return
	get_viewport().set_input_as_handled()
	if time < TITLE_AT:
		_set_time(TITLE_AT)
	else:
		_leave()


## Moves the whole scene to a moment of its timeline.
func _set_time(value: float) -> void:
	time = value
	world.set_hour(fposmod(hour_at(time, _sunset, _sunrise), 24.0))
	var pull: float = smoothstep(0.0, NIGHT_END, time)
	camera.set_focus(_start_focus.lerp(_end_focus, pull), true)
	camera.zoom = lerpf(0.18, _end_zoom, pull)
	camera.drift = 0.0 if Juice.reduced_motion else DRIFT_DEGREES
	_caption.text = ""
	_caption.modulate.a = 0.0
	for row: Array in CAPTIONS:
		var from: float = row[0]
		var to: float = row[1]
		var key: String = row[2]
		if time >= from and time <= to:
			_caption.text = _caption_text(key)
			_caption.modulate.a = minf(
				smoothstep(from, from + 1.2, time), 1.0 - smoothstep(to - 1.2, to, time)
			)
	if time >= NIGHT_END + 2.0 and not _bell_rung:
		_bell_rung = true
		Audio.play_sfx(&"week_bell")
	var title_share: float = smoothstep(TITLE_AT, TITLE_AT + 3.0, time)
	_title_box.modulate.a = title_share
	_shade.color.a = 0.55 * title_share
	if title_share > 0.0 and not _title_shown:
		_title_shown = true
		Audio.play_sfx(&"season_end")
	if time >= RETURN_AT:
		_leave()


## The viewing hour at a moment: the afternoon sinks to dusk, the night runs on past
## midnight, and the next morning's sun rises and climbs.
static func hour_at(moment: float, sunset: float, sunrise: float) -> float:
	var dusk: float = sunset + 0.7
	var dawn: float = 24.0 + sunrise - 0.6
	var morning: float = 24.0 + sunrise + 1.6
	if moment < DUSK_END:
		return lerpf(START_HOUR, dusk, smoothstep(0.0, DUSK_END, moment))
	if moment < NIGHT_END:
		return lerpf(dusk, dawn, (moment - DUSK_END) / (NIGHT_END - DUSK_END))
	return lerpf(dawn, morning, smoothstep(NIGHT_END, DAWN_END, minf(moment, DAWN_END)))


func _caption_text(key: String) -> String:
	if key != "FINALE_TOTALS":
		return tr(key)
	var totals: Vector3i = Progress.campaign_totals(Save.data)
	return tr(key).format({"islands": totals.x, "suns": totals.y, "buildings": totals.z})


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	Audio.play_ui(&"ui_confirm")
	SceneRouter.go_to_menu()

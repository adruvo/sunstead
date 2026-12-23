class_name IslandSelect
extends Control
## The island select screen over the main menu: the season map on the left, the chosen
## island's page on the right (season, length, lesson, sun goals, best, Play). Closed
## islands say what opens them. Keys, pad and mouse.

signal island_chosen(id: StringName)
signal closed

var map: SeasonMap
var play_button: Button
var _content: MarginContainer
var _season: Label
var _title: Label
var _lesson: Label
var _goals: Array[Label] = []
var _goal_suns: Array[TextureRect] = []
var _best: Label
var _closed_note: Label
var _shown: IslandDef
var _closing: bool = false


func _ready() -> void:
	name = "IslandSelect"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_content = MarginContainer.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		_content.add_theme_constant_override("margin_" + side, 64)
	_content.add_theme_constant_override("margin_top", 48)
	_content.add_theme_constant_override("margin_bottom", 40)
	add_child(_content)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	_content.add_child(column)
	var header: Label = Label.new()
	header.text = "SELECT_TITLE"
	header.theme_type_variation = &"TitleLabel"
	header.add_theme_font_size_override("font_size", 72)
	column.add_child(header)
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 28)
	column.add_child(row)
	map = SeasonMap.new()
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(map)
	row.add_child(_build_page())
	var hints: HintBar = HintBar.new()
	hints.text_variation = &"HudSmallLabel"
	hints.set_hints(
		[&"ui_left", &"ui_accept", &"ui_cancel"], ["HINT_CHANGE", "HINT_SELECT", "HINT_BACK"]
	)
	column.add_child(hints)
	map.island_focused.connect(_show)
	map.island_chosen.connect(_choose)
	play_button.pressed.connect(func() -> void: _choose(_shown))
	map.show_islands(Progress.unlocked(Save.data), Save.data)
	var start: IslandMarker = map.marker_for(StringName(Progress.last_island(Save.data)))
	UiOverlay.focus(start if start else map.markers[0])
	Juice.fade_in(self, 0.16)
	Juice.slide_in(_content, Vector2(0.0, 40.0), 0.3)


func _unhandled_input(event: InputEvent) -> void:
	if _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		close()


func close() -> void:
	if _closing:
		return
	_closing = true
	UiOverlay.close(self)
	closed.emit()


## The island whose page is shown.
func shown_island() -> IslandDef:
	return _shown


func _build_page() -> PanelContainer:
	var page: PanelContainer = PanelContainer.new()
	page.custom_minimum_size = Vector2(560.0, 0.0)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	page.add_child(column)
	_season = Label.new()
	_season.theme_type_variation = &"SectionLabel"
	_season.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	column.add_child(_season)
	_title = Label.new()
	_title.theme_type_variation = &"HeaderLabel"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)
	_lesson = Label.new()
	_lesson.theme_type_variation = &"DimLabel"
	_lesson.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_lesson)
	column.add_child(HSeparator.new())
	var goals_title: Label = Label.new()
	goals_title.text = "SELECT_GOALS"
	goals_title.theme_type_variation = &"SectionLabel"
	column.add_child(goals_title)
	var goals: HBoxContainer = HBoxContainer.new()
	goals.add_theme_constant_override("separation", 26)
	column.add_child(goals)
	for index: int in 3:
		var goal: VBoxContainer = VBoxContainer.new()
		goal.add_theme_constant_override("separation", 0)
		goals.add_child(goal)
		var suns: HBoxContainer = HBoxContainer.new()
		suns.add_theme_constant_override("separation", 0)
		goal.add_child(suns)
		for count: int in index + 1:
			var sun: TextureRect = TextureRect.new()
			sun.texture = IconPainter.texture(IconPainter.Icon.SUN)
			sun.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			sun.custom_minimum_size = Vector2(40.0, 40.0)
			suns.add_child(sun)
			if count == index:
				_goal_suns.append(sun)
		var points: Label = Label.new()
		points.theme_type_variation = &"CountLabel"
		points.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		goal.add_child(points)
		_goals.append(points)
	_best = Label.new()
	_best.theme_type_variation = &"AccentLabel"
	_best.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	column.add_child(_best)
	var spring: Control = Control.new()
	spring.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spring)
	_closed_note = Label.new()
	_closed_note.theme_type_variation = &"DimLabel"
	_closed_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_closed_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	column.add_child(_closed_note)
	play_button = Button.new()
	play_button.name = "Play"
	play_button.text = "SELECT_PLAY"
	play_button.theme_type_variation = &"PrimaryButton"
	play_button.custom_minimum_size = Vector2(0.0, 84.0)
	play_button.focus_mode = Control.FOCUS_NONE
	column.add_child(play_button)
	return page


func _show(island: IslandDef) -> void:
	_shown = island
	var open: bool = Progress.is_unlocked(Save.data, String(island.id))
	_season.text = (
		tr("SELECT_SEASON_LINE")
		. format({"season": tr(Seasons.name_key(island.season)), "weeks": island.weeks})
		. to_upper()
	)
	_title.text = island.name_key()
	_lesson.text = island.lesson_key()
	var won: int = Progress.suns(Save.data, String(island.id))
	for index: int in 3:
		_goals[index].text = "%d" % island.suns[index]
		_goal_suns[index].modulate = (
			Palette.ACCENT if index < won else Color(Palette.OUTLINE_BRIGHT, 0.6)
		)
	var best: int = Progress.best(Save.data, String(island.id))
	_best.text = tr("SELECT_BEST").format({"score": best}) if best > 0 else ""
	_closed_note.visible = not open
	play_button.disabled = not open
	if not Islands.in_build(island.id):
		_closed_note.text = tr("SELECT_FULL_GAME")
	elif not open:
		var before: int = Islands.CAMPAIGN.find(island.id) - 1
		var previous: String = tr(Islands.by_id(Islands.CAMPAIGN[maxi(before, 0)]).name_key())
		_closed_note.text = tr("SELECT_CLOSED").format({"island": previous})


func _choose(island: IslandDef) -> void:
	if island == null:
		return
	if not Progress.is_unlocked(Save.data, String(island.id)):
		Audio.play_ui(&"ui_error")
		var marker: IslandMarker = map.marker_for(island.id)
		if marker:
			Juice.pop(marker, 0.2, 0.92)
		return
	Audio.play_ui(&"ui_confirm")
	island_chosen.emit(island.id)

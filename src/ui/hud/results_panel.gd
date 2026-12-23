class_name ResultsPanel
extends PanelContainer
## End of a run: why it ended, the score, the suns won and the best on this island. An
## endless run shows how far into the year it came and the best for its first season; a
## daily try shows its place on the day's board and the rows around it.

signal again_pressed
signal next_pressed
signal menu_pressed

const ENDING_KEYS: Dictionary[RunState.Ending, String] = {
	RunState.Ending.NONE: "RESULT_SEASON_DONE",
	RunState.Ending.SEASON_DONE: "RESULT_SEASON_DONE",
	RunState.Ending.HAND_EMPTY: "RESULT_HAND_EMPTY",
	RunState.Ending.NO_ROOM: "RESULT_NO_ROOM",
}

var again_button: Button
var next_button: Button
var menu_button: Button
var _opened: Label
var _title: Label
var _score: Label
var _best: Label
var _suns: Array[TextureRect] = []
var _sun_row: HBoxContainer
var _reached: Label
var _board_list: LeaderboardList
## The day's board while the results of a daily try are shown.
var _board: DailyBoard


func _ready() -> void:
	name = "Results"
	custom_minimum_size = Vector2(760.0, 0.0)
	var column: VBoxContainer = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	_title = _label(column, &"HeaderLabel")
	_score = _label(column, &"ScoreLabel")
	_score.add_theme_font_size_override("font_size", 112)
	_score.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var suns: HBoxContainer = HBoxContainer.new()
	suns.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(suns)
	_sun_row = suns
	for index: int in 3:
		var sun: TextureRect = TextureRect.new()
		sun.texture = IconPainter.texture(IconPainter.Icon.SUN)
		sun.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sun.custom_minimum_size = Vector2(84.0, 84.0)
		sun.pivot_offset = Vector2(42.0, 42.0)
		suns.add_child(sun)
		_suns.append(sun)
	_reached = _label(column, &"DimLabel")
	_reached.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_best = _label(column, &"AccentLabel")
	_best.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_board_list = LeaderboardList.new()
	_board_list.rows_shown = 3
	_board_list.centre_on_player = true
	_board_list.custom_minimum_size.x = 620.0
	_board_list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_board_list)
	_opened = _label(column, &"HeaderLabel")
	_opened.add_theme_font_size_override("font_size", 40)
	_opened.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	column.add_child(buttons)
	next_button = Button.new()
	next_button.name = "Next"
	next_button.text = "RESULT_NEXT"
	next_button.theme_type_variation = &"PrimaryButton"
	next_button.pressed.connect(next_pressed.emit)
	buttons.add_child(next_button)
	again_button = Button.new()
	again_button.name = "Again"
	again_button.text = "RESULT_AGAIN"
	again_button.theme_type_variation = &"PrimaryButton"
	again_button.pressed.connect(again_pressed.emit)
	buttons.add_child(again_button)
	menu_button = Button.new()
	menu_button.name = "Menu"
	menu_button.text = "RESULT_MENU"
	menu_button.pressed.connect(menu_pressed.emit)
	buttons.add_child(menu_button)
	visible = false


## opened is the island this run opened in the campaign (&"" when none). The next island
## button shows when the next island is open; on the last island, once it has a sun, it
## leads to the end of the year instead.
func show_result(run: RunState, best: int, new_best: bool, opened: StringName = &"") -> void:
	_title.text = ENDING_KEYS[run.ending]
	_score.text = "%d" % run.score
	var island: IslandDef = run.island
	_sun_row.visible = not island.is_generated()
	_reached.visible = island.is_generated()
	_board_list.visible = island.mode == IslandDef.Mode.DAILY
	_opened.visible = opened != &""
	match island.mode:
		IslandDef.Mode.CAMPAIGN:
			_show_campaign(run, best, new_best, opened)
		IslandDef.Mode.ENDLESS:
			_show_reached(run)
			_best.text = (
				(tr("RESULT_ENDLESS_NEW_BEST") if new_best else tr("RESULT_ENDLESS_BEST"))
				. format({"season": tr(Seasons.name_key(island.season)), "score": best})
			)
			next_button.visible = false
			again_button.text = "RESULT_NEW_ISLAND"
			again_button.visible = true
			again_button.theme_type_variation = &"PrimaryButton"
		IslandDef.Mode.DAILY:
			_show_reached(run)
			_best.text = tr("RESULT_DAILY_SENDING")
			_board_list.show_state(LeaderboardList.State.LOADING)
			_follow_board(DailyBoard.new(Platform.backend, Save.data, Save.save_game, island.id))
			next_button.visible = false
			again_button.visible = false
			menu_button.theme_type_variation = &"PrimaryButton"
	visible = true
	Juice.pop(self, 0.3, 0.9)
	var first: Button = next_button if next_button.visible else again_button
	UiOverlay.focus(first if first.visible else menu_button)


## Sends the try to the day's board and shows the answers: the rank once the score is
## sent, then the rows around the player (at once when it was sent before).
func _follow_board(board: DailyBoard) -> void:
	_board = board
	board.submitted.connect(_on_submitted.bind(board))
	board.received.connect(_on_board_rows)
	if not board.send_pending():
		board.fetch(DailyBoard.View.AROUND)


func _exit_tree() -> void:
	if _board != null:
		_board.close()


func _on_submitted(success: bool, rank: int, board: DailyBoard) -> void:
	if success:
		_best.text = (
			tr("RESULT_DAILY_RANK").format({"rank": rank}) if rank > 0 else tr("RESULT_DAILY_SENT")
		)
	else:
		_best.text = tr("RESULT_DAILY_LATER")
	board.fetch(DailyBoard.View.AROUND)


func _on_board_rows(
	_view: DailyBoard.View, entries: Array[LeaderboardEntry], success: bool
) -> void:
	if success:
		_board_list.show_entries(entries)
	else:
		_board_list.show_state(LeaderboardList.State.FAILED)


func _show_reached(run: RunState) -> void:
	_reached.text = tr("RESULT_REACHED").format(
		{"season": tr(Seasons.name_key(run.season())), "week": run.week + 1}
	)


func _show_campaign(run: RunState, best: int, new_best: bool, opened: StringName) -> void:
	var next: StringName = Islands.next_of(run.island.id)
	var finale: bool = Islands.is_last(run.island.id) and run.suns() >= 1
	var buy: bool = Islands.demo_only and next == &"" and run.suns() >= 1
	next_button.text = "RESULT_FINALE" if finale else ("RESULT_FULL_GAME" if buy else "RESULT_NEXT")
	next_button.visible = (
		finale or buy or (next != &"" and Progress.is_unlocked(Save.data, String(next)))
	)
	again_button.text = "RESULT_AGAIN"
	again_button.theme_type_variation = &"" if next_button.visible else &"PrimaryButton"
	if opened != &"":
		_opened.text = tr("RESULT_OPENED").format({"island": tr(Islands.by_id(opened).name_key())})
	_best.text = (tr("RESULT_NEW_BEST") if new_best else tr("RESULT_BEST").format({"score": best}))
	for index: int in _suns.size():
		var lit: bool = index < run.suns()
		_suns[index].modulate = Palette.ACCENT if lit else Color(Palette.OUTLINE_BRIGHT, 0.45)
		if lit:
			var pop: Tween = Juice.pop(_suns[index], 0.35, 0.3)
			pop.set_parallel(false)


func _label(parent: Control, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

class_name EndlessScreen
extends Control
## Endless and daily over the main menu: today's island with its board on the left, endless
## with its season choice on the right. Keys, pad and mouse; Escape goes back.

signal island_chosen(id: StringName)
signal closed

var daily: DailyCard
var endless: EndlessCard
var board: DailyBoard
var _content: MarginContainer
var _closing: bool = false


func _ready() -> void:
	name = "EndlessScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_content = MarginContainer.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		_content.add_theme_constant_override("margin_" + side, 64)
	_content.add_theme_constant_override("margin_top", 32)
	_content.add_theme_constant_override("margin_bottom", 28)
	add_child(_content)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	_content.add_child(column)
	var header: Label = Label.new()
	header.text = "ENDLESS_TITLE"
	header.theme_type_variation = &"TitleLabel"
	header.add_theme_font_size_override("font_size", 64)
	column.add_child(header)
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 28)
	column.add_child(row)
	var today: StringName = DailyBoard.today()
	board = DailyBoard.new(Platform.backend, Save.data, Save.save_game, today)
	daily = DailyCard.new()
	daily.setup(today, board)
	daily.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	daily.size_flags_stretch_ratio = 1.0
	row.add_child(daily)
	endless = EndlessCard.new()
	endless.daily_id = today
	endless.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(endless)
	var hints: HintBar = HintBar.new()
	hints.text_variation = &"HudSmallLabel"
	hints.set_hints(
		[&"ui_left", &"ui_accept", &"ui_cancel"], ["HINT_CHANGE", "HINT_SELECT", "HINT_BACK"]
	)
	column.add_child(hints)
	daily.chosen.connect(_choose)
	endless.chosen.connect(_choose)
	var first: Button = daily.play_button if not daily.play_button.disabled else endless.play_button
	UiOverlay.focus(first)
	Juice.fade_in(self, 0.16)
	Juice.slide_in(_content, Vector2(0.0, 40.0), 0.3)


func _exit_tree() -> void:
	board.close()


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


func _choose(id: StringName) -> void:
	Audio.play_ui(&"ui_confirm")
	island_chosen.emit(id)

class_name ResultsPanel
extends PanelContainer
## End of a run: why it ended, the score, the suns won and the best on this island.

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
	for index: int in 3:
		var sun: TextureRect = TextureRect.new()
		sun.texture = IconPainter.texture(IconPainter.Icon.SUN)
		sun.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sun.custom_minimum_size = Vector2(84.0, 84.0)
		sun.pivot_offset = Vector2(42.0, 42.0)
		suns.add_child(sun)
		_suns.append(sun)
	_best = _label(column, &"AccentLabel")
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
	var next: StringName = Islands.next_of(run.island.id)
	var finale: bool = Islands.is_last(run.island.id) and run.suns() >= 1
	next_button.text = "RESULT_FINALE" if finale else "RESULT_NEXT"
	next_button.visible = finale or (next != &"" and Progress.is_unlocked(Save.data, String(next)))
	again_button.theme_type_variation = &"" if next_button.visible else &"PrimaryButton"
	_opened.visible = opened != &""
	if opened != &"":
		_opened.text = tr("RESULT_OPENED").format({"island": tr(Islands.by_id(opened).name_key())})
	_score.text = "%d" % run.score
	_best.text = (tr("RESULT_NEW_BEST") if new_best else tr("RESULT_BEST").format({"score": best}))
	for index: int in _suns.size():
		var lit: bool = index < run.suns()
		_suns[index].modulate = Palette.ACCENT if lit else Color(Palette.OUTLINE_BRIGHT, 0.45)
		if lit:
			var pop: Tween = Juice.pop(_suns[index], 0.35, 0.3)
			pop.set_parallel(false)
	visible = true
	Juice.pop(self, 0.3, 0.9)
	UiOverlay.focus(next_button if next_button.visible else again_button)


func _label(parent: Control, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

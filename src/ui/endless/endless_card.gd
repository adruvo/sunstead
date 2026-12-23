class_name EndlessCard
extends PanelContainer
## Endless on the endless screen: the season to start in (each with its best score), a
## large picture of the island that will be generated for it, "Another island" to roll a
## new one and the button that sets sail.

signal chosen(id: StringName)

## Shown size of the island picture; it is painted at IslandMiniature.LARGE, so it stays
## sharp up to 1.5 times this (a 1440p or 4K window).
const PICTURE: float = 340.0

var season: Seasons.Season = Seasons.Season.SPRING
var seed_value: int = 1
## Today's daily island: the rolled islands never take its name.
var daily_id: StringName = &""
var play_button: Button
var another_button: Button
var season_buttons: Array[Button] = []
var _picture: TextureRect
var _title: Label
var _line: Label


func _ready() -> void:
	name = "Endless"
	seed_value = EndlessIslands.roll_seed(daily_id)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	column.add_child(_head())
	var first: Label = Label.new()
	first.text = "ENDLESS_FIRST_SEASON"
	first.theme_type_variation = &"SectionLabel"
	column.add_child(first)
	var seasons: HBoxContainer = HBoxContainer.new()
	seasons.add_theme_constant_override("separation", 12)
	column.add_child(seasons)
	for each: Seasons.Season in EndlessIslands.ALL:
		var button: Button = Button.new()
		button.name = EndlessIslands.SEASON_WORDS[each].capitalize()
		button.theme_type_variation = &"CardButton"
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0.0, 96.0)
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var best: int = Progress.endless_best(Save.data, each)
		button.text = tr(Seasons.name_key(each))
		if best > 0:
			button.text += "\n" + tr("ENDLESS_BEST").format({"score": best})
		button.pressed.connect(_choose_season.bind(each))
		seasons.add_child(button)
		season_buttons.append(button)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.custom_minimum_size = Vector2(PICTURE, PICTURE)
	_picture.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_picture.resized.connect(func() -> void: _picture.pivot_offset = _picture.size * 0.5)
	column.add_child(_picture)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	another_button = Button.new()
	another_button.name = "Another"
	another_button.text = "ENDLESS_ANOTHER"
	another_button.custom_minimum_size = Vector2(0.0, 84.0)
	another_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	another_button.pressed.connect(_another)
	buttons.add_child(another_button)
	play_button = Button.new()
	play_button.name = "PlayEndless"
	play_button.text = "ENDLESS_PLAY"
	play_button.theme_type_variation = &"PrimaryButton"
	play_button.custom_minimum_size = Vector2(0.0, 84.0)
	play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_button.pressed.connect(func() -> void: chosen.emit(island_id()))
	buttons.add_child(play_button)
	_choose_season(season)


## The id of the island that Set sail starts.
func island_id() -> StringName:
	return EndlessIslands.endless_id(season, seed_value)


func _head() -> VBoxContainer:
	var text: VBoxContainer = VBoxContainer.new()
	var section: Label = Label.new()
	section.text = tr("ENDLESS_SECTION").to_upper()
	section.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	section.theme_type_variation = &"SectionLabel"
	text.add_child(section)
	_title = Label.new()
	_title.theme_type_variation = &"HeaderLabel"
	text.add_child(_title)
	_line = Label.new()
	_line.text = "ENDLESS_LINE"
	_line.theme_type_variation = &"DimLabel"
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(_line)
	return text


func _choose_season(each: Seasons.Season) -> void:
	season = each
	for index: int in season_buttons.size():
		season_buttons[index].set_pressed_no_signal(EndlessIslands.ALL[index] == each)
	_show_island()


func _another() -> void:
	seed_value = EndlessIslands.roll_seed(daily_id)
	Audio.play_ui(&"ui_confirm")
	_show_island()
	Juice.pop(_picture, 0.25, 0.85)


func _show_island() -> void:
	var island: IslandDef = Islands.by_id(island_id())
	_picture.texture = IslandMiniature.texture(island, IslandMiniature.LARGE)
	_title.text = island.name_key()

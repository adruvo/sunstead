class_name DailyCard
extends PanelContainer
## Today's island on the endless screen: its name and first season, a large picture, the
## state of today's try (open, running, counted with its score), the board in three views
## (top, around you, friends) and the button that sets sail or continues. Offline the board
## holds the player's own score only: the views are hidden and a line says so.

signal chosen(id: StringName)

const VIEW_KEYS: Array[String] = ["BOARD_TOP", "BOARD_AROUND", "BOARD_FRIENDS"]
## Smallest shown size of the island picture; it grows into the room the board leaves.
const PICTURE: float = 200.0

var day: StringName
var play_button: Button
var tabs: Array[Button] = []
var list: LeaderboardList
var _board: DailyBoard
var _view: DailyBoard.View = DailyBoard.View.TOP
var _status: Label


## day is today's daily island id; board answers the views.
func setup(today: StringName, board: DailyBoard) -> void:
	day = today
	_board = board
	_board.received.connect(_on_received)


func _ready() -> void:
	name = "Daily"
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	var island: IslandDef = Islands.by_id(day)
	column.add_child(_head(island))
	column.add_child(_picture(island))
	if not _board.online():
		var local_note: Label = Label.new()
		local_note.name = "LocalOnly"
		local_note.text = "BOARD_LOCAL_ONLY"
		local_note.theme_type_variation = &"DimLabel"
		local_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(local_note)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	row.visible = _board.online()
	for index: int in VIEW_KEYS.size():
		var tab: Button = Button.new()
		tab.text = VIEW_KEYS[index]
		tab.theme_type_variation = &"SmallButton"
		tab.toggle_mode = true
		tab.pressed.connect(_show_view.bind(index as DailyBoard.View))
		row.add_child(tab)
		tabs.append(tab)
	list = LeaderboardList.new()
	list.rows_shown = 5 if _board.online() else 1
	column.add_child(list)
	_status = Label.new()
	_status.theme_type_variation = &"DimLabel"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	column.add_child(_status)
	play_button = Button.new()
	play_button.name = "PlayDaily"
	play_button.theme_type_variation = &"PrimaryButton"
	play_button.custom_minimum_size = Vector2(0.0, 84.0)
	play_button.pressed.connect(func() -> void: chosen.emit(day))
	column.add_child(play_button)
	_refresh_state()
	_show_view(DailyBoard.View.TOP)


## The island as large as the card leaves room for: the board below it keeps its rows.
func _picture(island: IslandDef) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.name = "Picture"
	picture.texture = IslandMiniature.texture(island, IslandMiniature.LARGE)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(PICTURE, PICTURE)
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return picture


func _head(island: IslandDef) -> VBoxContainer:
	var text: VBoxContainer = VBoxContainer.new()
	text.add_theme_constant_override("separation", 6)
	var section: Label = Label.new()
	section.theme_type_variation = &"SectionLabel"
	section.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var date: String = String(day).trim_prefix(EndlessIslands.DAILY_PREFIX)
	var month: int = date.substr(4, 2).to_int()
	section.text = (
		tr("DAILY_SECTION")
		. format({"day": date.substr(6, 2).to_int(), "month": tr("MONTH_%d" % month)})
		. to_upper()
	)
	text.add_child(section)
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = island.name_key()
	text.add_child(title)
	var line: Label = Label.new()
	line.theme_type_variation = &"DimLabel"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.text = tr("DAILY_LINE").format({"season": tr(Seasons.name_key(island.season))})
	text.add_child(line)
	return text


func _refresh_state() -> void:
	var open: bool = str(Progress.saved_run(Save.data).get("island", "")) == String(day)
	var done: bool = Progress.daily_done(Save.data, day)
	play_button.disabled = done
	play_button.text = "DAILY_DONE" if done else ("DAILY_CONTINUE" if open else "DAILY_PLAY")
	if done:
		var hours: int = DailyBoard.seconds_to_next_day() / 3600
		var minutes: int = (DailyBoard.seconds_to_next_day() / 60) % 60
		_status.text = tr("DAILY_COUNTED").format(
			{"score": Progress.daily(Save.data)["score"], "hours": hours, "minutes": minutes}
		)
	else:
		_status.text = tr("DAILY_ONE_TRY")


func _show_view(view: DailyBoard.View) -> void:
	_view = view
	for index: int in tabs.size():
		tabs[index].set_pressed_no_signal(index == int(view))
	list.show_state(LeaderboardList.State.LOADING)
	_board.fetch(view)


func _on_received(view: DailyBoard.View, entries: Array[LeaderboardEntry], success: bool) -> void:
	if view != _view:
		return
	if success:
		list.show_entries(entries)
	else:
		list.show_state(LeaderboardList.State.FAILED)

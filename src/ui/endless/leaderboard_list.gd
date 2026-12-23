class_name LeaderboardList
extends VBoxContainer
## Rows of a leaderboard: rank, name and score, the player's own row in gold. Shows what
## is going on while there are no rows: loading, an empty board, or a board that cannot
## be reached.

enum State { LOADING, READY, FAILED }

const ROW_HEIGHT: float = 46.0

var rows_shown: int = 6
var centre_on_player: bool = false
var _note: Label
var _rows: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 4)
	add_child(_rows)
	_note = Label.new()
	_note.theme_type_variation = &"DimLabel"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_note)
	custom_minimum_size.y = ROW_HEIGHT * rows_shown
	show_state(State.LOADING)


func show_state(state: State) -> void:
	for row: Node in _rows.get_children():
		row.queue_free()
	_note.visible = state != State.READY
	_note.text = "BOARD_LOADING" if state == State.LOADING else "BOARD_OFFLINE"


## Shows rows from the first; when the player's own row would not fit, the list moves
## down just enough to show it (or centres it, with centre_on_player). An empty list says
## the board waits for its first score.
func show_entries(entries: Array[LeaderboardEntry]) -> void:
	show_state(State.READY)
	if entries.is_empty():
		_note.visible = true
		_note.text = "BOARD_EMPTY"
		return
	var own: int = _own_index(entries)
	var wanted: int = own - rows_shown / 2 if centre_on_player else own - rows_shown + 1
	var first: int = clampi(wanted, 0, maxi(entries.size() - rows_shown, 0))
	for index: int in range(first, mini(first + rows_shown, entries.size())):
		_rows.add_child(_row(entries[index]))


static func _own_index(entries: Array[LeaderboardEntry]) -> int:
	for index: int in entries.size():
		if entries[index].is_local_player:
			return index
	return 0


## How many rows are shown (for tests).
func row_count() -> int:
	return shown_names().size()


## The names on the rows shown, top first (for tests).
func shown_names() -> Array[String]:
	var names: Array[String] = []
	for row: Node in _rows.get_children():
		if not row.is_queued_for_deletion():
			var name_label: Label = row.get_child(0).get_child(1)
			names.append(name_label.text)
	return names


static func _row(entry: LeaderboardEntry) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"RowPanel"
	if entry.is_local_player:
		panel.self_modulate = Palette.ACCENT
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	panel.add_child(line)
	var rank: Label = Label.new()
	rank.text = "%d" % entry.rank if entry.rank > 0 else "-"
	rank.custom_minimum_size.x = 64.0
	rank.theme_type_variation = &"SectionLabel"
	line.add_child(rank)
	var name_label: Label = Label.new()
	var unnamed: String = "BOARD_YOU" if entry.is_local_player else "BOARD_SOMEONE"
	name_label.text = entry.player_name if not entry.player_name.is_empty() else unnamed
	name_label.auto_translate_mode = (
		Node.AUTO_TRANSLATE_MODE_DISABLED
		if not entry.player_name.is_empty()
		else Node.AUTO_TRANSLATE_MODE_INHERIT
	)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	line.add_child(name_label)
	var score: Label = Label.new()
	score.text = "%d" % entry.score
	score.theme_type_variation = &"CountLabel"
	score.add_theme_font_size_override("font_size", 30)
	line.add_child(score)
	for label: Label in [rank, score]:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return panel

class_name NullBackend
extends PlatformBackend
## Backend for runs without a store SDK (editor, tests, builds started without Steam).
## Achievements, stats and leaderboards are kept in one local JSON file. Leaderboard
## answers are emitted before the request call returns. Without a platform nobody else is
## on a board: every board holds the player's own best only, and the screens say so
## (has_online_boards is false). Boards with other players exist only in test fixtures.

const LOCAL_PLAYER_ID: String = "local"

var local_player_name: String = "Player"

var _path: String
var _achievements: Dictionary[String, bool] = {}
var _stats: Dictionary[String, float] = {}
var _boards: Dictionary[String, Dictionary] = {}
var _owned_dlc: Dictionary[int, bool] = {}
var _rich_presence: Dictionary[String, String] = {}


## Empty path keeps everything in memory only.
func _init(storage_path: String = "") -> void:
	_path = storage_path


func backend_name() -> String:
	return "null"


func initialize() -> bool:
	_load()
	return true


func shutdown() -> void:
	_save()


func player_id() -> String:
	return LOCAL_PLAYER_ID


func player_name() -> String:
	return local_player_name


func unlock_achievement(id: String) -> bool:
	_achievements[id] = true
	return true


func is_achievement_unlocked(id: String) -> bool:
	return _achievements.get(id, false)


func set_stat_int(id: String, value: int) -> bool:
	_stats[id] = float(value)
	return true


func get_stat_int(id: String) -> int:
	var value: float = _stats.get(id, 0.0)
	return int(value)


func set_stat_float(id: String, value: float) -> bool:
	_stats[id] = value
	return true


func get_stat_float(id: String) -> float:
	return _stats.get(id, 0.0)


func store_stats() -> bool:
	return _save()


func submit_score(
	board: String,
	score: int,
	details: PackedInt32Array = PackedInt32Array(),
	keep_best: bool = true
) -> void:
	var old: Dictionary = _boards.get(board, {})
	var old_score: int = old.get("score", 0)
	if old.is_empty() or not keep_best or score > old_score:
		_boards[board] = {"score": score, "details": details}
	_save()
	score_submitted.emit(board, true, 1)


## Offline boards hold the player's own score only, so every view is that one row.
func fetch_top(board: String, _count: int = 10) -> void:
	leaderboard_received.emit(board, _own_row(board), true)


func fetch_around_player(board: String, _before: int = 4, _after: int = 4) -> void:
	leaderboard_received.emit(board, _own_row(board), true)


func fetch_friends(board: String) -> void:
	leaderboard_received.emit(board, _own_row(board), true)


func owns_dlc(dlc_app_id: int) -> bool:
	return _owned_dlc.get(dlc_app_id, false)


## Test and debug helper: pretend a DLC is owned.
func set_dlc_owned(dlc_app_id: int, owned: bool) -> void:
	_owned_dlc[dlc_app_id] = owned


## There is no store page without a platform.
func open_store_page(_app_id: int = 0) -> bool:
	return false


func set_rich_presence(key: String, value: String) -> bool:
	_rich_presence[key] = value
	return true


func clear_rich_presence() -> void:
	_rich_presence.clear()


## What set_rich_presence stored, for tests and debug views.
func rich_presence() -> Dictionary[String, String]:
	return _rich_presence.duplicate()


func _save() -> bool:
	if _path.is_empty():
		return true
	var boards: Dictionary = {}
	for board: String in _boards:
		var row: Dictionary = _boards[board]
		boards[board] = {"score": row["score"], "details": Array(_details(row.get("details")))}
	var data: Dictionary = {
		"achievements": _achievements,
		"stats": _stats,
		"boards": boards,
		"player_name": local_player_name,
	}
	DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	var file: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


func _load() -> void:
	if _path.is_empty() or not FileAccess.file_exists(_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path))
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	_achievements = {}
	var achievements: Dictionary = _dict(data.get("achievements"))
	for id: Variant in achievements:
		_achievements[str(id)] = str(achievements[id]) == "true"
	_stats = {}
	var stats: Dictionary = _dict(data.get("stats"))
	for id: Variant in stats:
		_stats[str(id)] = float(str(stats[id]))
	_boards = {}
	var boards: Dictionary = _dict(data.get("boards"))
	for board: Variant in boards:
		var row: Dictionary = _stored_row(boards[board])
		if not row.is_empty():
			_boards[str(board)] = row
	local_player_name = str(data.get("player_name", local_player_name))


## A board as stored: {score, details}. Files from before 0.1 kept a list of rows; only
## the local player's row is taken from it, anything else on it was never a real player.
static func _stored_row(stored: Variant) -> Dictionary:
	var row: Dictionary = {}
	if stored is Dictionary:
		row = stored
	elif stored is Array:
		var rows: Array = stored
		for item: Variant in rows:
			if not item is Dictionary:
				continue
			var listed: Dictionary = item
			if str(listed.get("id", "")) == LOCAL_PLAYER_ID:
				row = listed
	if not row.has("score"):
		return {}
	return {"score": int(str(row["score"]).to_float()), "details": _details(row.get("details"))}


func _own_row(board: String) -> Array[LeaderboardEntry]:
	var result: Array[LeaderboardEntry] = []
	if not _boards.has(board):
		return result
	var row: Dictionary = _boards[board]
	var score: int = row["score"]
	var entry: LeaderboardEntry = LeaderboardEntry.create(1, LOCAL_PLAYER_ID, "", score, true)
	entry.details = _details(row.get("details"))
	result.append(entry)
	return result


## Details as stored in memory (packed) or as read back from JSON (array of numbers).
static func _details(value: Variant) -> PackedInt32Array:
	if value is PackedInt32Array:
		var packed: PackedInt32Array = value
		return packed
	var result: PackedInt32Array = PackedInt32Array()
	if value is Array:
		var items: Array = value
		for item: Variant in items:
			result.append(int(str(item).to_float()))
	return result


static func _dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		var result: Dictionary = value
		return result
	return {}

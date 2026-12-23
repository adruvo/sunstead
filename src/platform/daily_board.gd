class_name DailyBoard
extends RefCounted
## The daily island's leaderboard (docs/gdd.md, "Endless and daily"). Each UTC day has its
## own board, named like its island (daily_<yyyymmdd>). The counted try of a day is sent
## once its run ends; when the platform was not reachable it stays pending in the save and
## is sent again the next time a DailyBoard asks. Views: the top of the board, the rows
## around the player and the player's friends. Answers arrive through the signals.

signal received(view: View, entries: Array[LeaderboardEntry], success: bool)
signal submitted(success: bool, rank: int)

enum View { TOP, AROUND, FRIENDS }

const TOP_ROWS: int = 8
const AROUND_ROWS: int = 3

var board: String
var _backend: PlatformBackend
var _save: Dictionary
var _persist: Callable
## Views asked for and not answered yet, in the order they were asked.
var _waiting: Array[View] = []
var _sending: bool = false


## save_data is the loaded save (Save.data), persist writes it (Save.save_game).
func _init(
	backend: PlatformBackend, save_data: Dictionary, persist: Callable, day: StringName
) -> void:
	_backend = backend
	_save = save_data
	_persist = persist
	board = String(day)
	_backend.leaderboard_received.connect(_on_received)
	_backend.score_submitted.connect(_on_submitted)


## The daily island id of today in UTC: every player in the world shares it.
static func today() -> StringName:
	var now: Dictionary = Time.get_datetime_dict_from_system(true)
	var year: int = now["year"]
	var month: int = now["month"]
	var day: int = now["day"]
	return EndlessIslands.daily_id(year, month, day)


## Seconds until the next UTC day brings a new daily island.
static func seconds_to_next_day() -> int:
	var now: int = int(Time.get_unix_time_from_system())
	return 86400 - posmod(now, 86400)


## Sends the counted try of this board when it has not reached the board yet. True when a
## send started.
func send_pending() -> bool:
	var record: Dictionary = Progress.daily(_save)
	if _sending or str(record["day"]) != board or record["sent"]:
		return false
	_sending = true
	var score: int = record["score"]
	_backend.submit_score(board, score)
	return true


func fetch(view: View) -> void:
	_waiting.append(view)
	match view:
		View.TOP:
			_backend.fetch_top(board, TOP_ROWS)
		View.AROUND:
			_backend.fetch_around_player(board, AROUND_ROWS, AROUND_ROWS)
		View.FRIENDS:
			_backend.fetch_friends(board)


## False offline: the board then holds the player's own score only.
func online() -> bool:
	return _backend.has_online_boards()


## Stops listening; the board can be dropped afterwards.
func close() -> void:
	if _backend.leaderboard_received.is_connected(_on_received):
		_backend.leaderboard_received.disconnect(_on_received)
	if _backend.score_submitted.is_connected(_on_submitted):
		_backend.score_submitted.disconnect(_on_submitted)


func _on_received(from: String, entries: Array[LeaderboardEntry], success: bool) -> void:
	if from != board or _waiting.is_empty():
		return
	var view: View = _waiting.pop_front()
	if not success:
		push_warning("Daily board %s: the %s view could not be loaded" % [board, View.keys()[view]])
	received.emit(view, entries, success)


func _on_submitted(to: String, success: bool, rank: int) -> void:
	if to != board or not _sending:
		return
	_sending = false
	if success:
		Progress.mark_daily_sent(_save, StringName(board))
		_persist.call()
	else:
		push_warning("Daily board %s: the score was not sent, it stays pending" % board)
	submitted.emit(success, rank)

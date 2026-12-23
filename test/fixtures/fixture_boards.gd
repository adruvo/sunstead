class_name FixtureBoards
extends PlatformBackend
## Test only: an online-like backend whose boards hold several players, so the views
## (top, around the player, friends) and the lists can be tested with ranks. The game
## never shows these rows: offline it uses NullBackend, which holds the player alone.

const LOCAL_ID: String = "local"

## Rows of each board, best first: {id, name, score}.
var boards: Dictionary[String, Array] = {}


func backend_name() -> String:
	return "fixture"


func initialize() -> bool:
	return true


func has_online_boards() -> bool:
	return true


func add_score(board: String, id: String, shown_name: String, score: int) -> void:
	var rows: Array = boards.get(board, [])
	var kept: bool = false
	for row: Dictionary in rows:
		if str(row["id"]) == id:
			kept = true
			var old: int = row["score"]
			row["score"] = maxi(old, score)
	if not kept:
		rows.append({"id": id, "name": shown_name, "score": score})
	rows.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			var score_a: int = a["score"]
			var score_b: int = b["score"]
			return score_a > score_b
	)
	boards[board] = rows


func submit_score(
	board: String,
	score: int,
	_details: PackedInt32Array = PackedInt32Array(),
	_keep_best: bool = true
) -> void:
	add_score(board, LOCAL_ID, "", score)
	score_submitted.emit(board, true, _rank(board))


func fetch_top(board: String, count: int = 10) -> void:
	leaderboard_received.emit(board, _entries(board, 0, count), true)


func fetch_around_player(board: String, before: int = 4, after: int = 4) -> void:
	var rank: int = _rank(board)
	if rank == 0:
		leaderboard_received.emit(board, _entries(board, 0, before + after + 1), true)
		return
	var first: int = maxi(rank - 1 - before, 0)
	leaderboard_received.emit(board, _entries(board, first, rank + after - first), true)


func fetch_friends(board: String) -> void:
	var rank: int = _rank(board)
	var mine: Array[LeaderboardEntry] = []
	if rank > 0:
		mine = _entries(board, rank - 1, 1)
	leaderboard_received.emit(board, mine, true)


func _rank(board: String) -> int:
	var rows: Array = boards.get(board, [])
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		if str(row["id"]) == LOCAL_ID:
			return index + 1
	return 0


func _entries(board: String, first: int, count: int) -> Array[LeaderboardEntry]:
	var result: Array[LeaderboardEntry] = []
	var rows: Array = boards.get(board, [])
	for index: int in range(first, mini(first + count, rows.size())):
		var row: Dictionary = rows[index]
		var id: String = row["id"]
		var score: int = row["score"]
		result.append(
			LeaderboardEntry.create(index + 1, id, str(row["name"]), score, id == LOCAL_ID)
		)
	return result

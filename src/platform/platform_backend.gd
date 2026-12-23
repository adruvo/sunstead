class_name PlatformBackend
extends RefCounted
## Interface to the store platform the game runs on (Steam, or nothing).
##
## Game code talks to Platform.backend and never to a platform SDK. Requests that need the
## network answer through signals; connect before calling. Subclasses override everything
## they support.

## Result of submit_score. global_rank is 0 when unknown.
signal score_submitted(board: String, success: bool, global_rank: int)
## Result of fetch_top, fetch_around_player and fetch_friends.
signal leaderboard_received(board: String, entries: Array[LeaderboardEntry], success: bool)


func backend_name() -> String:
	return "base"


## Returns false when the platform is not usable; the factory then falls back.
func initialize() -> bool:
	return false


func shutdown() -> void:
	pass


## Called every frame by the Platform autoload (SDK callbacks).
func tick() -> void:
	pass


func player_id() -> String:
	return ""


func player_name() -> String:
	return ""


# Achievements and stats


func unlock_achievement(_id: String) -> bool:
	return false


func is_achievement_unlocked(_id: String) -> bool:
	return false


func set_stat_int(_id: String, _value: int) -> bool:
	return false


func get_stat_int(_id: String) -> int:
	return 0


func set_stat_float(_id: String, _value: float) -> bool:
	return false


func get_stat_float(_id: String) -> float:
	return 0.0


## Convenience: read, add, write. Returns the new value.
func add_stat_int(id: String, amount: int) -> int:
	var value: int = get_stat_int(id) + amount
	set_stat_int(id, value)
	return value


## Sends changed stats and achievements to the platform. Call at checkpoints, not per frame.
func store_stats() -> bool:
	return false


## True when boards hold other players' scores (a store platform); false when a board
## holds the player's own score only.
func has_online_boards() -> bool:
	return false


# Leaderboards. A board is made the first time it is used (daily boards have new names
# every day). Scores are higher-is-better whole numbers.


## keep_best true keeps the player's best score, false always overwrites.
func submit_score(
	board: String,
	_score: int,
	_details: PackedInt32Array = PackedInt32Array(),
	_keep_best: bool = true
) -> void:
	score_submitted.emit(board, false, 0)


func fetch_top(board: String, _count: int = 10) -> void:
	leaderboard_received.emit(board, [] as Array[LeaderboardEntry], false)


func fetch_around_player(board: String, _before: int = 4, _after: int = 4) -> void:
	leaderboard_received.emit(board, [] as Array[LeaderboardEntry], false)


## The player's friends on the board (and the player).
func fetch_friends(board: String) -> void:
	leaderboard_received.emit(board, [] as Array[LeaderboardEntry], false)


# Ownership


func owns_dlc(_dlc_app_id: int) -> bool:
	return false


# Store page and presence


## Opens the store page of an app (0 = this game) in the platform overlay or the browser.
## False when the platform has no store page to show.
func open_store_page(_app_id: int = 0) -> bool:
	return false


## Text other players see next to the player's name. Keys are platform defined.
func set_rich_presence(_key: String, _value: String) -> bool:
	return false


func clear_rich_presence() -> void:
	pass


## Replaces all rich presence keys with these (RichPresence builds them).
func show_presence(keys: Dictionary[String, String]) -> void:
	clear_rich_presence()
	for key: String in keys:
		if not set_rich_presence(key, keys[key]):
			push_warning("Rich presence key %s was not set" % key)

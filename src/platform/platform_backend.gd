class_name PlatformBackend
extends RefCounted
## Interface to the store platform the game runs on (Steam, or nothing).
##
## Game code talks to Platform.backend and never to a platform SDK. Subclasses override
## everything they support.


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

class_name NullBackend
extends PlatformBackend
## Backend for runs without a store SDK (editor, tests, builds started without Steam).
## Achievements and stats are kept in one local JSON file.

const LOCAL_PLAYER_ID: String = "local"

var local_player_name: String = "Player"

var _path: String
var _achievements: Dictionary[String, bool] = {}
var _stats: Dictionary[String, float] = {}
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
	var data: Dictionary = {
		"achievements": _achievements,
		"stats": _stats,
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
	local_player_name = str(data.get("player_name", local_player_name))


static func _dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		var result: Dictionary = value
		return result
	return {}

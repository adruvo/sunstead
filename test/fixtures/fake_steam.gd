# gdlint: disable=function-name,max-public-methods
class_name FakeSteam
extends RefCounted
## Stand-in for the GodotSteam 4.24 singleton: the same method names, argument order, return
## shapes and signal signatures as the real extension (checked against its ClassDB and
## source, and through tools\steam_check.cmd). Lets SteamBackend be tested without Steam.

const STEAM_ID: int = 76561190000000001

var init_status: int = 0
var init_app_ids: Array[int] = []
var callbacks_run: int = 0
var calls: PackedStringArray = PackedStringArray()
var achievements: Dictionary[String, bool] = {}
var stats: Dictionary[String, float] = {}
var dlc: Array[int] = []
var overlay_enabled: bool = false
var rich_presence: Dictionary[String, String] = {}
var shut_down: bool = false


func steamInitEx(app_id: int = 0, _embed_callbacks: bool = false) -> Dictionary:
	calls.append("steamInitEx")
	init_app_ids.append(app_id)
	return {"status": init_status, "verbal": "fake"}


func steamShutdown() -> void:
	calls.append("steamShutdown")
	shut_down = true


func getSteamID() -> int:
	return STEAM_ID


func getPersonaName() -> String:
	return "Fake Player"


func run_callbacks() -> void:
	callbacks_run += 1


func setAchievement(achievement_name: String) -> bool:
	achievements[achievement_name] = true
	return true


func clearAchievement(achievement_name: String) -> bool:
	achievements[achievement_name] = false
	return true


func getAchievement(achievement_name: String) -> Dictionary:
	return {"ret": true, "achieved": achievements.get(achievement_name, false)}


func setStatInt(stat_name: String, value: int) -> bool:
	stats[stat_name] = float(value)
	return true


func getStatInt(stat_name: String) -> int:
	var value: float = stats.get(stat_name, 0.0)
	return int(value)


func setStatFloat(stat_name: String, value: float) -> bool:
	stats[stat_name] = value
	return true


func getStatFloat(stat_name: String) -> float:
	return stats.get(stat_name, 0.0)


func storeStats() -> bool:
	calls.append("storeStats")
	return true


func isDLCInstalled(dlc_id: int) -> bool:
	return dlc.has(dlc_id)


func isOverlayEnabled() -> bool:
	return overlay_enabled


func activateGameOverlayToStore(app_id: int = 0, store_flag: int = 0) -> void:
	calls.append("overlayStore:%d:%d" % [app_id, store_flag])


func setRichPresence(key: String, value: String) -> bool:
	rich_presence[key] = value
	return true


func clearRichPresence() -> void:
	rich_presence.clear()

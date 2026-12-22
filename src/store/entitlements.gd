class_name Entitlements
extends RefCounted
## Answers "what may this player use". The only place game code asks about ownership.
##
## Sunstead is a premium game: buying it is the unlock. The demo is a separate build
## exported with the feature tag "demo". DLC is asked from the platform.

const DEMO_FEATURE: String = "demo"

var _platform: PlatformBackend
var _demo: bool
var _dlc_app_ids: Dictionary[String, int] = {}


func _init(platform: PlatformBackend, demo: bool, dlc_app_ids: Dictionary[String, int]) -> void:
	_platform = platform
	_demo = demo
	_dlc_app_ids = dlc_app_ids.duplicate()


## True for builds exported with the "demo" feature tag.
static func detect_demo() -> bool:
	return OS.has_feature(DEMO_FEATURE)


func is_demo() -> bool:
	return _demo


func is_full_game() -> bool:
	return not _demo


## DLC by the id used in game code. Unknown ids and demo builds never own DLC.
func owns_dlc(dlc_id: String) -> bool:
	if _demo or not _dlc_app_ids.has(dlc_id):
		return false
	return _platform.owns_dlc(_dlc_app_ids[dlc_id])

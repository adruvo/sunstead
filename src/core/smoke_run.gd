class_name SmokeRun
extends Node
## Smoke run of a build (-- --smoke or -- --smoke=<island id>): moves the save, the
## settings and the local platform file to throwaway files, opens the island, prints
## "SMOKE OK" with the time it took to open, clears the throwaway files and quits with
## exit code 0. Prints "SMOKE FAIL" and quits with 1 when the island does not open in
## time. Release exports keep it: CI starts the Linux and Windows builds this way
## (docs/testing.md, "Smoke run of the builds"). It never touches the player's own files.

const FLAG: String = "--smoke"
const FOLDER: String = "user://tmp/smoke"
const LIMIT_MSEC: int = 60_000

## The island to open, set from the flag's value before the node enters the tree.
var island_id: StringName = Islands.FIRSTLIGHT_SKERRY
var _started: int = 0
var _opened: bool = false


## The island a flag value names: "1" (the flag alone) is the first island; &"" when the
## value names no island.
static func island_of(value: String) -> StringName:
	if value == "1":
		return Islands.FIRSTLIGHT_SKERRY
	return StringName(value) if Islands.exists(StringName(value)) else &""


## Throwaway paths for the save, the settings and the platform file.
static func paths() -> PackedStringArray:
	return PackedStringArray(
		[
			FOLDER.path_join("save.json"),
			FOLDER.path_join("settings.cfg"),
			FOLDER.path_join("platform_local.json"),
		]
	)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_started = Time.get_ticks_msec()
	if island_id.is_empty():
		_finish(false, "the --smoke value names no island")
		return
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_clear()
	var throwaway: PackedStringArray = paths()
	Save.use_path(throwaway[0])
	Settings.use_path(throwaway[1])
	Platform.use_storage(throwaway[2])
	Progress.unlock(Save.data, String(island_id))
	IslandScene.island_requested = island_id
	IslandScene.resume_requested = false
	print("SMOKE opening %s" % island_id)
	SceneRouter.go_to_game()


func _process(_delta: float) -> void:
	if _opened:
		return
	var scene: IslandScene = get_tree().current_scene as IslandScene
	if scene != null and scene.mode != IslandScene.Mode.LOADING:
		_opened = true
		print(
			(
				"SMOKE OK %s opened in %d ms, user folder %s"
				% [scene.run().island.id, _elapsed(), OS.get_user_data_dir()]
			)
		)
		_finish.call_deferred(true, "")
	elif _elapsed() > LIMIT_MSEC:
		_opened = true
		_finish(false, "the island did not open in %d ms" % LIMIT_MSEC)


func _elapsed() -> int:
	return Time.get_ticks_msec() - _started


func _finish(passed: bool, why: String) -> void:
	if not passed:
		printerr("SMOKE FAIL: %s" % why)
	_clear()
	get_tree().quit(0 if passed else 1)


## Removes the throwaway files. The platform file may be written once more at exit; the
## next smoke run starts by clearing it.
func _clear() -> void:
	for path: String in paths():
		for file: String in [path, path + ".bak"]:
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)

class_name UserFolderGuard
extends RefCounted
## Test only: notices when a test writes into the real user folder (the player's save,
## settings and offline platform file). Engine caches, logs and gdUnit's own temp folder
## are left out; tests write to temp folders inside "tmp".

const SKIPPED: Array[String] = ["tmp", "logs", "shader_cache", "vulkan", "objectdb_snapshots"]

var _root: String
var _before: Dictionary[String, String] = {}


func _init(root: String = "user://") -> void:
	_root = root
	_before = snapshot()


## Every file under the root (but the skipped folders) with the MD5 of its content.
func snapshot() -> Dictionary[String, String]:
	var files: Dictionary[String, String] = {}
	_scan(_root, true, files)
	return files


## Files that appeared, changed or vanished since the guard was made or last reset.
func changes() -> Array[String]:
	var now: Dictionary[String, String] = snapshot()
	var changed: Array[String] = []
	for path: String in now:
		if _before.get(path, "") != now[path]:
			changed.append(path)
	for path: String in _before:
		if not now.has(path):
			changed.append(path)
	changed.sort()
	return changed


func reset() -> void:
	_before = snapshot()


static func _scan(folder: String, top: bool, files: Dictionary[String, String]) -> void:
	var dir: DirAccess = DirAccess.open(folder)
	if dir == null:
		return
	for name: String in dir.get_files():
		var path: String = folder.path_join(name)
		files[path] = FileAccess.get_md5(path)
	for name: String in dir.get_directories():
		if top and name in SKIPPED:
			continue
		_scan(folder.path_join(name), false, files)

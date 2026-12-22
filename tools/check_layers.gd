extends SceneTree
## Layer rules that the type check cannot see. Fails when a file in src/sim uses the engine
## clock, input, global randomness, a Node class, an autoload or a scene; or when a file
## outside src/platform calls the Steam singleton.
## Run: tools\lint.cmd

const SIM: String = "res://src/sim"
const SRC: String = "res://src"
const PLATFORM: String = "res://src/platform/"
const SIM_FORBIDDEN: PackedStringArray = [
	"extends Node",
	"Input.",
	"Time.",
	"randi(",
	"randf(",
	"randf_range(",
	"randi_range(",
	"preload(",
	"get_tree(",
	"Events.",
	"Settings.",
	"Platform.",
	"Save.",
	"Audio.",
	"SceneRouter.",
	"InputHints.",
]


func _init() -> void:
	var problems: PackedStringArray = PackedStringArray()
	for path: String in _scripts(SIM):
		var text: String = FileAccess.get_file_as_string(path)
		for word: String in SIM_FORBIDDEN:
			if _uses(text, word):
				problems.append("%s uses %s" % [path, word])
	for path: String in _scripts(SRC):
		if path.begins_with(PLATFORM):
			continue
		if _uses(FileAccess.get_file_as_string(path), "Steam."):
			problems.append("%s calls Steam outside src/platform" % path)
	for problem: String in problems:
		printerr("LAYER RULE: %s" % problem)
	print("Layer rules: %d problems" % problems.size())
	quit(1 if problems.size() > 0 else 0)


## True when the word appears in code, not only in a comment line.
static func _uses(text: String, word: String) -> bool:
	for line: String in text.split("\n"):
		var code: String = line.strip_edges()
		if code.begins_with("#"):
			continue
		var at: int = code.find(word)
		if at < 0:
			continue
		# "SimRng.randi(" or "rng.randf(" are calls on an object, not the global function.
		if word.ends_with("(") and at > 0 and code[at - 1] == ".":
			continue
		return true
	return false


func _scripts(dir_path: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(dir_path):
		if file.ends_with(".gd"):
			result.append(dir_path.path_join(file))
	for dir: String in DirAccess.get_directories_at(dir_path):
		result.append_array(_scripts(dir_path.path_join(dir)))
	return result

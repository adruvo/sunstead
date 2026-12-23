class_name DevTools
extends RefCounted
## Starts development tools from user command line arguments (after "--"):
##   --autoplay=smoke   scripted visual playtest with screenshots (tools/autoplay.gd)
##   --bench=600        performance bench over N frames of the busiest island (tools/bench.gd)
##   --review=label     fixed-view shots of the busiest island for look reviews (tools/review.gd)
##   --capsules         Steam store capsules and screenshots (tools/capsules.gd)
## The tools folder is not in release exports, so those ignore these arguments.

const TOOLS: Dictionary[String, String] = {
	"--autoplay": "res://tools/autoplay.gd",
	"--bench": "res://tools/bench.gd",
	"--review": "res://tools/review.gd",
	"--capsules": "res://tools/capsules.gd",
}

## Graphics presets by their command line name (--quality=deck).
const QUALITY: Dictionary[String, SettingsData.Quality] = {
	"low": SettingsData.Quality.LOW,
	"deck": SettingsData.Quality.DECK,
	"high": SettingsData.Quality.HIGH,
	"ultra": SettingsData.Quality.ULTRA,
}

## Tests set this so a window that loses focus does not open the pause menu mid-test.
static var force_automated: bool = false


## Value of "--name=value" in the arguments, "" when absent. "--name" alone gives "1".
static func argument(arguments: PackedStringArray, name: String) -> String:
	for raw: String in arguments:
		if raw == name:
			return "1"
		if raw.begins_with(name + "="):
			return raw.substr(name.length() + 1)
	return ""


## Arguments after "--".
static func user_arguments() -> PackedStringArray:
	return OS.get_cmdline_user_args()


## True when a script drives the game instead of a player: a dev tool from the command
## line, or a test that set force_automated. The game then does not pause itself when
## the window loses focus.
static func is_automated() -> bool:
	if force_automated:
		return true
	var arguments: PackedStringArray = user_arguments()
	for flag: String in TOOLS:
		if not argument(arguments, flag).is_empty():
			return true
	return false


static func attach_if_requested(host: Node) -> void:
	var arguments: PackedStringArray = user_arguments()
	for flag: String in TOOLS:
		var value: String = argument(arguments, flag)
		if value.is_empty() or not ResourceLoader.exists(TOOLS[flag]):
			continue
		var script: GDScript = load(TOOLS[flag])
		var tool_node: Node = script.new()
		tool_node.set("argument", value)
		host.add_child.call_deferred(tool_node)

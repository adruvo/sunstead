extends SceneTree
## Plays Emberhollow with GreedyPlayer and writes the first placements as the main menu's
## showcase island (src/data/showcase.gd). Run: godot --headless -s tools/make_showcase.gd

const SEED: int = 4
const PLACEMENTS: int = 30
const OUT: String = "res://src/data/showcase.gd"


func _init() -> void:
	var run: RunState = RunState.new(AutumnIslands.emberhollow(), SEED)
	var player: GreedyPlayer = GreedyPlayer.new(SEED * 13)
	var placed: int = 0
	while placed < PLACEMENTS and player.step(run):
		if run.actions.back().type == RunAction.Type.PLACE:
			placed += 1
	var lines: PackedStringArray = PackedStringArray()
	lines.append("class_name Showcase")
	lines.append("extends RefCounted")
	lines.append(
		"## The island behind the main menu: a fixed run on Emberhollow, replayed at start."
	)
	lines.append(
		"## Written by tools/make_showcase.gd from a GreedyPlayer game; do not edit by hand."
	)
	lines.append("")
	lines.append("const SEED: int = %d" % SEED)
	lines.append("const ACTIONS: Array[Dictionary] = [")
	for action: RunAction in run.actions:
		lines.append(
			"\t%s," % JSON.stringify(action.to_dict()).replace(":", ": ").replace(",", ", ")
		)
	lines.append("]")
	lines.append("")
	lines.append("")
	lines.append("static func run() -> RunState:")
	lines.append("\tvar actions: Array[RunAction] = []")
	lines.append("\tfor entry: Dictionary in ACTIONS:")
	lines.append("\t\tactions.append(RunAction.from_dict(entry))")
	lines.append("\treturn RunState.replay(AutumnIslands.emberhollow(), SEED, actions)")
	var file: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s" % OUT)
		quit(1)
		return
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("SHOWCASE: %d placements, score %d, written to %s" % [placed, run.score, OUT])
	quit(0)

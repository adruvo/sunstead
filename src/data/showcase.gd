class_name Showcase
extends RefCounted
## The island behind the main menu: a fixed run on Emberhollow, replayed at start.
## Written by tools/make_showcase.gd from a GreedyPlayer game; do not edit by hand.

const SEED: int = 4
const ACTIONS: Array[Dictionary] = [
	{"i": 0, "t": "pick"},
	{"k": "cottage", "r": 0, "t": "place", "x": 11, "z": 21},
	{"k": "chapel", "r": 0, "t": "place", "x": 13, "z": 23},
	{"k": "cottage", "r": 3, "t": "place", "x": 11, "z": 25},
	{"i": 0, "t": "pick"},
	{"k": "chapel", "r": 0, "t": "place", "x": 10, "z": 24},
	{"k": "cottage", "r": 3, "t": "place", "x": 8, "z": 21},
	{"i": 0, "t": "pick"},
	{"k": "vineyard", "r": 1, "t": "place", "x": 16, "z": 8},
	{"k": "vineyard", "r": 2, "t": "place", "x": 14, "z": 12},
	{"k": "cottage", "r": 3, "t": "place", "x": 14, "z": 25},
	{"i": 0, "t": "pick"},
	{"k": "vineyard", "r": 0, "t": "place", "x": 15, "z": 17},
	{"k": "vineyard", "r": 3, "t": "place", "x": 21, "z": 10},
	{"k": "cottage", "r": 0, "t": "place", "x": 12, "z": 21},
	{"i": 1, "t": "pick"},
	{"k": "orchard", "r": 2, "t": "place", "x": 18, "z": 20},
	{"k": "orchard", "r": 0, "t": "place", "x": 18, "z": 16},
	{"k": "cottage", "r": 0, "t": "place", "x": 9, "z": 25},
	{"k": "cottage", "r": 0, "t": "place", "x": 12, "z": 24},
	{"i": 0, "t": "pick"},
	{"k": "cottage", "r": 3, "t": "place", "x": 16, "z": 21},
	{"k": "cottage", "r": 0, "t": "place", "x": 17, "z": 24},
	{"k": "cottage", "r": 0, "t": "place", "x": 13, "z": 24},
	{"k": "cottage", "r": 3, "t": "place", "x": 17, "z": 6},
	{"k": "cottage", "r": 0, "t": "place", "x": 12, "z": 15},
	{"k": "drying_racks", "r": 0, "t": "place", "x": 9, "z": 7},
	{"i": 0, "t": "pick"},
	{"k": "watchtower", "r": 0, "t": "place", "x": 12, "z": 20},
	{"k": "windmill", "r": 2, "t": "place", "x": 7, "z": 14},
	{"k": "cottage", "r": 3, "t": "place", "x": 10, "z": 18},
	{"k": "cottage", "r": 3, "t": "place", "x": 14, "z": 21},
	{"k": "drying_racks", "r": 2, "t": "place", "x": 14, "z": 18},
	{"k": "drying_racks", "r": 1, "t": "place", "x": 20, "z": 19},
	{"k": "drying_racks", "r": 0, "t": "place", "x": 11, "z": 19},
	{"i": 0, "t": "pick"},
	{"k": "cottage", "r": 3, "t": "place", "x": 23, "z": 9},
	{"k": "mushroom_shed", "r": 0, "t": "place", "x": 19, "z": 15},
]


static func run() -> RunState:
	var actions: Array[RunAction] = []
	for entry: Dictionary in ACTIONS:
		actions.append(RunAction.from_dict(entry))
	return RunState.replay(AutumnIslands.emberhollow(), SEED, actions)

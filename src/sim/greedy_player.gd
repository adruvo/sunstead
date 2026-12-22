class_name GreedyPlayer
extends RefCounted
## A simple player for tests and the bot tool: takes the pack with more buildings, then
## places the building and spot with the best result among a sample of candidate spots.
## It proves an island can be won; it says nothing about fun.

var tries_per_kind: int = 30
var _rng: SimRng


func _init(seed_value: int) -> void:
	_rng = SimRng.new(seed_value)


## Plays one action. False when the run is over or nothing can be done.
func step(run: RunState) -> bool:
	match run.phase:
		RunState.Phase.PICK_PACK:
			var first: int = run.offer(0).size()
			var second: int = run.offer(1).size()
			return run.apply(RunAction.pick(0 if first >= second else 1))
		RunState.Phase.PLACE:
			var best: RunAction = best_move(run)
			return best != null and run.apply(best)
	return false


func play_out(run: RunState, limit: int) -> int:
	var steps: int = 0
	while steps < limit and step(run):
		steps += 1
	return steps


func best_move(run: RunState) -> RunAction:
	var field: Heightfield = run.state.terrain.heightfield
	var best: RunAction = null
	var best_delta: int = -1000000
	for building: StringName in run.hand:
		if run.hand[building] <= 0:
			continue
		var found: int = 0
		var attempts: int = 0
		while found < tries_per_kind and attempts < tries_per_kind * 12:
			attempts += 1
			var cell: Vector2i = Vector2i(
				_rng.range_int(0, field.width - 1), _rng.range_int(0, field.depth - 1)
			)
			var rotation: int = _rng.range_int(0, 3)
			var result: PlacementPreview = run.preview(building, cell, rotation)
			if not result.valid:
				continue
			found += 1
			if result.delta > best_delta:
				best_delta = result.delta
				best = RunAction.place(building, cell, rotation)
	return best

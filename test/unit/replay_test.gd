extends GdUnitTestSuite
## Golden replays: a fixed seed and action list must always give the same island. A change
## here means the rules changed; update the numbers only on purpose (docs/testing.md).

const SHOWCASE_SCORE: int = 235
const SHOWCASE_PLACEMENTS: int = 30


func test_showcase_replays_to_the_same_score() -> void:
	var run: RunState = Showcase.run()
	assert_int(run.state.placements.size()).is_equal(SHOWCASE_PLACEMENTS)
	assert_int(run.score).is_equal(SHOWCASE_SCORE)


func test_replay_takes_little_time() -> void:
	var started: int = Time.get_ticks_msec()
	Showcase.run()
	assert_int(Time.get_ticks_msec() - started).is_less(500)


func test_round_trip_of_actions_through_json() -> void:
	var run: RunState = Showcase.run()
	var list: Array = []
	for action: RunAction in run.actions:
		list.append(action.to_dict())
	var parsed: Variant = JSON.parse_string(JSON.stringify(list))
	var again: Array[RunAction] = []
	for item: Variant in parsed:
		var entry: Dictionary = item
		again.append(RunAction.from_dict(entry))
	var replayed: RunState = RunState.replay(AutumnIslands.emberhollow(), Showcase.SEED, again)
	assert_int(replayed.score).is_equal(run.score)

extends SceneTree
## Plays every campaign island (or one, with --island=id) with GreedyPlayer for several
## seeds and prints per island the suns reached, scores, placements and sim time. It
## proves an island can be won and estimates its length; it does not prove fun.
## Run: tools\bot.cmd [seeds] [island]   Exit code 1 when an island is never won.
##
## Length model (docs/testing.md, "Campaign length"): a player spends PLACE_SECONDS on a
## placement (reading the fan and the sun clock, turning, trying spots), PICK_SECONDS on a
## pack, WEEK_SECONDS watching a week turn and RUN_SECONDS on loading and the results. An
## island takes as many runs as the bot needs on average for its first sun.

const PLACE_SECONDS: float = 40.0
const PICK_SECONDS: float = 12.0
const WEEK_SECONDS: float = 10.0
const RUN_SECONDS: float = 45.0


func _init() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var seeds: int = 6
	var value: String = DevTools.argument(arguments, "--seeds")
	if value.is_valid_int():
		seeds = maxi(value.to_int(), 1)
	var only: String = DevTools.argument(arguments, "--island")
	var failed: bool = false
	var minutes: float = 0.0
	for id: StringName in Islands.CAMPAIGN:
		if not only.is_empty() and only != String(id):
			continue
		var island_minutes: float = _play_island(Islands.by_id(id), seeds)
		if island_minutes < 0.0:
			failed = true
		else:
			minutes += island_minutes
	print("BOT campaign length to one sun everywhere: %.1f hours" % (minutes / 60.0))
	quit(1 if failed else 0)


## Plays the island for every seed; returns the estimated minutes to its first sun, or -1
## when no seed won one.
func _play_island(island: IslandDef, seeds: int) -> float:
	var won: int = 0
	var places_total: int = 0
	var picks_total: int = 0
	var weeks_total: int = 0
	var scores: PackedInt32Array = PackedInt32Array()
	var sun_counts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
	var started: int = Time.get_ticks_msec()
	for seed_value: int in range(1, seeds + 1):
		var run: RunState = RunState.new(island, seed_value)
		var player: GreedyPlayer = GreedyPlayer.new(seed_value * 13)
		player.play_out(run, 400)
		for action: RunAction in run.actions:
			if action.type == RunAction.Type.PLACE:
				places_total += 1
			elif action.type == RunAction.Type.PICK_PACK:
				picks_total += 1
		weeks_total += run.week + 1
		scores.append(run.score)
		sun_counts[run.suns()] += 1
		if run.suns() >= 1:
			won += 1
	var run_seconds: float = (
		(
			(places_total * PLACE_SECONDS + picks_total * PICK_SECONDS + weeks_total * WEEK_SECONDS)
			/ seeds
		)
		+ RUN_SECONDS
	)
	var run_minutes: float = run_seconds / 60.0
	var island_minutes: float = run_minutes * seeds / maxi(won, 1)
	scores.sort()
	var mean: int = 0
	for score: int in scores:
		mean += score
	mean /= seeds
	print(
		(
			(
				"BOT %s: %d of %d seeds won a sun (0/1/2/3 suns: %s), scores min %d median %d"
				+ " max %d mean %d, goals %s, mean placements %d, about %.0f min a run,"
				+ " %.0f min to a sun, %d ms"
			)
			% [
				island.id,
				won,
				seeds,
				str(Array(sun_counts)),
				scores[0],
				scores[seeds / 2],
				scores[seeds - 1],
				mean,
				str(Array(island.suns)),
				places_total / seeds,
				run_minutes,
				island_minutes,
				Time.get_ticks_msec() - started,
			]
		)
	)
	return island_minutes if won > 0 else -1.0

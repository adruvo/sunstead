extends SceneTree
## Plays every campaign island (or one, with --island=id) with GreedyPlayer for several
## seeds and prints per island the suns reached, scores, placements and sim time. It
## proves an island can be won and estimates its length; it does not prove fun.
## Run: tools\bot.cmd [seeds] [island]   Exit code 1 when an island is never won.


func _init() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var seeds: int = 6
	var value: String = DevTools.argument(arguments, "--seeds")
	if value.is_valid_int():
		seeds = maxi(value.to_int(), 1)
	var only: String = DevTools.argument(arguments, "--island")
	var failed: bool = false
	for id: StringName in Islands.CAMPAIGN:
		if not only.is_empty() and only != String(id):
			continue
		if not _play_island(Islands.by_id(id), seeds):
			failed = true
	quit(1 if failed else 0)


func _play_island(island: IslandDef, seeds: int) -> bool:
	var won: int = 0
	var places_total: int = 0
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
		scores.append(run.score)
		sun_counts[run.suns()] += 1
		if run.suns() >= 1:
			won += 1
	scores.sort()
	var mean: int = 0
	for score: int in scores:
		mean += score
	mean /= seeds
	print(
		(
			(
				"BOT %s: %d of %d seeds won a sun (0/1/2/3 suns: %s), scores min %d median %d"
				+ " max %d mean %d, goals %s, mean placements %d, %d ms"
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
				Time.get_ticks_msec() - started,
			]
		)
	)
	return won > 0

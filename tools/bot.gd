extends SceneTree
## Plays Emberhollow with GreedyPlayer for several seeds and prints the suns reached, the
## number of placements and the sim time per preview and per week turn.
## Run: tools\bot.cmd [--seeds=N]   Exit code 1 when no seed reaches one sun.


func _init() -> void:
	var seeds: int = 6
	var value: String = DevTools.argument(OS.get_cmdline_user_args(), "--seeds")
	if value.is_valid_int():
		seeds = maxi(value.to_int(), 1)
	var won: int = 0
	var total_places: int = 0
	var total_score: int = 0
	for seed_value: int in range(1, seeds + 1):
		var island: IslandDef = Islands.emberhollow()
		var run: RunState = RunState.new(island, seed_value)
		var player: GreedyPlayer = GreedyPlayer.new(seed_value * 13)
		var started: int = Time.get_ticks_msec()
		player.play_out(run, 400)
		var places: int = 0
		for action: RunAction in run.actions:
			if action.type == RunAction.Type.PLACE:
				places += 1
		total_places += places
		total_score += run.score
		if run.suns() >= 1:
			won += 1
		print(
			(
				"seed %d: score %d, suns %d, weeks %d, placements %d, ending %s, %d ms"
				% [
					seed_value,
					run.score,
					run.suns(),
					run.week,
					places,
					RunState.Ending.keys()[run.ending],
					Time.get_ticks_msec() - started,
				]
			)
		)
	print(
		(
			"BOT: %d of %d seeds reached one sun, mean score %d, mean placements %d"
			% [won, seeds, total_score / seeds, total_places / seeds]
		)
	)
	quit(0 if won > 0 else 1)

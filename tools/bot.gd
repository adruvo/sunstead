extends SceneTree
## Plays every campaign island (or one, with --island=id) with GreedyPlayer for several
## seeds and prints per island the suns reached, scores, placements and sim time. It
## proves an island can be won and estimates its length; it does not prove fun.
## Run: tools\bot.cmd [seeds] [island]   Exit code 1 when an island is never won or a
## seed stalls early (ends in week 1 or 2).
## tools\bot.cmd 100 generated plays that many generated endless islands instead (the
## seasons take turns) and the next 30 daily islands: each must pass IslandSurvey and the
## bot must play into its MIN_WEEKS-th week. Exit code 1 when one does not.
##
## Length model (docs/testing.md, "Campaign length"): a player spends PLACE_SECONDS on a
## placement (reading the fan and the sun clock, turning, trying spots), PICK_SECONDS on a
## pack, WEEK_SECONDS watching a week turn and RUN_SECONDS on loading and the results. An
## island takes as many runs as the bot needs on average for its first sun.

const PLACE_SECONDS: float = 40.0
const PICK_SECONDS: float = 12.0
const WEEK_SECONDS: float = 10.0
const RUN_SECONDS: float = 45.0
const MIN_WEEKS: int = 3
const DAILY_DAYS: int = 30
const EARLY_WEEKS: int = 2


func _init() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var seeds: int = 6
	var value: String = DevTools.argument(arguments, "--seeds")
	if value.is_valid_int():
		seeds = maxi(value.to_int(), 1)
	var only: String = DevTools.argument(arguments, "--island")
	if only == "generated":
		quit(0 if _play_generated(seeds) else 1)
		return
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
	var stalled: PackedInt32Array = PackedInt32Array()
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
		if is_early_stall(run):
			stalled.append(seed_value)
			print(
				(
					"BOT STALL %s seed %d: week %d, score %d"
					% [island.id, seed_value, run.week + 1, run.score]
				)
			)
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
				+ " %.0f min to a sun, %d early stalls, %d ms"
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
				stalled.size(),
				Time.get_ticks_msec() - started,
			]
		)
	)
	return island_minutes if won > 0 and stalled.is_empty() else -1.0


## A run that ended in its first two weeks because the hand ran out or nothing fits
## (balance.md "Early stall"): the island's fault, not the player's choice.
static func is_early_stall(run: RunState) -> bool:
	return run.phase == RunState.Phase.ENDED and run.week < EARLY_WEEKS and not run.is_last_week()


## Plays generated islands; true when every one passed.
func _play_generated(count: int) -> bool:
	var ids: Array[StringName] = []
	for index: int in count:
		var season: Seasons.Season = EndlessIslands.ALL[index % EndlessIslands.ALL.size()]
		ids.append(EndlessIslands.endless_id(season, index + 1))
	var first_day: int = int(Time.get_unix_time_from_datetime_string("2027-01-01T00:00:00"))
	for day: int in DAILY_DAYS:
		var date: Dictionary = Time.get_date_dict_from_unix_time(first_day + day * 86400)
		var year: int = date["year"]
		var month: int = date["month"]
		var day_of_month: int = date["day"]
		ids.append(EndlessIslands.daily_id(year, month, day_of_month))
	var failures: int = 0
	var weeks: PackedInt32Array = PackedInt32Array()
	var scores: PackedInt32Array = PackedInt32Array()
	var families: Dictionary[int, int] = {}
	var started: int = Time.get_ticks_msec()
	for id: StringName in ids:
		var island: IslandDef = Islands.by_id(id)
		var run: RunState = RunState.new(island, 7)
		var fault: IslandSurvey.Fault = IslandSurvey.fault(run.state.terrain)
		var seed_value: int = EndlessIslands.parse(id)["seed"]
		var family: int = IslandGenerator.family_of(seed_value)
		families[family] = families.get(family, 0) + 1
		GreedyPlayer.new(seed_value).play_out(run, 600)
		weeks.append(run.week + 1)
		scores.append(run.score)
		print("BOT %s: family %d, week %d, score %d" % [id, family, run.week + 1, run.score])
		if fault != IslandSurvey.Fault.NONE or run.week + 1 < MIN_WEEKS:
			failures += 1
			print("BOT FAIL %s: fault %d, week %d, score %d" % [id, fault, run.week + 1, run.score])
	weeks.sort()
	scores.sort()
	var last: int = ids.size() - 1
	print(
		(
			(
				"BOT generated: %d islands, %d failed, weeks min %d median %d max %d,"
				+ " scores min %d median %d max %d, families %s, %d ms"
			)
			% [
				ids.size(),
				failures,
				weeks[0],
				weeks[last / 2],
				weeks[last],
				scores[0],
				scores[last / 2],
				scores[last],
				str(families),
				Time.get_ticks_msec() - started,
			]
		)
	)
	return failures == 0

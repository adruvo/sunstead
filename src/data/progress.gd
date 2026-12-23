class_name Progress
extends RefCounted
## Typed access to the save data (see SaveMigrations for the shape), so views never touch
## raw keys. Every reader survives bad values from a hand-edited or damaged file.


## {best, suns, runs} of one island, zeros when it was never played.
static func island(data: Dictionary, id: String) -> Dictionary:
	var stored: Dictionary = _dict(_islands(data).get(id))
	return {
		"best": _int(stored.get("best")),
		"suns": _int(stored.get("suns")),
		"runs": _int(stored.get("runs")),
	}


static func best(data: Dictionary, id: String) -> int:
	return _int(island(data, id)["best"])


static func suns(data: Dictionary, id: String) -> int:
	return _int(island(data, id)["suns"])


## The campaign so far: islands with at least one sun, all suns won, buildings placed.
static func campaign_totals(data: Dictionary) -> Vector3i:
	var lit: int = 0
	var all_suns: int = 0
	for id: StringName in Islands.CAMPAIGN:
		var won: int = suns(data, String(id))
		all_suns += won
		if won > 0:
			lit += 1
	return Vector3i(lit, all_suns, stat(data, "placements"))


## Seed of the saved run, 0 when there is none.
static func run_seed(data: Dictionary) -> int:
	return _int(saved_run(data).get("seed"))


## Campaign island ids open to play, in the order they opened. The first island is always
## open.
static func unlocked(data: Dictionary) -> Array[String]:
	var result: Array[String] = [String(Islands.CAMPAIGN[0])]
	var raw: Variant = _dict(data.get("progress")).get("unlocked")
	if raw is Array:
		var list: Array = raw
		for item: Variant in list:
			if item is String and Islands.CAMPAIGN.has(StringName(str(item))):
				if not result.has(str(item)):
					result.append(str(item))
	return result


## Open and playable in this build (the demo plays only its own islands).
static func is_unlocked(data: Dictionary, id: String) -> bool:
	return unlocked(data).has(id) and Islands.in_build(StringName(id))


## Opens an island. True when it was closed before.
static func unlock(data: Dictionary, id: String) -> bool:
	var open: Array[String] = unlocked(data)
	if open.has(id) or not Islands.CAMPAIGN.has(StringName(id)):
		return false
	open.append(id)
	var progress: Dictionary = _dict(data.get("progress"))
	progress["unlocked"] = open
	data["progress"] = progress
	return true


## The island the player chose last (the select screen opens on it).
static func last_island(data: Dictionary) -> String:
	var raw: Variant = _dict(data.get("progress")).get("last_island")
	if raw is String and is_unlocked(data, str(raw)):
		return str(raw)
	var open: Array[String] = unlocked(data).filter(
		func(id: String) -> bool: return Islands.in_build(StringName(id))
	)
	return open[open.size() - 1]


static func set_last_island(data: Dictionary, id: String) -> void:
	var progress: Dictionary = _dict(data.get("progress"))
	progress["last_island"] = id
	data["progress"] = progress


## Records a finished run. Suns only ever go up; one sun opens the next island of this
## build and of the full game (a demo save that jumped from Willow Holm to Emberhollow opens
## Bellrock when it is carried into the full game).
## Returns true when it is a new best score.
static func record_run(data: Dictionary, id: String, score: int, reached: int) -> bool:
	var before: Dictionary = island(data, id)
	var old_best: int = _int(before["best"])
	var is_best: bool = score > old_best
	var progress: Dictionary = _dict(data.get("progress"))
	var islands: Dictionary = _islands(data)
	islands[id] = {
		"best": maxi(old_best, score),
		"suns": maxi(_int(before["suns"]), reached),
		"runs": _int(before["runs"]) + 1,
	}
	progress["islands"] = islands
	data["progress"] = progress
	if reached >= 1:
		for next: StringName in [
			Islands.next_of(StringName(id)), Islands.full_next_of(StringName(id))
		]:
			if next != &"":
				unlock(data, String(next))
	return is_best


## Best endless score of runs that started in a season, 0 when none.
static func endless_best(data: Dictionary, season: Seasons.Season) -> int:
	return _int(_endless(data).get(EndlessIslands.SEASON_WORDS[season]))


## Records a finished endless run by the season it started in. True for a new best.
static func record_endless(data: Dictionary, season: Seasons.Season, score: int) -> bool:
	var endless: Dictionary = _endless(data)
	var word: String = EndlessIslands.SEASON_WORDS[season]
	var is_best: bool = score > _int(endless.get(word))
	if is_best:
		endless[word] = score
	var progress: Dictionary = _dict(data.get("progress"))
	progress["endless"] = endless
	data["progress"] = progress
	return is_best


## The counted daily try: {day: daily island id or "", score, sent to the board}.
static func daily(data: Dictionary) -> Dictionary:
	var stored: Dictionary = _dict(data.get("daily"))
	var day: Variant = stored.get("day")
	return {
		"day": str(day) if day is String else "",
		"score": _int(stored.get("score")),
		"sent": stored.get("sent") == true,
	}


## True when the daily island of this id was played to its end (its try is counted).
static func daily_done(data: Dictionary, day: StringName) -> bool:
	return str(daily(data)["day"]) == String(day)


## Counts the try of a daily island with its score; it still has to reach the board.
static func record_daily(data: Dictionary, day: StringName, score: int) -> void:
	data["daily"] = {"day": String(day), "score": score, "sent": false}


static func mark_daily_sent(data: Dictionary, day: StringName) -> void:
	var stored: Dictionary = daily(data)
	if str(stored["day"]) == String(day):
		stored["sent"] = true
		data["daily"] = stored


## The run in progress: {island: String, seed: int, actions: Array} or {} when none.
static func saved_run(data: Dictionary) -> Dictionary:
	var run: Dictionary = _dict(data.get("run"))
	var island_id: Variant = run.get("island")
	var actions: Variant = run.get("actions")
	if not island_id is String or str(island_id).is_empty() or not actions is Array:
		return {}
	if not _is_number(run.get("seed")):
		return {}
	var list: Array = actions
	var clean: Array = []
	for action: Variant in list:
		if action is Dictionary:
			clean.append(action)
	return {"island": str(island_id), "seed": _int(run.get("seed")), "actions": clean}


## score is the run's score after these actions, kept so a daily try that is left can be
## counted without replaying it; loading always replays the actions.
static func set_run(
	data: Dictionary,
	island_id: String,
	run_seed_value: int,
	actions: Array[Dictionary],
	score: int = 0
) -> void:
	var stored: Array = []
	for action: Dictionary in actions:
		stored.append(action.duplicate(true))
	data["run"] = {"island": island_id, "seed": run_seed_value, "actions": stored, "score": score}


## Ends the open run before another replaces it. A daily try counts once it has started:
## leaving it records the score it had, to be sent from the menu.
static func leave_run(data: Dictionary) -> void:
	var id: StringName = StringName(str(saved_run(data).get("island", "")))
	if EndlessIslands.is_daily(id) and not daily_done(data, id):
		record_daily(data, id, _int(_dict(data.get("run")).get("score")))
	clear_run(data)


static func clear_run(data: Dictionary) -> void:
	data["run"] = {}


static func has_run(data: Dictionary) -> bool:
	return not saved_run(data).is_empty()


static func hint_seen(data: Dictionary, key: String) -> bool:
	return _hints(data).has(key)


static func mark_hint(data: Dictionary, key: String) -> void:
	var hints: Array = _hints(data)
	if not hints.has(key):
		hints.append(key)
	data["hints_seen"] = hints


static func reset_hints(data: Dictionary) -> void:
	data["hints_seen"] = []


static func stat(data: Dictionary, name: String) -> int:
	return _int(_dict(data.get("stats")).get(name))


static func add_stat(data: Dictionary, name: String, amount: int) -> void:
	var stats: Dictionary = _dict(data.get("stats"))
	stats[name] = _int(stats.get(name)) + amount
	data["stats"] = stats


static func _islands(data: Dictionary) -> Dictionary:
	return _dict(_dict(data.get("progress")).get("islands"))


static func _endless(data: Dictionary) -> Dictionary:
	return _dict(_dict(data.get("progress")).get("endless"))


static func _hints(data: Dictionary) -> Array:
	var raw: Variant = data.get("hints_seen")
	var clean: Array = []
	if raw is Array:
		var list: Array = raw
		for item: Variant in list:
			if item is String:
				clean.append(item)
	return clean


static func _dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		var dict: Dictionary = value
		return dict
	return {}


static func _is_number(value: Variant) -> bool:
	return value is int or value is float


static func _int(value: Variant) -> int:
	if _is_number(value):
		var number: float = value
		return int(number) if is_finite(number) else 0
	return 0

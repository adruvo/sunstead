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


## Island ids open to play, in the order they opened. The first island is always open.
static func unlocked(data: Dictionary) -> Array[String]:
	var result: Array[String] = [String(Islands.CAMPAIGN[0])]
	var raw: Variant = _dict(data.get("progress")).get("unlocked")
	if raw is Array:
		var list: Array = raw
		for item: Variant in list:
			if item is String and Islands.by_id(StringName(str(item))) != null:
				if not result.has(str(item)):
					result.append(str(item))
	return result


static func is_unlocked(data: Dictionary, id: String) -> bool:
	return unlocked(data).has(id)


## Opens an island. True when it was closed before.
static func unlock(data: Dictionary, id: String) -> bool:
	var open: Array[String] = unlocked(data)
	if open.has(id) or Islands.by_id(StringName(id)) == null:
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
	var open: Array[String] = unlocked(data)
	return open[open.size() - 1]


static func set_last_island(data: Dictionary, id: String) -> void:
	var progress: Dictionary = _dict(data.get("progress"))
	progress["last_island"] = id
	data["progress"] = progress


## Records a finished run. Suns only ever go up; one sun opens the next campaign island.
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
		var next: StringName = Islands.next_of(StringName(id))
		if next != &"":
			unlock(data, String(next))
	return is_best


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


static func set_run(
	data: Dictionary, island_id: String, run_seed_value: int, actions: Array[Dictionary]
) -> void:
	var stored: Array = []
	for action: Dictionary in actions:
		stored.append(action.duplicate(true))
	data["run"] = {"island": island_id, "seed": run_seed_value, "actions": stored}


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

class_name SaveMigrations
extends RefCounted
## Save format versions and the chain that upgrades old files step by step.
##
## To change the format: bump CURRENT_VERSION, add _vN_to_vN+1, call it from migrate(),
## add test/fixtures/save_vN+1.json and a test. Never edit an old step.
##
## v1: {version, progress: {islands: {id: {best, suns, runs}}}, run: {} or
##     {island, seed, actions}, hints_seen: [], stats: {placements, days_watched}}
## v2: the campaign. progress gains unlocked: [island ids open to play, in the order
##     they opened] and last_island: the island the player chose last. A v1 save (the
##     slice had Emberhollow only) keeps Emberhollow open and starts the campaign at the
##     first island.
## v3: endless and daily. progress gains endless: {spring, summer, autumn, winter: the
##     best score of endless runs started in that season}; daily: {day: the daily island
##     id of the counted try, score, sent: true once the score reached the board}.

const CURRENT_VERSION: int = 3
## The first campaign island, written out: an old step never follows later renames.
const V2_FIRST_ISLAND: String = "firstlight_skerry"


static func defaults() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"progress":
		{
			"islands": {},
			"unlocked": [V2_FIRST_ISLAND],
			"last_island": V2_FIRST_ISLAND,
			"endless": {"spring": 0, "summer": 0, "autumn": 0, "winter": 0},
		},
		"run": {},
		"daily": {"day": "", "score": 0, "sent": false},
		"hints_seen": [],
		"stats": {"placements": 0, "days_watched": 0},
	}


## Version stored in the data, 0 when missing or not a whole number.
static func version_of(data: Dictionary) -> int:
	var raw: Variant = data.get("version", 0)
	if raw is int:
		var whole: int = raw
		return whole
	if raw is float:
		var number: float = raw
		if number == floor(number):
			return int(number)
	return 0


static func can_migrate(data: Dictionary) -> bool:
	var version: int = version_of(data)
	return version >= 1 and version <= CURRENT_VERSION


## Returns data at CURRENT_VERSION with every missing key filled in, or an empty dictionary
## when the version is unknown (missing, zero, or newer than this build).
static func migrate(data: Dictionary) -> Dictionary:
	if not can_migrate(data):
		return {}
	var result: Dictionary = data.duplicate(true)
	if version_of(result) == 1:
		result = _v1_to_v2(result)
	if version_of(result) == 2:
		result = _v2_to_v3(result)
	result["version"] = CURRENT_VERSION
	return _fill_missing(result, defaults())


## The campaign arrives: the first island opens, and every island the slice played (and
## the island of an open run) stays open, so nobody loses Emberhollow.
static func _v1_to_v2(data: Dictionary) -> Dictionary:
	var progress: Dictionary = {}
	if data.get("progress") is Dictionary:
		progress = data["progress"]
	var unlocked: Array = [V2_FIRST_ISLAND]
	var islands: Variant = progress.get("islands")
	if islands is Dictionary:
		var played: Dictionary = islands
		for id: Variant in played:
			if id is String and not unlocked.has(id):
				unlocked.append(id)
	var run: Variant = data.get("run")
	if run is Dictionary:
		var open_run: Dictionary = run
		var island: Variant = open_run.get("island")
		if island is String and not str(island).is_empty() and not unlocked.has(island):
			unlocked.append(island)
	progress["unlocked"] = unlocked
	progress["last_island"] = unlocked[unlocked.size() - 1]
	data["progress"] = progress
	data["version"] = 2
	return data


## Endless and daily arrive with nothing played: no bests, no counted daily try.
static func _v2_to_v3(data: Dictionary) -> Dictionary:
	var progress: Dictionary = {}
	if data.get("progress") is Dictionary:
		progress = data["progress"]
	progress["endless"] = {"spring": 0, "summer": 0, "autumn": 0, "winter": 0}
	data["progress"] = progress
	data["daily"] = {"day": "", "score": 0, "sent": false}
	data["version"] = 3
	return data


## Adds keys that exist in the template but not in the data, and replaces values whose type
## does not match the template. Keeps everything else. The template must be a fresh
## defaults() copy, its values are moved into the data.
static func _fill_missing(data: Dictionary, template: Dictionary) -> Dictionary:
	for key: Variant in template:
		var wanted: Variant = template[key]
		if not data.has(key) or typeof(data[key]) != typeof(wanted):
			if not (_is_number(data.get(key)) and _is_number(wanted)):
				data[key] = wanted
				continue
		if data[key] is Dictionary and wanted is Dictionary:
			var child: Dictionary = data[key]
			var child_template: Dictionary = wanted
			data[key] = _fill_missing(child, child_template)
	return data


static func _is_number(value: Variant) -> bool:
	return value is int or value is float

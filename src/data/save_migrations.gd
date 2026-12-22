class_name SaveMigrations
extends RefCounted
## Save format versions and the chain that upgrades old files step by step.
##
## To change the format: bump CURRENT_VERSION, add _vN_to_vN+1, call it from migrate(),
## add test/fixtures/save_vN+1.json and a test. Never edit an old step.
##
## v1: {version, progress: {islands: {id: {best, suns, runs}}}, run: {} or
##     {island, seed, actions}, hints_seen: [], stats: {placements, days_watched}}

const CURRENT_VERSION: int = 1


static func defaults() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"progress": {"islands": {}},
		"run": {},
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
	result["version"] = CURRENT_VERSION
	return _fill_missing(result, defaults())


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

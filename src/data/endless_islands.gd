class_name EndlessIslands
extends RefCounted
## Endless and daily islands (docs/gdd.md, "Endless and daily"). An island is generated
## from a seed (IslandGenerator); the seasons turn through the year, three weeks each, and
## the run goes on until no building fits or the hand runs out below the next week. The
## id carries everything needed to build the island again:
## endless_<season>_<seed> for an endless island, daily_<yyyymmdd> for the island of a
## UTC day (its seed and first season come from the date).

const ENDLESS_PREFIX: String = "endless_"
const DAILY_PREFIX: String = "daily_"
const LATITUDE: float = 48.0
## Thirty days a week: three weeks make a season of the turning year.
const DAYS_PER_WEEK: int = 30
## Day of the year each season starts on (equinoxes and solstices).
const SEASON_DAYS: Dictionary[Seasons.Season, int] = {
	Seasons.Season.SPRING: 80,
	Seasons.Season.SUMMER: 172,
	Seasons.Season.AUTUMN: 266,
	Seasons.Season.WINTER: 355,
}
const SEASON_WORDS: Dictionary[Seasons.Season, String] = {
	Seasons.Season.SPRING: "spring",
	Seasons.Season.SUMMER: "summer",
	Seasons.Season.AUTUMN: "autumn",
	Seasons.Season.WINTER: "winter",
}
## Island names, GEN_NAME_01 to GEN_NAME_<NAME_COUNT> in the strings.
const NAME_COUNT: int = 32
const ALL: Array[Seasons.Season] = [
	Seasons.Season.SPRING, Seasons.Season.SUMMER, Seasons.Season.AUTUMN, Seasons.Season.WINTER
]
const WARM: Array[Seasons.Season] = [
	Seasons.Season.SPRING, Seasons.Season.SUMMER, Seasons.Season.AUTUMN
]
const BLOOM: Array[Seasons.Season] = [Seasons.Season.SPRING, Seasons.Season.SUMMER]
## Packs that may open a run, by its first season: each can reach the first week alone.
const STARTERS: Dictionary[Seasons.Season, Array] = {
	Seasons.Season.SPRING: [&"hearth", &"village", &"apiary", &"heights"],
	Seasons.Season.SUMMER: [&"hearth", &"village", &"nets", &"heights"],
	Seasons.Season.AUTUMN: [&"hearth", &"village", &"harvest", &"heights"],
	Seasons.Season.WINTER: [&"hearth", &"village", &"ice_harvest", &"heights"],
}


static func endless_id(season: Seasons.Season, seed_value: int) -> StringName:
	return StringName("%s%s_%d" % [ENDLESS_PREFIX, SEASON_WORDS[season], seed_value])


## The island "again" sails to: the same one, but endless sails to a new island (seed)
## that starts in the same season.
static func again_id(island: IslandDef, seed_value: int) -> StringName:
	if island.mode == IslandDef.Mode.ENDLESS:
		return endless_id(island.season, seed_value)
	return island.id


## The name key of a generated island seed.
static func name_key_of(seed_value: int) -> String:
	return "GEN_NAME_%02d" % (posmod(seed_value, NAME_COUNT) + 1)


## A fresh endless seed whose island is not named like the given island (today's daily,
## or the island just played), so two different islands never share a name on one screen.
static func roll_seed(avoid: StringName) -> int:
	var parsed: Dictionary = parse(avoid)
	var taken: int = -1
	if not parsed.is_empty():
		var avoid_seed: int = parsed["seed"]
		taken = posmod(avoid_seed, NAME_COUNT)
	var seed_value: int = randi_range(1, 999_999)
	while posmod(seed_value, NAME_COUNT) == taken:
		seed_value = randi_range(1, 999_999)
	return seed_value


## The daily island of a UTC date.
static func daily_id(year: int, month: int, day: int) -> StringName:
	return StringName("%s%04d%02d%02d" % [DAILY_PREFIX, year, month, day])


static func is_generated(id: StringName) -> bool:
	var text: String = String(id)
	return text.begins_with(ENDLESS_PREFIX) or text.begins_with(DAILY_PREFIX)


static func is_daily(id: StringName) -> bool:
	return String(id).begins_with(DAILY_PREFIX)


## The season a daily island starts in: the season of its date in the north.
static func season_of_month(month: int) -> Seasons.Season:
	if month >= 3 and month <= 5:
		return Seasons.Season.SPRING
	if month >= 6 and month <= 8:
		return Seasons.Season.SUMMER
	if month >= 9 and month <= 11:
		return Seasons.Season.AUTUMN
	return Seasons.Season.WINTER


## The island of a generated id, null when the id is not one.
static func make(id: StringName) -> IslandDef:
	var parsed: Dictionary = parse(id)
	if parsed.is_empty():
		return null
	var season: Seasons.Season = parsed["season"]
	var seed_value: int = parsed["seed"]
	var island: IslandDef = build(id, season, seed_value)
	if parsed["daily"]:
		island.mode = IslandDef.Mode.DAILY
	return island


## {season, seed, daily} of a generated id without building the island; {} for any other
## id.
static func parse(id: StringName) -> Dictionary:
	var text: String = String(id)
	if text.begins_with(DAILY_PREFIX):
		var date: String = text.trim_prefix(DAILY_PREFIX)
		if date.length() != 8 or not date.is_valid_int():
			return {}
		var year: int = date.substr(0, 4).to_int()
		var month: int = date.substr(4, 2).to_int()
		var day: int = date.substr(6, 2).to_int()
		if month < 1 or month > 12 or day < 1 or day > 31:
			return {}
		return {
			"season": season_of_month(month),
			"seed": SimRng.daily_seed(year, month, day),
			"daily": true,
		}
	if not text.begins_with(ENDLESS_PREFIX):
		return {}
	var parts: PackedStringArray = text.trim_prefix(ENDLESS_PREFIX).split("_")
	if parts.size() != 2 or not parts[1].is_valid_int():
		return {}
	var season: int = SEASON_WORDS.values().find(parts[0])
	if season < 0:
		return {}
	return {"season": season as Seasons.Season, "seed": parts[1].to_int(), "daily": false}


## A generated island starting in a season.
static func build(id: StringName, season: Seasons.Season, seed_value: int) -> IslandDef:
	var island: IslandDef = IslandDef.new(id)
	island.mode = IslandDef.Mode.ENDLESS
	island.recipe = IslandGenerator.recipe(seed_value)
	island.title_key = name_key_of(seed_value)
	island.season = season
	island.season_cycle = true
	island.view_heading = IslandGenerator.heading_for(island.recipe)
	island.latitude = LATITUDE
	island.first_day = SEASON_DAYS[season]
	island.days_per_week = DAYS_PER_WEEK
	island.weeks = 0
	island.kinds = Buildings.all()
	island.suns = PackedInt32Array()
	var rows: Array[Array] = packs()
	for row: Array in rows:
		var pack: PackDef = row[0]
		island.packs.append(pack)
	for each: Seasons.Season in ALL:
		var pool: PackedInt32Array = PackedInt32Array()
		for index: int in rows.size():
			var seasons: Array = rows[index][1]
			if seasons.has(each):
				pool.append(index)
		island.season_packs[each] = pool
	var starters: Array = STARTERS[season]
	for index: int in island.packs.size():
		if starters.has(island.packs[index].id):
			island.starter_packs.append(index)
	return island


## The full pack table: [pack, seasons it is offered in]. Vines, orchards, hives, glass and
## the sundial are not offered in winter, the ice house only in winter.
static func packs() -> Array[Array]:
	return [
		[PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1), ALL],
		[
			PackDef.new(&"village").with(Buildings.COTTAGE, 3).with(Buildings.DRYING_RACKS, 1).with(
				Buildings.MUSHROOM_SHED, 1
			),
			ALL
		],
		[
			PackDef.new(&"heights").with(Buildings.WATCHTOWER, 1).with(Buildings.WINDMILL, 1).with(
				Buildings.COTTAGE, 2
			),
			ALL
		],
		[
			PackDef.new(&"larder").with(Buildings.CELLAR, 2).with(Buildings.MUSHROOM_SHED, 2).with(
				Buildings.COTTAGE, 1
			),
			ALL
		],
		[
			(
				PackDef
				. new(&"nets")
				. with(Buildings.FISHING_HUT, 2)
				. with(Buildings.DRYING_RACKS, 1)
				. with(Buildings.COTTAGE, 1)
			),
			ALL
		],
		[
			(
				PackDef
				. new(&"harbour")
				. with(Buildings.LIGHTHOUSE, 1)
				. with(Buildings.FISHING_HUT, 2)
				. with(Buildings.COTTAGE, 1)
			),
			ALL
		],
		[
			(
				PackDef
				. new(&"harvest")
				. with(Buildings.VINEYARD, 2)
				. with(Buildings.DRYING_RACKS, 2)
				. with(Buildings.ORCHARD, 1)
			),
			WARM
		],
		[
			PackDef.new(&"orchard_row").with(Buildings.ORCHARD, 2).with(Buildings.VINEYARD, 1).with(
				Buildings.CELLAR, 1
			),
			WARM
		],
		[
			PackDef.new(&"apiary").with(Buildings.BEEHIVES, 2).with(Buildings.ORCHARD, 1).with(
				Buildings.COTTAGE, 2
			),
			BLOOM
		],
		[
			PackDef.new(&"glass").with(Buildings.GLASSHOUSE, 1).with(Buildings.COTTAGE, 2).with(
				Buildings.DRYING_RACKS, 1
			),
			BLOOM
		],
		[
			(
				PackDef
				. new(&"garden")
				. with(Buildings.SUNDIAL_GARDEN, 1)
				. with(Buildings.BEEHIVES, 1)
				. with(Buildings.COTTAGE, 2)
			),
			[Seasons.Season.SUMMER]
		],
		[
			(
				PackDef
				. new(&"ice_harvest")
				. with(Buildings.ICE_HOUSE, 2)
				. with(Buildings.COTTAGE, 3)
				. with(Buildings.WATCHTOWER, 1)
			),
			[Seasons.Season.WINTER]
		],
		[
			PackDef.new(&"cold_store").with(Buildings.ICE_HOUSE, 2).with(Buildings.CELLAR, 1).with(
				Buildings.MUSHROOM_SHED, 1
			),
			[Seasons.Season.WINTER]
		],
	]

class_name IslandDef
extends RefCounted
## One island of the game: its shape, its season, its packs and its goals. Campaign rows
## live in src/data/islands.gd; endless and daily islands are generated (EndlessIslands).

enum Mode { CAMPAIGN, ENDLESS, DAILY }

## Weeks of one season when the seasons cycle (endless and daily).
const WEEKS_PER_SEASON: int = 3

var id: StringName
var mode: Mode = Mode.CAMPAIGN
## Translation key of the name; empty means ISLAND_<ID>.
var title_key: String = ""
var recipe: IslandRecipe
var season: Seasons.Season = Seasons.Season.AUTUMN
## The tutorial island teaches with hints (src/game/onboarding.gd); others stay quiet.
var tutorial: bool = false
## Where the island sits on the season map of the island select screen, 0 to 1.
var map_spot: Vector2 = Vector2(0.5, 0.5)
## The camera heading (0 to 3, a quarter turn each) the island opens with, chosen so its
## landmark faces the player. View only.
var view_heading: int = 0
var latitude: float = 46.0
## Day of the year of the first week and the days between weeks.
var first_day: int = 265
var days_per_week: int = 9
## Weeks of the run. 0: no last week (endless and daily run until the player is stuck).
var weeks: int = 8
## True when the seasons turn during the run: WEEKS_PER_SEASON weeks each, from season on.
var season_cycle: bool = false
## Packs offered after the first offer, per season; a season without a row offers them all.
var season_packs: Dictionary[Seasons.Season, PackedInt32Array] = {}
var kinds: Array[BuildingKind] = []
var packs: Array[PackDef] = []
## Packs that may be offered first: each of them can reach the first threshold alone.
var starter_packs: PackedInt32Array = PackedInt32Array()
## Score totals for one, two and three suns.
var suns: PackedInt32Array = PackedInt32Array([80, 140, 200])
var first_threshold: int = 20
var threshold_step: int = 18
var threshold_growth: int = 6


func _init(island_id: StringName) -> void:
	id = island_id


func kind(building: StringName) -> BuildingKind:
	for candidate: BuildingKind in kinds:
		if candidate.id == building:
			return candidate
	return null


func day_of_week(week: int) -> int:
	return first_day + week * days_per_week


func sun_for_week(week: int) -> SunPath:
	return SunPath.new(latitude, SunPath.declination_for_day(day_of_week(week)))


func is_generated() -> bool:
	return mode != Mode.CAMPAIGN


func is_last_week(week: int) -> bool:
	return weeks > 0 and week >= weeks - 1


## The season a week falls in: the island's own, or the turning year when seasons cycle.
func season_of_week(week: int) -> Seasons.Season:
	if not season_cycle:
		return season
	var turns: int = maxi(week, 0) / WEEKS_PER_SEASON
	return posmod(int(season) + turns, Seasons.Season.size()) as Seasons.Season


## Indices into packs that a week's offer may draw from: the season's packs (endless) or
## every pack, without the packs that are held back until a later week (PackDef.from_week).
## Empty means every pack.
func offer_pool(week: int) -> PackedInt32Array:
	var pool: PackedInt32Array = season_packs.get(season_of_week(week), PackedInt32Array())
	if pool.is_empty():
		pool = PackedInt32Array(range(packs.size()))
	var open: PackedInt32Array = PackedInt32Array()
	for index: int in pool:
		if packs[index].earliest_week <= week:
			open.append(index)
	return open


## Score needed to finish a week (0-based). The last week has no threshold: it lasts until
## the hand is empty.
func threshold(week: int) -> int:
	if is_last_week(week):
		return -1
	var value: int = first_threshold
	for step: int in week:
		value += threshold_step + threshold_growth * step
	return value


func suns_for(score: int) -> int:
	var count: int = 0
	for goal: int in suns:
		if score >= goal:
			count += 1
	return count


func name_key() -> String:
	return title_key if not title_key.is_empty() else "ISLAND_" + String(id).to_upper()


## One line about the island's shape and what it teaches.
func lesson_key() -> String:
	return "LESSON_" + String(id).to_upper()

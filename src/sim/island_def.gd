class_name IslandDef
extends RefCounted
## One island of the game: its shape, its season, its packs and its goals. Rows live in
## src/data/islands.gd.

var id: StringName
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
var weeks: int = 8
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


## Score needed to finish a week (0-based). The last week has no threshold: it lasts until
## the hand is empty.
func threshold(week: int) -> int:
	if week >= weeks - 1:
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
	return "ISLAND_" + String(id).to_upper()


## One line about the island's shape and what it teaches.
func lesson_key() -> String:
	return "LESSON_" + String(id).to_upper()

class_name WinterIslands
extends RefCounted
## The winter islands (docs/gdd.md, "Campaign islands"): the lowest sun of the year, long
## blue shadows over snow. Shade is easy to find and sun is precious. Sun goals are tuned
## with tools/bot.gd.

## Winter: from late November over the solstice into January (declination -20 to -23
## and back up). Days past 365 run into the new year.
const FIRST_DAY: int = 328
const DAYS_PER_WEEK: int = 9
## The buildings that make sense in snow: no vines, orchards, hives, glass or sundials.
const KINDS: Array[StringName] = [
	Buildings.COTTAGE,
	Buildings.DRYING_RACKS,
	Buildings.CELLAR,
	Buildings.MUSHROOM_SHED,
	Buildings.WATCHTOWER,
	Buildings.WINDMILL,
	Buildings.CHAPEL,
	Buildings.FISHING_HUT,
	Buildings.LIGHTHOUSE,
	Buildings.ICE_HOUSE,
]


## A round island with a frozen lake in the middle and a waterfall frozen on the crag of
## its western ridge. The lake takes the middle; the village rings it, and huts on the ice
## edge fish through holes.
static func frostmere() -> IslandDef:
	var island: IslandDef = IslandDef.new(Islands.FROSTMERE)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.seed_value = 97
	recipe.centre = Vector2(15.0, 15.5)
	recipe.radius = 11.6
	recipe.wobble = 0.4
	recipe.base_height = 0.6
	recipe.add_hill(Vector2(15.0, 16.0), 5.2, -1.55)
	recipe.add_ridge(Vector2(6.0, 8.5), Vector2(7.0, 20.0), 2.6, 1.5)
	recipe.add_ridge(Vector2(9.0, 7.0), Vector2(19.0, 6.5), 2.0, 0.7)
	recipe.add_hill(Vector2(22.5, 21.0), 3.0, 0.6)
	recipe.add_landmark(Landmarks.FROZEN_FALLS, Vector2i(5, 15), 0)
	recipe.add_pines(Vector2(7.5, 9.0), 2.4, 7)
	recipe.add_pines(Vector2(21.5, 9.0), 2.0, 5)
	recipe.add_grove(Vector2(9.5, 22.0), 2.0, 4)
	recipe.add_pines(Vector2(23.5, 21.5), 1.6, 3)
	recipe.add_rocks(Vector2(6.5, 12.0), 1.4, 3)
	recipe.add_rocks(Vector2(19.0, 24.0), 1.6, 2)
	island.recipe = recipe
	island.season = Seasons.Season.WINTER
	island.map_spot = Vector2(0.8, 0.24)
	island.latitude = 50.0
	island.first_day = FIRST_DAY
	island.days_per_week = DAYS_PER_WEEK
	island.weeks = 7
	island.kinds = Islands.kinds_of(KINDS)
	island.packs = [
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1),
		PackDef.new(&"ice_harvest").with(Buildings.ICE_HOUSE, 2).with(Buildings.COTTAGE, 3).with(
			Buildings.WATCHTOWER, 1
		),
		PackDef.new(&"ice_fishing").with(Buildings.FISHING_HUT, 2).with(Buildings.COTTAGE, 1).with(
			Buildings.DRYING_RACKS, 1
		),
		PackDef.new(&"larder").with(Buildings.CELLAR, 2).with(Buildings.MUSHROOM_SHED, 2).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"heights").with(Buildings.WATCHTOWER, 1).with(Buildings.WINDMILL, 1).with(
			Buildings.COTTAGE, 2
		),
		PackDef.new(&"cold_store").with(Buildings.ICE_HOUSE, 2).with(Buildings.CELLAR, 1).with(
			Buildings.MUSHROOM_SHED, 1
		),
	]
	# The low sun makes a cold start: an easier first week, and no fishing pack first.
	island.first_threshold = 16
	island.starter_packs = PackedInt32Array([0, 1, 4])
	island.suns = PackedInt32Array([235, 290, 320])
	return island


## A thin ring of land around a frozen lagoon, with a sea cove biting in from the east and
## an old rock arch hung with lanterns on its south side. Every building stands near water;
## the arch throws a shadow with a hole in it.
static func lantern_key() -> IslandDef:
	var island: IslandDef = IslandDef.new(Islands.LANTERN_KEY)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.seed_value = 109
	recipe.centre = Vector2(15.0, 15.0)
	recipe.radius = 12.2
	recipe.wobble = 0.3
	recipe.base_height = 0.62
	recipe.add_hill(Vector2(15.5, 14.5), 7.4, -2.3)
	recipe.add_hill(Vector2(25.5, 13.5), 3.4, -2.0)
	recipe.add_hill(Vector2(8.0, 10.0), 3.2, 0.9)
	recipe.add_hill(Vector2(19.0, 24.0), 2.6, 0.45)
	recipe.add_landmark(Landmarks.LANTERN_ARCH, Vector2i(12, 24), 0)
	recipe.add_pines(Vector2(7.0, 9.0), 2.2, 6)
	recipe.add_grove(Vector2(22.5, 6.5), 1.8, 3)
	recipe.add_pines(Vector2(6.5, 19.0), 1.8, 3)
	recipe.add_rocks(Vector2(21.0, 23.5), 1.4, 2)
	recipe.add_rocks(Vector2(15.0, 4.5), 1.4, 2)
	island.recipe = recipe
	island.season = Seasons.Season.WINTER
	island.map_spot = Vector2(0.9, 0.5)
	island.latitude = 51.0
	island.first_day = FIRST_DAY + DAYS_PER_WEEK
	island.days_per_week = DAYS_PER_WEEK
	island.weeks = 8
	island.kinds = Islands.kinds_of(KINDS)
	island.packs = [
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1),
		PackDef.new(&"nets").with(Buildings.FISHING_HUT, 2).with(Buildings.DRYING_RACKS, 1).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"harbour").with(Buildings.LIGHTHOUSE, 1).with(Buildings.FISHING_HUT, 2),
		PackDef.new(&"ice_harvest").with(Buildings.ICE_HOUSE, 2).with(Buildings.COTTAGE, 3).with(
			Buildings.WATCHTOWER, 1
		),
		PackDef.new(&"larder").with(Buildings.CELLAR, 2).with(Buildings.MUSHROOM_SHED, 2).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"heights").with(Buildings.WATCHTOWER, 1).with(Buildings.WINDMILL, 1).with(
			Buildings.COTTAGE, 2
		),
	]
	island.starter_packs = PackedInt32Array([0, 1, 3])
	island.suns = PackedInt32Array([240, 295, 335])
	return island


## The year's lowest sun, far north: a crowded hilltop under a great fir hung with
## lanterns. At noon the sun barely clears the trees; everything throws a shadow across
## half the island, and only the top of the hill sees the whole day.
static func longnight() -> IslandDef:
	var island: IslandDef = IslandDef.new(Islands.LONGNIGHT)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.seed_value = 127
	recipe.centre = Vector2(14.0, 15.0)
	recipe.radius = 9.4
	recipe.wobble = 0.45
	recipe.base_height = 0.6
	recipe.add_land(Vector2(22.5, 8.0), Vector2(5.2, 2.6), Vector2(1.0, -0.7), 0.6)
	recipe.add_land(Vector2(21.0, 22.5), Vector2(3.6, 2.2), Vector2(1.0, 0.5), 0.5)
	recipe.add_hill(Vector2(14.5, 14.0), 7.0, 2.4)
	recipe.add_ridge(Vector2(7.0, 17.0), Vector2(11.0, 22.5), 2.0, 0.8)
	recipe.add_landmark(Landmarks.YULE_FIR, Vector2i(14, 13), 0)
	recipe.add_pines(Vector2(10.0, 10.0), 2.4, 7)
	recipe.add_pines(Vector2(19.5, 10.5), 2.0, 5)
	recipe.add_grove(Vector2(9.0, 20.0), 1.8, 3)
	recipe.add_pines(Vector2(20.0, 19.0), 1.6, 3)
	recipe.add_rocks(Vector2(16.5, 11.0), 1.2, 3)
	recipe.add_rocks(Vector2(12.0, 17.5), 1.2, 2)
	island.recipe = recipe
	island.season = Seasons.Season.WINTER
	island.map_spot = Vector2(0.8, 0.77)
	island.latitude = 56.0
	island.first_day = 340
	island.days_per_week = 6
	island.weeks = 8
	island.kinds = Islands.kinds_of(KINDS)
	island.packs = [
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1),
		PackDef.new(&"heights").with(Buildings.WATCHTOWER, 1).with(Buildings.WINDMILL, 1).with(
			Buildings.COTTAGE, 2
		),
		(
			PackDef
			. new(&"larder")
			. from_week(2)
			. with(Buildings.CELLAR, 2)
			. with(Buildings.MUSHROOM_SHED, 2)
			. with(Buildings.COTTAGE, 1)
		),
		PackDef.new(&"cold_store").with(Buildings.ICE_HOUSE, 2).with(Buildings.CELLAR, 1).with(
			Buildings.MUSHROOM_SHED, 1
		),
		PackDef.new(&"village").with(Buildings.COTTAGE, 3).with(Buildings.DRYING_RACKS, 1).with(
			Buildings.MUSHROOM_SHED, 1
		),
		PackDef.new(&"mills").with(Buildings.WINDMILL, 2).with(Buildings.COTTAGE, 2),
	]
	# Under the lowest sun a shade pack alone must still carry the first week.
	island.first_threshold = 14
	island.starter_packs = PackedInt32Array([0, 1, 3])
	island.suns = PackedInt32Array([220, 280, 330])
	return island

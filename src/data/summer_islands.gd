class_name SummerIslands
extends RefCounted
## The summer islands (docs/gdd.md, "Campaign islands"): a high sun and short shadows,
## shade is rare. Fishing huts, the lighthouse and the sundial garden arrive. Sun goals
## are tuned with tools/bot.gd.

## Summer: from late May over midsummer (declination +20, +23.4, then +14).
const FIRST_DAY: int = 140
const DAYS_PER_WEEK: int = 11


## A long low island of salt meadow and beaches, an old wreck on the south sand: room for
## fishing huts along the whole shore. The lighthouse counts them.
static func saltmeadow() -> IslandDef:
	var island: IslandDef = IslandDef.new(Islands.SALTMEADOW)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.seed_value = 41
	recipe.centre = Vector2(15.0, 14.5)
	recipe.radius = 5.5
	recipe.wobble = 0.3
	recipe.base_height = 0.36
	recipe.noise_height = 0.08
	recipe.add_land(Vector2(8.0, 15.5), Vector2(7.0, 3.6), Vector2(1.0, 0.25), 0.8)
	recipe.add_land(Vector2(22.0, 13.5), Vector2(7.0, 4.2), Vector2(1.0, -0.2), 1.0)
	recipe.add_land(Vector2(14.0, 19.0), Vector2(5.0, 2.0), Vector2(1.0, 0.0), 0.45)
	recipe.add_hill(Vector2(21.0, 12.5), 3.4, 0.45)
	recipe.add_hill(Vector2(10.0, 15.0), 3.0, -0.12)
	recipe.add_landmark(Landmarks.WRECK, Vector2i(12, 19), 0)
	recipe.add_grove(Vector2(21.5, 11.5), 1.6, 3)
	recipe.add_rocks(Vector2(3.0, 15.0), 1.4, 3)
	recipe.add_rocks(Vector2(27.0, 12.5), 1.4, 2)
	island.recipe = recipe
	island.season = Seasons.Season.SUMMER
	island.map_spot = Vector2(0.33, 0.24)
	island.latitude = 47.0
	island.first_day = FIRST_DAY
	island.days_per_week = DAYS_PER_WEEK
	island.weeks = 7
	island.kinds = Islands.kinds_of(
		[
			Buildings.COTTAGE,
			Buildings.VINEYARD,
			Buildings.DRYING_RACKS,
			Buildings.ORCHARD,
			Buildings.BEEHIVES,
			Buildings.GLASSHOUSE,
			Buildings.CHAPEL,
			Buildings.FISHING_HUT,
			Buildings.LIGHTHOUSE
		]
	)
	island.packs = [
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1),
		PackDef.new(&"nets").with(Buildings.FISHING_HUT, 2).with(Buildings.DRYING_RACKS, 1).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"harbour").with(Buildings.LIGHTHOUSE, 1).with(Buildings.FISHING_HUT, 2),
		PackDef.new(&"field").with(Buildings.VINEYARD, 1).with(Buildings.DRYING_RACKS, 2),
		PackDef.new(&"glass").with(Buildings.GLASSHOUSE, 2).with(Buildings.BEEHIVES, 1),
		PackDef.new(&"apiary").with(Buildings.BEEHIVES, 2).with(Buildings.ORCHARD, 1).with(
			Buildings.COTTAGE, 1
		),
	]
	# Harbour alone (a lighthouse and two huts) must carry the first week.
	island.first_threshold = 16
	island.starter_packs = PackedInt32Array([0, 1, 2])
	island.suns = PackedInt32Array([140, 205, 260])
	return island


## Two halves joined by a sand bar with the tide stone on it. The west half is a hill that
## shades the bar in the evening; the east half is flat and open, where a sundial works.
static func hightide_isle() -> IslandDef:
	var island: IslandDef = IslandDef.new(Islands.HIGHTIDE_ISLE)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.seed_value = 53
	recipe.centre = Vector2(15.0, 15.5)
	recipe.radius = 1.6
	recipe.wobble = 0.2
	recipe.base_height = 0.5
	recipe.add_land(Vector2(8.0, 14.5), Vector2(6.2, 5.6), Vector2(1.0, 0.3), 1.0)
	recipe.add_land(Vector2(22.5, 16.0), Vector2(6.6, 6.0), Vector2(1.0, -0.25), 0.9)
	recipe.add_land(Vector2(15.0, 15.5), Vector2(4.5, 1.3), Vector2(1.0, 0.05), 0.3)
	recipe.add_hill(Vector2(8.0, 13.5), 4.0, 1.5)
	recipe.add_landmark(Landmarks.TIDE_STONE, Vector2i(15, 15), 0)
	recipe.add_pines(Vector2(7.0, 12.0), 1.8, 5)
	recipe.add_grove(Vector2(24.5, 13.0), 1.6, 3)
	recipe.add_rocks(Vector2(12.5, 17.5), 1.2, 2)
	recipe.add_rocks(Vector2(26.5, 19.0), 1.4, 2)
	island.recipe = recipe
	island.season = Seasons.Season.SUMMER
	island.map_spot = Vector2(0.42, 0.5)
	island.latitude = 46.0
	island.first_day = FIRST_DAY
	island.days_per_week = DAYS_PER_WEEK
	island.weeks = 8
	island.kinds = Islands.kinds_of(
		[
			Buildings.COTTAGE,
			Buildings.VINEYARD,
			Buildings.DRYING_RACKS,
			Buildings.ORCHARD,
			Buildings.BEEHIVES,
			Buildings.GLASSHOUSE,
			Buildings.CELLAR,
			Buildings.MUSHROOM_SHED,
			Buildings.CHAPEL,
			Buildings.FISHING_HUT,
			Buildings.LIGHTHOUSE,
			Buildings.SUNDIAL_GARDEN
		]
	)
	island.packs = [
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1),
		PackDef.new(&"courtyard").with(Buildings.SUNDIAL_GARDEN, 2).with(Buildings.COTTAGE, 2),
		PackDef.new(&"nets").with(Buildings.FISHING_HUT, 2).with(Buildings.DRYING_RACKS, 1).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"harbour").with(Buildings.LIGHTHOUSE, 1).with(Buildings.FISHING_HUT, 2),
		PackDef.new(&"larder").with(Buildings.CELLAR, 2).with(Buildings.MUSHROOM_SHED, 2).with(
			Buildings.CHAPEL, 1
		),
		PackDef.new(&"glass").with(Buildings.GLASSHOUSE, 2).with(Buildings.BEEHIVES, 1),
		PackDef.new(&"harvest").with(Buildings.VINEYARD, 2).with(Buildings.DRYING_RACKS, 2).with(
			Buildings.ORCHARD, 1
		),
	]
	island.starter_packs = PackedInt32Array([0, 1, 2])
	island.suns = PackedInt32Array([160, 240, 300])
	island.first_threshold = 16
	island.threshold_step = 16
	island.threshold_growth = 5
	return island


## A round island under one tall fell with a stone ring on its top. Windmills and towers
## want the heights; shade lovers hide on the north side behind the fell.
static func lark_fell() -> IslandDef:
	var island: IslandDef = IslandDef.new(Islands.LARK_FELL)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.seed_value = 61
	recipe.centre = Vector2(16.0, 16.5)
	recipe.radius = 9.4
	recipe.wobble = 0.45
	recipe.base_height = 0.5
	recipe.add_land(Vector2(8.0, 9.0), Vector2(5.0, 3.0), Vector2(1.0, 0.9), 0.9)
	recipe.add_land(Vector2(25.0, 21.0), Vector2(3.8, 2.4), Vector2(1.0, -0.5), 0.7)
	recipe.add_hill(Vector2(14.5, 14.0), 6.4, 3.4)
	recipe.add_hill(Vector2(20.0, 20.0), 3.0, -0.12)
	recipe.add_landmark(Landmarks.STONE_RING, Vector2i(13, 12), 0)
	recipe.add_pines(Vector2(13.0, 8.0), 2.4, 6)
	recipe.add_grove(Vector2(7.0, 18.0), 2.0, 4)
	recipe.add_grove(Vector2(22.0, 9.0), 1.8, 3)
	recipe.add_rocks(Vector2(18.5, 12.0), 1.6, 3)
	recipe.add_rocks(Vector2(10.0, 15.5), 1.4, 2)
	island.recipe = recipe
	island.season = Seasons.Season.SUMMER
	island.map_spot = Vector2(0.32, 0.77)
	island.latitude = 48.0
	island.first_day = FIRST_DAY
	island.days_per_week = DAYS_PER_WEEK
	island.weeks = 8
	island.kinds = Buildings.all()
	island.packs = [
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1),
		PackDef.new(&"heights").with(Buildings.WATCHTOWER, 1).with(Buildings.WINDMILL, 1).with(
			Buildings.COTTAGE, 2
		),
		PackDef.new(&"courtyard").with(Buildings.SUNDIAL_GARDEN, 2).with(Buildings.COTTAGE, 2),
		(
			PackDef
			. new(&"larder")
			. from_week(2)
			. with(Buildings.CELLAR, 2)
			. with(Buildings.MUSHROOM_SHED, 2)
			. with(Buildings.COTTAGE, 1)
		),
		PackDef.new(&"harvest").with(Buildings.VINEYARD, 2).with(Buildings.DRYING_RACKS, 2).with(
			Buildings.ORCHARD, 1
		),
		PackDef.new(&"nets").with(Buildings.FISHING_HUT, 2).with(Buildings.DRYING_RACKS, 1).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"glass").with(Buildings.GLASSHOUSE, 2).with(Buildings.BEEHIVES, 1),
	]
	island.starter_packs = PackedInt32Array([0, 1, 2])
	island.suns = PackedInt32Array([170, 260, 330])
	return island

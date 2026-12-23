class_name AutumnIslands
extends RefCounted
## The autumn islands (docs/gdd.md, "Campaign islands"): the sun sinks every week and the
## shadows grow long and golden. Sun goals are tuned with tools/bot.gd.

## Autumn: the sun sinks from declination 0 to -20.
const FIRST_DAY: int = 265
const DAYS_PER_WEEK: int = 9


## A bowl valley under a western ridge. Autumn: the sun sinks every week, the ridge and
## the trees on it throw long shade over the valley in the evening.
static func emberhollow() -> IslandDef:
	var island: IslandDef = IslandDef.new(Islands.EMBERHOLLOW)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.size = Vector2i(30, 30)
	recipe.seed_value = 7
	recipe.centre = Vector2(15.0, 15.5)
	recipe.radius = 12.6
	recipe.wobble = 0.4
	recipe.base_height = 0.55
	recipe.add_ridge(Vector2(6.5, 9.0), Vector2(8.0, 22.0), 3.4, 2.0)
	recipe.add_ridge(Vector2(9.0, 6.0), Vector2(15.0, 5.0), 2.2, 0.9)
	recipe.add_hill(Vector2(22.5, 18.5), 3.2, 1.0)
	recipe.add_hill(Vector2(15.0, 16.0), 5.0, -0.12)
	recipe.add_grove(Vector2(7.5, 13.0), 2.8, 7)
	recipe.add_pines(Vector2(7.0, 19.5), 2.4, 7)
	recipe.add_pines(Vector2(12.5, 5.0), 2.0, 4)
	recipe.add_grove(Vector2(23.0, 19.5), 2.0, 4)
	recipe.add_grove(Vector2(17.0, 23.5), 2.5, 3)
	recipe.add_rocks(Vector2(5.0, 16.5), 2.0, 3)
	recipe.add_rocks(Vector2(21.0, 8.5), 2.0, 2)
	island.recipe = recipe
	island.season = Seasons.Season.AUTUMN
	island.map_spot = Vector2(0.56, 0.77)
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
			Buildings.CELLAR,
			Buildings.MUSHROOM_SHED,
			Buildings.WATCHTOWER,
			Buildings.WINDMILL,
			Buildings.CHAPEL
		]
	)
	island.packs = [
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1),
		PackDef.new(&"harvest").with(Buildings.VINEYARD, 2).with(Buildings.DRYING_RACKS, 2).with(
			Buildings.ORCHARD, 1
		),
		PackDef.new(&"larder").with(Buildings.CELLAR, 2).with(Buildings.MUSHROOM_SHED, 2).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"heights").with(Buildings.WATCHTOWER, 1).with(Buildings.WINDMILL, 1).with(
			Buildings.COTTAGE, 2
		),
		PackDef.new(&"orchard_row").with(Buildings.ORCHARD, 2).with(Buildings.VINEYARD, 1).with(
			Buildings.CELLAR, 1
		),
		PackDef.new(&"village").with(Buildings.COTTAGE, 3).with(Buildings.DRYING_RACKS, 1).with(
			Buildings.MUSHROOM_SHED, 1
		),
	]
	island.starter_packs = PackedInt32Array([0, 1, 5])
	island.suns = PackedInt32Array([150, 230, 300])
	island.first_threshold = 20
	island.threshold_step = 18
	island.threshold_growth = 6
	return island


## A narrow peninsula of orchards running out to the north-east, with the cider mill at
## its root: little room, every orchard shades its neighbour.
static func cider_point() -> IslandDef:
	var island: IslandDef = IslandDef.new(Islands.CIDER_POINT)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.seed_value = 71
	recipe.centre = Vector2(10.0, 19.5)
	recipe.radius = 6.4
	recipe.wobble = 0.35
	recipe.base_height = 0.55
	recipe.add_land(Vector2(18.5, 12.0), Vector2(9.0, 3.2), Vector2(1.0, -0.75), 0.9)
	recipe.add_land(Vector2(25.0, 6.0), Vector2(2.6, 2.0), Vector2(1.0, -0.5), 0.6)
	recipe.add_hill(Vector2(7.5, 21.5), 3.6, 1.1)
	recipe.add_ridge(Vector2(14.0, 15.5), Vector2(22.5, 8.5), 1.6, 0.5)
	recipe.add_landmark(Landmarks.CIDER_MILL, Vector2i(12, 16), 0)
	recipe.add_grove(Vector2(8.5, 15.5), 2.0, 5)
	recipe.add_grove(Vector2(19.5, 11.0), 1.4, 2)
	recipe.add_pines(Vector2(6.0, 23.0), 1.8, 4)
	recipe.add_rocks(Vector2(26.0, 5.0), 1.2, 3)
	island.recipe = recipe
	island.season = Seasons.Season.AUTUMN
	island.map_spot = Vector2(0.66, 0.5)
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
			Buildings.CELLAR,
			Buildings.MUSHROOM_SHED,
			Buildings.WINDMILL,
			Buildings.CHAPEL,
			Buildings.FISHING_HUT,
			Buildings.LIGHTHOUSE
		]
	)
	island.packs = [
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1),
		PackDef.new(&"orchard_row").with(Buildings.ORCHARD, 2).with(Buildings.VINEYARD, 1).with(
			Buildings.CELLAR, 1
		),
		PackDef.new(&"press").with(Buildings.ORCHARD, 2).with(Buildings.WINDMILL, 1).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"nets").with(Buildings.FISHING_HUT, 2).with(Buildings.DRYING_RACKS, 1).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"harbour").with(Buildings.LIGHTHOUSE, 1).with(Buildings.FISHING_HUT, 2),
		(
			PackDef
			. new(&"larder")
			. from_week(2)
			. with(Buildings.CELLAR, 2)
			. with(Buildings.MUSHROOM_SHED, 2)
			. with(Buildings.COTTAGE, 1)
		),
	]
	island.starter_packs = PackedInt32Array([0, 1, 2])
	island.suns = PackedInt32Array([140, 210, 270])
	return island


## High cliffs on the west and two sea stacks off them, one crowded with rooks' nests:
## in the evening they throw long shade over the whole island.
static func rookstack() -> IslandDef:
	var island: IslandDef = IslandDef.new(Islands.ROOKSTACK)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.seed_value = 83
	recipe.centre = Vector2(17.0, 15.5)
	recipe.radius = 8.6
	recipe.wobble = 0.5
	recipe.base_height = 0.9
	recipe.add_land(Vector2(19.5, 22.0), Vector2(5.0, 3.0), Vector2(1.0, 0.3), 0.7)
	recipe.add_land(Vector2(21.0, 8.0), Vector2(4.6, 2.8), Vector2(1.0, -0.4), 0.8)
	recipe.add_ridge(Vector2(10.5, 9.0), Vector2(11.0, 21.5), 2.4, 2.4)
	recipe.add_hill(Vector2(20.0, 15.0), 4.0, -0.2)
	recipe.add_landmark(Landmarks.ROOKERY_STACK, Vector2i(7, 13), 0)
	recipe.add_landmark(Landmarks.SEA_STACK, Vector2i(8, 19), 0)
	recipe.add_pines(Vector2(11.0, 12.0), 2.0, 5)
	recipe.add_grove(Vector2(22.0, 19.5), 1.8, 4)
	recipe.add_rocks(Vector2(9.5, 18.5), 1.4, 3)
	recipe.add_rocks(Vector2(24.0, 7.5), 1.4, 2)
	island.recipe = recipe
	island.season = Seasons.Season.AUTUMN
	island.map_spot = Vector2(0.56, 0.24)
	island.latitude = 49.0
	island.first_day = FIRST_DAY + DAYS_PER_WEEK * 2
	island.days_per_week = DAYS_PER_WEEK
	island.weeks = 8
	island.kinds = Islands.kinds_of(
		[
			Buildings.COTTAGE,
			Buildings.VINEYARD,
			Buildings.DRYING_RACKS,
			Buildings.ORCHARD,
			Buildings.CELLAR,
			Buildings.MUSHROOM_SHED,
			Buildings.WATCHTOWER,
			Buildings.WINDMILL,
			Buildings.CHAPEL,
			Buildings.FISHING_HUT,
			Buildings.LIGHTHOUSE
		]
	)
	island.packs = [
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1),
		PackDef.new(&"larder").with(Buildings.CELLAR, 2).with(Buildings.MUSHROOM_SHED, 2).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"heights").with(Buildings.WATCHTOWER, 1).with(Buildings.WINDMILL, 1).with(
			Buildings.COTTAGE, 2
		),
		PackDef.new(&"nets").with(Buildings.FISHING_HUT, 2).with(Buildings.DRYING_RACKS, 1).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"harbour").with(Buildings.LIGHTHOUSE, 1).with(Buildings.FISHING_HUT, 2),
		PackDef.new(&"village").with(Buildings.COTTAGE, 3).with(Buildings.DRYING_RACKS, 1).with(
			Buildings.MUSHROOM_SHED, 1
		),
		PackDef.new(&"harvest").with(Buildings.VINEYARD, 2).with(Buildings.DRYING_RACKS, 2).with(
			Buildings.ORCHARD, 1
		),
	]
	island.starter_packs = PackedInt32Array([0, 3, 5])
	island.suns = PackedInt32Array([200, 270, 300])
	island.first_threshold = 14
	island.threshold_step = 14
	island.threshold_growth = 5
	return island

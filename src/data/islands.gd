class_name Islands
extends RefCounted
## The hand-shaped campaign islands, in campaign order. Each is data: a shape recipe, a
## landmark, a season calendar, a pack table and sun goals (docs/gdd.md, "Campaign
## islands"). Sun goals are tuned with tools/bot.gd.

const FIRSTLIGHT_SKERRY: StringName = &"firstlight_skerry"
const WILLOW_HOLM: StringName = &"willow_holm"
const BELLROCK: StringName = &"bellrock"
const EMBERHOLLOW: StringName = &"emberhollow"
## Campaign order: finishing one (one sun) opens the next.
const CAMPAIGN: Array[StringName] = [FIRSTLIGHT_SKERRY, WILLOW_HOLM, BELLROCK, EMBERHOLLOW]
## Spring: the sun climbs from declination -4 to +16 over eight weeks.
const SPRING_FIRST_DAY: int = 69
const SPRING_DAYS_PER_WEEK: int = 7


static func by_id(id: StringName) -> IslandDef:
	match id:
		FIRSTLIGHT_SKERRY:
			return firstlight_skerry()
		WILLOW_HOLM:
			return willow_holm()
		BELLROCK:
			return bellrock()
		EMBERHOLLOW:
			return emberhollow()
	return null


static func ids() -> Array[StringName]:
	return CAMPAIGN.duplicate()


## The island after this one in the campaign, &"" for the last.
static func next_of(id: StringName) -> StringName:
	var at: int = CAMPAIGN.find(id)
	if at < 0 or at + 1 >= CAMPAIGN.size():
		return &""
	return CAMPAIGN[at + 1]


## Flat and small: a low skerry with a beacon on its north-east point. The tutorial:
## cottages and their doors, a chapel, a few fields. Five short weeks.
static func firstlight_skerry() -> IslandDef:
	var island: IslandDef = IslandDef.new(FIRSTLIGHT_SKERRY)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.seed_value = 11
	recipe.centre = Vector2(14.5, 16.0)
	recipe.radius = 8.2
	recipe.wobble = 0.5
	recipe.base_height = 0.42
	recipe.noise_height = 0.1
	recipe.add_land(Vector2(20.5, 10.5), Vector2(4.2, 2.6), Vector2(1.0, -0.8), 0.85)
	recipe.add_land(Vector2(9.0, 21.0), Vector2(3.0, 2.0), Vector2(1.0, 0.6), 0.7)
	recipe.add_hill(Vector2(13.0, 14.0), 4.0, 0.25)
	recipe.add_landmark(Landmarks.BEACON_CAIRN, Vector2i(22, 9), 0)
	recipe.add_grove(Vector2(9.5, 14.5), 1.8, 3)
	recipe.add_rocks(Vector2(19.5, 11.5), 1.6, 3)
	recipe.add_rocks(Vector2(15.0, 22.5), 1.5, 2)
	island.recipe = recipe
	island.season = Seasons.Season.SPRING
	island.tutorial = true
	island.map_spot = Vector2(0.12, 0.74)
	island.latitude = 46.0
	island.first_day = SPRING_FIRST_DAY
	island.days_per_week = SPRING_DAYS_PER_WEEK
	island.weeks = 5
	island.kinds = _kinds(
		[
			Buildings.COTTAGE,
			Buildings.CHAPEL,
			Buildings.DRYING_RACKS,
			Buildings.BEEHIVES,
			Buildings.VINEYARD
		]
	)
	island.packs = [
		PackDef.new(&"doorsteps").with(Buildings.COTTAGE, 3),
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 3).with(Buildings.CHAPEL, 1),
		PackDef.new(&"garden").with(Buildings.BEEHIVES, 2).with(Buildings.DRYING_RACKS, 1).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"field").with(Buildings.VINEYARD, 1).with(Buildings.DRYING_RACKS, 2),
	]
	island.starter_packs = PackedInt32Array([0, 1])
	island.suns = PackedInt32Array([90, 135, 165])
	island.first_threshold = 14
	island.threshold_step = 12
	island.threshold_growth = 4
	return island


## A round holm with a wooded rise in the middle: the trees shade the north slope all
## day, the great willow stands by the south shore. Beehives and the glasshouse arrive.
static func willow_holm() -> IslandDef:
	var island: IslandDef = IslandDef.new(WILLOW_HOLM)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.seed_value = 23
	recipe.centre = Vector2(15.0, 15.0)
	recipe.radius = 11.0
	recipe.wobble = 0.3
	recipe.base_height = 0.5
	recipe.add_land(Vector2(22.0, 21.5), Vector2(4.5, 3.0), Vector2(1.0, 1.0), 0.9)
	recipe.add_hill(Vector2(15.0, 13.5), 5.2, 1.5)
	recipe.add_hill(Vector2(9.0, 19.0), 2.8, -0.15)
	recipe.add_landmark(Landmarks.GREAT_WILLOW, Vector2i(15, 21), 0)
	recipe.add_grove(Vector2(15.0, 13.0), 2.6, 9)
	recipe.add_pines(Vector2(17.5, 10.5), 2.0, 4)
	recipe.add_grove(Vector2(6.5, 12.5), 1.6, 3)
	recipe.add_rocks(Vector2(24.0, 22.5), 1.6, 2)
	recipe.add_rocks(Vector2(8.0, 8.0), 1.6, 2)
	island.recipe = recipe
	island.season = Seasons.Season.SPRING
	island.map_spot = Vector2(0.29, 0.52)
	island.latitude = 47.0
	island.first_day = SPRING_FIRST_DAY
	island.days_per_week = SPRING_DAYS_PER_WEEK
	island.weeks = 7
	island.kinds = _kinds(
		[
			Buildings.COTTAGE,
			Buildings.VINEYARD,
			Buildings.DRYING_RACKS,
			Buildings.ORCHARD,
			Buildings.BEEHIVES,
			Buildings.GLASSHOUSE,
			Buildings.CELLAR,
			Buildings.MUSHROOM_SHED,
			Buildings.CHAPEL
		]
	)
	island.packs = [
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1),
		PackDef.new(&"apiary").with(Buildings.BEEHIVES, 2).with(Buildings.ORCHARD, 1).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"glass").with(Buildings.GLASSHOUSE, 1).with(Buildings.COTTAGE, 2).with(
			Buildings.DRYING_RACKS, 1
		),
		PackDef.new(&"larder").with(Buildings.CELLAR, 2).with(Buildings.MUSHROOM_SHED, 2).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"orchard_row").with(Buildings.ORCHARD, 2).with(Buildings.VINEYARD, 1).with(
			Buildings.CELLAR, 1
		),
		PackDef.new(&"village").with(Buildings.COTTAGE, 3).with(Buildings.DRYING_RACKS, 1).with(
			Buildings.MUSHROOM_SHED, 1
		),
	]
	island.starter_packs = PackedInt32Array([0, 1, 2])
	island.suns = PackedInt32Array([110, 165, 215])
	return island


## A long island with a rock spine from west to east and the bell rock on its crest:
## the south slopes are gold all day, the north side lies in shade.
static func bellrock() -> IslandDef:
	var island: IslandDef = IslandDef.new(BELLROCK)
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.seed_value = 37
	recipe.centre = Vector2(15.0, 15.5)
	recipe.radius = 7.5
	recipe.wobble = 0.35
	recipe.base_height = 0.5
	recipe.add_land(Vector2(8.0, 15.0), Vector2(6.2, 5.2), Vector2(1.0, 0.1), 1.0)
	recipe.add_land(Vector2(22.5, 16.0), Vector2(6.0, 4.6), Vector2(1.0, -0.15), 1.0)
	recipe.add_ridge(Vector2(5.0, 13.0), Vector2(25.0, 14.0), 2.3, 2.1)
	recipe.add_hill(Vector2(15.0, 19.5), 3.5, -0.1)
	recipe.add_landmark(Landmarks.BELL_ROCK, Vector2i(14, 12), 0)
	recipe.add_pines(Vector2(6.5, 12.5), 1.8, 5)
	recipe.add_pines(Vector2(24.0, 13.0), 1.8, 4)
	recipe.add_grove(Vector2(19.0, 18.5), 1.6, 3)
	recipe.add_rocks(Vector2(10.0, 13.5), 1.4, 3)
	recipe.add_rocks(Vector2(19.5, 13.5), 1.4, 3)
	island.recipe = recipe
	island.season = Seasons.Season.SPRING
	island.map_spot = Vector2(0.13, 0.27)
	island.latitude = 45.0
	island.first_day = SPRING_FIRST_DAY
	island.days_per_week = SPRING_DAYS_PER_WEEK
	island.weeks = 8
	island.kinds = Buildings.all()
	island.packs = [
		PackDef.new(&"hearth").with(Buildings.COTTAGE, 4).with(Buildings.CHAPEL, 1),
		PackDef.new(&"harvest").with(Buildings.VINEYARD, 2).with(Buildings.DRYING_RACKS, 2).with(
			Buildings.ORCHARD, 1
		),
		PackDef.new(&"glass").with(Buildings.GLASSHOUSE, 2).with(Buildings.BEEHIVES, 1),
		PackDef.new(&"heights").with(Buildings.WATCHTOWER, 1).with(Buildings.WINDMILL, 1).with(
			Buildings.COTTAGE, 2
		),
		PackDef.new(&"larder").with(Buildings.CELLAR, 2).with(Buildings.MUSHROOM_SHED, 2).with(
			Buildings.COTTAGE, 1
		),
		PackDef.new(&"apiary").with(Buildings.BEEHIVES, 2).with(Buildings.ORCHARD, 1).with(
			Buildings.COTTAGE, 1
		),
	]
	island.starter_packs = PackedInt32Array([0, 1, 2])
	island.suns = PackedInt32Array([160, 250, 310])
	return island


## A bowl valley under a western ridge. Autumn: the sun sinks every week, the ridge and
## the trees on it throw long shade over the valley in the evening.
static func emberhollow() -> IslandDef:
	var island: IslandDef = IslandDef.new(EMBERHOLLOW)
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
	island.map_spot = Vector2(0.84, 0.4)
	island.latitude = 46.0
	island.first_day = 265
	island.days_per_week = 9
	island.weeks = 8
	island.kinds = _kinds(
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


static func _kinds(ids: Array[StringName]) -> Array[BuildingKind]:
	var result: Array[BuildingKind] = []
	for id: StringName in ids:
		result.append(Buildings.by_id(id))
	return result

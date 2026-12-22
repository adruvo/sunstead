class_name Islands
extends RefCounted
## The hand-shaped islands. The vertical slice has one: Emberhollow, autumn.

const EMBERHOLLOW: StringName = &"emberhollow"


static func by_id(id: StringName) -> IslandDef:
	if id == EMBERHOLLOW:
		return emberhollow()
	return null


static func ids() -> Array[StringName]:
	return [EMBERHOLLOW]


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
	island.latitude = 46.0
	island.first_day = 265
	island.days_per_week = 9
	island.weeks = 8
	island.kinds = Buildings.all()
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

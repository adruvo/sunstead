extends GdUnitTestSuite
## IslandGenerator, IslandFamilies, IslandSurvey, EndlessIslands and the turning seasons
## of IslandDef and RunState.

const SEEDS: int = 24


func test_the_same_seed_gives_the_same_island() -> void:
	assert_that(_corners(41)).is_equal(_corners(41))
	assert_that(_corners(41)).is_not_equal(_corners(42))


## Every generated island passes the survey (the bot plays 100 more, tools\bot.cmd).
func test_generated_islands_pass_the_survey_and_use_every_family() -> void:
	var families: Dictionary[int, int] = {}
	for seed_value: int in range(1, SEEDS + 1):
		var recipe: IslandRecipe = IslandGenerator.recipe(seed_value)
		var terrain: IslandTerrain = IslandShape.build(recipe)
		assert_int(IslandSurvey.fault(terrain)).is_equal(IslandSurvey.Fault.NONE)
		assert_int(recipe.landmark_cells.size()).is_equal(1)
		assert_int(IslandGenerator.heading_for(recipe)).is_between(0, 3)
		families[IslandGenerator.family_of(seed_value)] = 1
	assert_int(families.size()).is_greater_equal(6)


## IslandFamilies shapes each family into land the survey can measure.
func test_every_family_shapes_land() -> void:
	for family: int in IslandGenerator.Family.size():
		var recipe: IslandRecipe = IslandRecipe.new()
		recipe.size = IslandGenerator.SIZE
		recipe.seed_value = 5
		recipe.centre = Vector2(15.0, 15.0)
		var rng: SimRng = SimRng.new(family + 1)
		IslandFamilies.shape(recipe, family as IslandGenerator.Family, Vector2.RIGHT, rng)
		var land: int = IslandSurvey.largest_land(IslandShape.build(recipe).heightfield)
		assert_int(land).is_greater(150)


func test_the_survey_names_what_is_wrong() -> void:
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.size = IslandGenerator.SIZE
	recipe.centre = Vector2(15.0, 15.0)
	recipe.radius = 4.0
	assert_int(IslandSurvey.fault(IslandShape.build(recipe))).is_equal(IslandSurvey.Fault.SMALL)
	recipe.radius = 13.5
	assert_int(IslandSurvey.fault(IslandShape.build(recipe))).is_not_equal(IslandSurvey.Fault.NONE)


func test_ids_say_what_island_they_are() -> void:
	var id: StringName = EndlessIslands.endless_id(Seasons.Season.WINTER, 1234)
	assert_str(String(id)).is_equal("endless_winter_1234")
	assert_dict(EndlessIslands.parse(id)).is_equal(
		{"season": Seasons.Season.WINTER, "seed": 1234, "daily": false}
	)
	var day: StringName = EndlessIslands.daily_id(2027, 7, 4)
	assert_str(String(day)).is_equal("daily_20270704")
	assert_int(EndlessIslands.parse(day)["season"]).is_equal(Seasons.Season.SUMMER)
	assert_int(EndlessIslands.parse(day)["seed"]).is_equal(SimRng.daily_seed(2027, 7, 4))
	for wrong: StringName in [&"endless_monsoon_3", &"endless_spring_x", &"daily_2027", &"x"]:
		assert_dict(EndlessIslands.parse(wrong)).is_empty()
		assert_object(Islands.by_id(wrong)).is_null()
		assert_bool(Islands.exists(wrong)).is_false()
	assert_bool(Islands.exists(id)).is_true()
	assert_bool(Islands.exists(Islands.EMBERHOLLOW)).is_true()


func test_season_of_month_follows_the_north() -> void:
	var expected: Array[Seasons.Season] = [
		Seasons.Season.WINTER,
		Seasons.Season.WINTER,
		Seasons.Season.SPRING,
		Seasons.Season.SPRING,
		Seasons.Season.SPRING,
		Seasons.Season.SUMMER,
		Seasons.Season.SUMMER,
		Seasons.Season.SUMMER,
		Seasons.Season.AUTUMN,
		Seasons.Season.AUTUMN,
		Seasons.Season.AUTUMN,
		Seasons.Season.WINTER,
	]
	for month: int in range(1, 13):
		assert_int(EndlessIslands.season_of_month(month)).is_equal(expected[month - 1])


func test_a_generated_island_is_built_for_its_season() -> void:
	var island: IslandDef = Islands.by_id(EndlessIslands.endless_id(Seasons.Season.AUTUMN, 7))
	assert_int(island.mode).is_equal(IslandDef.Mode.ENDLESS)
	assert_bool(island.is_generated()).is_true()
	assert_int(island.weeks).is_equal(0)
	assert_bool(island.is_last_week(40)).is_false()
	assert_str(island.name_key()).starts_with("GEN_NAME_")
	assert_int(island.day_of_week(0)).is_equal(EndlessIslands.SEASON_DAYS[Seasons.Season.AUTUMN])
	assert_int(island.starter_packs.size()).is_equal(4)
	assert_str(String(EndlessIslands.again_id(island, 12))).is_equal("endless_autumn_12")
	var daily: IslandDef = Islands.by_id(EndlessIslands.daily_id(2027, 1, 9))
	assert_str(String(EndlessIslands.again_id(daily, 12))).is_equal("daily_20270109")
	assert_int(daily.mode).is_equal(IslandDef.Mode.DAILY)
	assert_int(daily.season).is_equal(Seasons.Season.WINTER)


## The year turns every three weeks; winter offers the ice house and no vines.
func test_seasons_turn_and_offers_follow_them() -> void:
	var island: IslandDef = Islands.by_id(EndlessIslands.endless_id(Seasons.Season.AUTUMN, 3))
	assert_int(island.season_of_week(2)).is_equal(Seasons.Season.AUTUMN)
	assert_int(island.season_of_week(3)).is_equal(Seasons.Season.WINTER)
	assert_int(island.season_of_week(6)).is_equal(Seasons.Season.SPRING)
	assert_int(island.season_of_week(12)).is_equal(Seasons.Season.AUTUMN)
	var winter: Array[StringName] = _offered(island, 3)
	assert_array(winter).contains([&"ice_harvest"])
	assert_array(winter).not_contains([&"harvest", &"apiary", &"garden"])
	var autumn: Array[StringName] = _offered(island, 0)
	assert_array(autumn).contains([&"harvest"])
	assert_array(autumn).not_contains([&"ice_harvest"])
	var campaign: IslandDef = Islands.by_id(Islands.EMBERHOLLOW)
	assert_int(campaign.season_of_week(9)).is_equal(campaign.season)
	assert_int(campaign.offer_pool(9).size()).is_equal(0)


## A greedy run on an endless island lives into the next season and its sun follows.
func test_an_endless_run_reaches_the_next_season() -> void:
	var island: IslandDef = Islands.by_id(EndlessIslands.endless_id(Seasons.Season.SPRING, 11))
	var run: RunState = RunState.new(island, 4)
	GreedyPlayer.new(4).play_out(run, 600)
	assert_int(run.week).is_greater_equal(3)
	assert_int(run.season()).is_not_equal(Seasons.Season.SPRING)
	var replayed: RunState = RunState.replay(island, 4, run.actions)
	assert_int(replayed.score).is_equal(run.score)


func _offered(island: IslandDef, week: int) -> Array[StringName]:
	var ids: Array[StringName] = []
	for index: int in island.offer_pool(week):
		ids.append(island.packs[index].id)
	return ids


func _corners(seed_value: int) -> PackedFloat64Array:
	var field: Heightfield = IslandShape.build(IslandGenerator.recipe(seed_value)).heightfield
	var corners: PackedFloat64Array = PackedFloat64Array()
	for z: int in field.depth + 1:
		for x: int in field.width + 1:
			corners.append(field.corner(x, z))
	return corners

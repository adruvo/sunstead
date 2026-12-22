extends GdUnitTestSuite
## Buildings and Islands: every row is valid, translated and reachable.


func test_every_building_row_is_valid() -> void:
	var kinds: Array[BuildingKind] = Buildings.all()
	assert_int(kinds.size()).is_equal(Buildings.ORDER.size())
	for index: int in kinds.size():
		var kind: BuildingKind = kinds[index]
		assert_str(String(kind.id)).is_equal(String(Buildings.ORDER[index]))
		assert_int(Buildings.index_of(kind.id)).is_equal(index)
		assert_object(Buildings.by_id(kind.id)).is_same(kind)
		assert_int(kind.boxes.size()).is_greater(0)
		for part: AABB in kind.boxes:
			assert_float(part.position.x).is_greater_equal(0.0)
			assert_float(part.position.z).is_greater_equal(0.0)
			assert_float(part.end.x).is_less_equal(float(kind.size.x))
			assert_float(part.end.z).is_less_equal(float(kind.size.y))
			assert_float(part.size.y).is_greater(0.0)
		if kind.is_landmark():
			assert_int(kind.probes.size()).is_equal(0)
			assert_int(kind.bonus).is_greater(0)
			assert_float(kind.height()).is_greater(2.5)
		else:
			assert_int(kind.probes.size()).is_greater(0)
			assert_float(kind.high).is_greater(kind.low)
			assert_float(kind.height()).is_less(1.4)
		assert_int(kind.value).is_greater(0)
		for key: String in [_name_key(kind.id), _wish_key(kind.id)]:
			assert_str(tr(key)).is_not_equal(key)
	assert_object(Buildings.by_id(&"nothing")).is_null()


func test_islands_reference_known_buildings_and_translated_packs() -> void:
	for id: StringName in Islands.ids():
		var island: IslandDef = Islands.by_id(id)
		assert_str(String(island.id)).is_equal(String(id))
		assert_str(tr("ISLAND_" + String(id).to_upper())).is_not_equal(
			"ISLAND_" + String(id).to_upper()
		)
		assert_int(island.packs.size()).is_greater(3)
		assert_int(island.starter_packs.size()).is_greater(1)
		for pack: PackDef in island.packs:
			var key: String = "PACK_" + String(pack.id).to_upper()
			assert_str(tr(key)).is_not_equal(key)
			for building: StringName in pack.contents:
				assert_object(island.kind(building)).is_not_null()
		assert_int(island.suns.size()).is_equal(3)
		assert_bool(island.suns[0] < island.suns[1] and island.suns[1] < island.suns[2]).is_true()
		assert_str(tr(island.lesson_key())).is_not_equal(island.lesson_key())
		assert_str(tr(Seasons.name_key(island.season))).is_not_equal(
			Seasons.name_key(island.season)
		)
		for kind: BuildingKind in island.kinds:
			assert_object(kind).is_not_null()
		assert_bool(island.map_spot.x > 0.0 and island.map_spot.x < 1.0).is_true()
		assert_bool(island.map_spot.y > 0.0 and island.map_spot.y < 1.0).is_true()
	assert_object(Islands.by_id(&"nowhere")).is_null()
	var tutorials: int = 0
	for id: StringName in Islands.CAMPAIGN:
		if Islands.by_id(id).tutorial:
			tutorials += 1
	assert_int(tutorials).is_equal(1)
	assert_bool(Islands.by_id(Islands.CAMPAIGN[0]).tutorial).is_true()
	assert_str(String(Islands.next_of(Islands.CAMPAIGN[0]))).is_equal(String(Islands.CAMPAIGN[1]))
	var last: StringName = Islands.CAMPAIGN[Islands.CAMPAIGN.size() - 1]
	assert_str(String(Islands.next_of(last))).is_empty()


## Every island is its own place: its landmark stands whole on land, every starter pack
## fits somewhere, and no two islands share a shape (different land at the same cells).
func test_islands_are_distinct_and_their_landmarks_stand_on_land() -> void:
	var shapes: Array[PackedByteArray] = []
	for id: StringName in Islands.CAMPAIGN:
		var island: IslandDef = Islands.by_id(id)
		var terrain: IslandTerrain = IslandShape.build(island.recipe)
		var field: Heightfield = terrain.heightfield
		var mark: IslandFeature = terrain.landmark()
		if island.recipe.landmark_ids.size() > 0:
			assert_object(mark).override_failure_message(String(id)).is_not_null()
			for cell: Vector2i in mark.cells:
				assert_bool(field.contains_cell(cell)).is_true()
			assert_bool(Landmarks.has(mark.landmark)).is_true()
		var land: PackedByteArray = PackedByteArray()
		land.resize(field.width * field.depth)
		var count: int = 0
		for z: int in field.depth:
			for x: int in field.width:
				var is_land: bool = field.is_land(Vector2i(x, z))
				land[z * field.width + x] = 1 if is_land else 0
				count += 1 if is_land else 0
		assert_int(count).override_failure_message(String(id)).is_greater(150)
		for other: PackedByteArray in shapes:
			var differ: int = 0
			for index: int in land.size():
				differ += 1 if land[index] != other[index] else 0
			assert_int(differ).override_failure_message(String(id)).is_greater(60)
		shapes.append(land)
		var state: IslandState = IslandState.new(terrain, island.sun_for_week(0))
		for slot: int in island.starter_packs:
			for building: StringName in island.packs[slot].contents:
				assert_bool(state.fits_anywhere(island.kind(building))).is_true()


static func _name_key(id: StringName) -> String:
	return "BUILDING_" + String(id).to_upper()


static func _wish_key(id: StringName) -> String:
	return "WISH_" + String(id).to_upper()


## The first offer comes from the starter packs; each of them alone must carry a run past
## the first week, or a player who picks it is stuck before anything happens.
func test_every_starter_pack_reaches_the_first_threshold() -> void:
	for id: StringName in Islands.CAMPAIGN:
		var island: IslandDef = Islands.by_id(id)
		for slot: int in island.starter_packs:
			var wanted: StringName = island.packs[slot].id
			for player_seed: int in [3, 5, 77]:
				var run: RunState = _run_offering(island, wanted)
				var message: String = "%s %s player %d" % [id, wanted, player_seed]
				assert_object(run).override_failure_message(message).is_not_null()
				if run == null:
					continue
				run.apply(RunAction.pick(0 if run.offer(0).id == wanted else 1))
				var player: GreedyPlayer = GreedyPlayer.new(player_seed)
				while run.week == 0 and run.phase == RunState.Phase.PLACE and player.step(run):
					pass
				assert_int(run.week).override_failure_message(message).is_greater_equal(1)


static func _run_offering(island: IslandDef, pack: StringName) -> RunState:
	for seed_value: int in range(1, 60):
		var run: RunState = RunState.new(island, seed_value)
		if run.offer(0).id == pack or run.offer(1).id == pack:
			return run
	return null


## Winter has no sun-hungry crops and every winter island lies in winter, over the solstice.
func test_winter_islands_keep_to_winter_buildings_and_days() -> void:
	for hungry: StringName in [
		Buildings.VINEYARD,
		Buildings.ORCHARD,
		Buildings.BEEHIVES,
		Buildings.GLASSHOUSE,
		Buildings.SUNDIAL_GARDEN,
	]:
		assert_bool(WinterIslands.KINDS.has(hungry)).is_false()
	assert_bool(WinterIslands.KINDS.has(Buildings.ICE_HOUSE)).is_true()
	for island: IslandDef in [
		WinterIslands.frostmere(), WinterIslands.lantern_key(), WinterIslands.longnight()
	]:
		assert_int(island.season).is_equal(Seasons.Season.WINTER)
		assert_int(island.first_day).is_greater_equal(WinterIslands.FIRST_DAY)
		var last_day: int = island.first_day + island.days_per_week * (island.weeks - 1)
		assert_int(last_day).is_greater(355)

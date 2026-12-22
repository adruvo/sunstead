extends GdUnitTestSuite
## IslandState, Placement, PlacementPreview, IslandSnapshot, Scorer and BuildingKind.

var _island: IslandDef


func before() -> void:
	_island = AutumnIslands.emberhollow()


func _state() -> IslandState:
	return IslandState.new(IslandShape.build(_island.recipe), _island.sun_for_week(0))


func _land_cells(state: IslandState, kind: BuildingKind) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var field: Heightfield = state.terrain.heightfield
	for z: int in field.depth:
		for x: int in field.width:
			if state.check(kind, Vector2i(x, z), 0) == PlacementPreview.Reason.OK:
				result.append(Vector2i(x, z))
	return result


func test_placement_rotates_footprint_door_and_boxes() -> void:
	var vineyard: BuildingKind = Buildings.by_id(Buildings.VINEYARD)
	var turned: Placement = Placement.new(vineyard, Vector2i(4, 5), 1, 0.5)
	assert_array(turned.cells).contains_exactly([Vector2i(4, 5), Vector2i(4, 6)])
	assert_vector(turned.centre()).is_equal(Vector2(4.5, 6.0))
	var cottage: BuildingKind = Buildings.by_id(Buildings.COTTAGE)
	var south: Placement = Placement.new(cottage, Vector2i(2, 2), 0, 1.0)
	var west: Placement = Placement.new(cottage, Vector2i(2, 2), 1, 1.0)
	var north: Placement = Placement.new(cottage, Vector2i(2, 2), 2, 1.0)
	assert_float(south.probes[0].z).is_greater(2.85)
	assert_float(west.probes[0].x).is_less(2.15)
	assert_float(north.probes[0].z).is_less(2.15)
	assert_float(south.probes[0].y).is_equal_approx(1.26, 0.0001)
	for part: AABB in west.boxes:
		assert_float(part.position.x).is_greater_equal(2.0)
		assert_float(part.end.x).is_less_equal(3.0)
	assert_float(south.bounds().end.y).is_equal_approx(1.0 + cottage.height(), 0.0001)


func test_rules_reject_water_features_occupied_and_outside() -> void:
	var state: IslandState = _state()
	var cottage: BuildingKind = Buildings.by_id(Buildings.COTTAGE)
	assert_int(state.check(cottage, Vector2i(0, 0), 0)).is_equal(PlacementPreview.Reason.WATER)
	assert_int(state.check(cottage, Vector2i(-1, 3), 0)).is_equal(PlacementPreview.Reason.OUTSIDE)
	var tree: IslandFeature = state.terrain.features[0]
	assert_int(state.check(cottage, tree.cell, 0)).is_equal(PlacementPreview.Reason.FEATURE)
	var spot: Vector2i = _land_cells(state, cottage)[40]
	var result: PlacementPreview = state.preview(cottage, spot, 0)
	assert_bool(result.valid).is_true()
	state.commit(result)
	assert_int(state.check(cottage, spot, 0)).is_equal(PlacementPreview.Reason.OCCUPIED)
	assert_int(state.occupant(spot)).is_equal(0)
	assert_bool(PlacementPreview.invalid(PlacementPreview.Reason.WATER).valid).is_false()


func test_incremental_previews_match_a_full_relight() -> void:
	var state: IslandState = _state()
	var rng: SimRng = SimRng.new(5)
	var kinds: Array[BuildingKind] = Buildings.all()
	var placed: int = 0
	var expected_total: int = 0
	while placed < 24:
		var kind: BuildingKind = kinds[rng.range_int(0, kinds.size() - 1)]
		var cell: Vector2i = Vector2i(rng.range_int(0, 29), rng.range_int(0, 29))
		var result: PlacementPreview = state.preview(kind, cell, rng.range_int(0, 3))
		if not result.valid:
			continue
		state.commit(result)
		expected_total += result.delta
		placed += 1
	assert_int(state.total()).is_equal(expected_total)
	var masks_before: Array[PackedInt32Array] = []
	for value: PackedInt32Array in state.masks:
		masks_before.append(value.duplicate())
	var points_before: PackedInt32Array = state.points.duplicate()
	state.relight(state.sun)
	for index: int in state.placements.size():
		assert_array(Array(state.masks[index])).is_equal(Array(masks_before[index]))
	assert_array(Array(state.points)).is_equal(Array(points_before))


func test_a_tower_costs_the_vineyard_behind_it() -> void:
	var state: IslandState = _state()
	var vineyard: BuildingKind = Buildings.by_id(Buildings.VINEYARD)
	var tower: BuildingKind = Buildings.by_id(Buildings.WATCHTOWER)
	var spot: Vector2i = Vector2i(15, 14)
	var field: PlacementPreview = state.preview(vineyard, spot, 0)
	assert_bool(field.valid).is_true()
	state.commit(field)
	var before: int = state.points[0]
	# South of the field: the noon sun comes from the south, so the tower shades the rows.
	var shading: PlacementPreview = state.preview(tower, spot + Vector2i(1, 2), 0)
	assert_bool(shading.valid).is_true()
	assert_bool(shading.changes.has(0)).is_true()
	assert_int(shading.changes[0]).is_less(0)
	assert_int(shading.changed_points[0]).is_less(before)
	assert_int(shading.delta).is_equal(shading.points + shading.changes[0])
	assert_float(Scorer.exposure(vineyard, shading.changed_masks[0])).is_less(
		Scorer.exposure(vineyard, state.masks[0])
	)


func test_snapshot_and_restore_undo_a_placement() -> void:
	var state: IslandState = _state()
	var cottage: BuildingKind = Buildings.by_id(Buildings.COTTAGE)
	var spots: Array[Vector2i] = _land_cells(state, cottage)
	state.commit(state.preview(cottage, spots[10], 0))
	var saved: IslandSnapshot = state.snapshot()
	var total: int = state.total()
	state.commit(state.preview(Buildings.by_id(Buildings.WATCHTOWER), spots[11], 0))
	assert_int(state.placements.size()).is_equal(2)
	state.restore(saved)
	assert_int(state.placements.size()).is_equal(1)
	assert_int(state.total()).is_equal(total)
	assert_int(state.occupant(spots[11])).is_equal(IslandState.FREE)
	assert_bool(state.preview(cottage, spots[11], 0).valid).is_true()


func test_landmarks_count_neighbours_and_high_ground() -> void:
	var state: IslandState = _state()
	var chapel: BuildingKind = Buildings.by_id(Buildings.CHAPEL)
	var cottage: BuildingKind = Buildings.by_id(Buildings.COTTAGE)
	var placed: PlacementPreview = state.preview(chapel, Vector2i(15, 12), 0)
	assert_bool(placed.valid).is_true()
	assert_int(placed.points).is_equal(chapel.value)
	state.commit(placed)
	var near: PlacementPreview = state.preview(cottage, Vector2i(15, 14), 0)
	assert_int(near.changes.get(0, 0)).is_equal(chapel.bonus)
	var mill: BuildingKind = Buildings.by_id(Buildings.WINDMILL)
	assert_int(Scorer.height_points(mill, 2.7)).is_equal(mill.value + 2 * mill.bonus)
	assert_int(Scorer.height_points(mill, -0.3)).is_equal(mill.value)
	assert_bool(state.fits_anywhere(mill)).is_true()


func test_scorer_curves_at_their_edges() -> void:
	var sun_lover: BuildingKind = Buildings.by_id(Buildings.VINEYARD)
	var shade_lover: BuildingKind = Buildings.by_id(Buildings.MUSHROOM_SHED)
	assert_float(Scorer.satisfaction(sun_lover, 0.4)).is_equal(0.0)
	assert_float(Scorer.satisfaction(sun_lover, 0.9)).is_equal(1.0)
	assert_float(Scorer.satisfaction(sun_lover, 0.65)).is_equal_approx(0.5, 0.0001)
	assert_float(Scorer.satisfaction(shade_lover, 0.1)).is_equal(1.0)
	assert_float(Scorer.satisfaction(shade_lover, 0.45)).is_equal(0.0)
	var full: PackedInt32Array = PackedInt32Array([0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF])
	assert_int(Scorer.light_points(sun_lover, full)).is_equal(sun_lover.value)
	assert_int(Scorer.light_points(shade_lover, PackedInt32Array([0]))).is_equal(shade_lover.value)
	var cottage: BuildingKind = Buildings.by_id(Buildings.COTTAGE)
	# Morning only counts for the cottage.
	assert_float(Scorer.exposure(cottage, PackedInt32Array([0xFF00]))).is_equal(0.0)
	assert_float(Scorer.exposure(cottage, PackedInt32Array([0x00FF]))).is_equal(1.0)
	assert_float(Scorer.exposure(cottage, PackedInt32Array())).is_equal(0.0)
	assert_int(Scorer.bit_count(0xF0F1)).is_equal(9)
	assert_int(Scorer.neighbour_points(Buildings.by_id(Buildings.WATCHTOWER), 3)).is_equal(9)


## Fishing huts and the lighthouse must touch the sea; the lighthouse counts the huts
## around it; the sundial garden wants sun in every sample.
func test_shore_buildings_stand_by_the_sea_and_the_lighthouse_counts_huts() -> void:
	var island: IslandDef = SummerIslands.saltmeadow()
	var state: IslandState = IslandState.new(
		IslandShape.build(island.recipe), island.sun_for_week(0)
	)
	var field: Heightfield = state.terrain.heightfield
	var hut: BuildingKind = Buildings.by_id(Buildings.FISHING_HUT)
	var light: BuildingKind = Buildings.by_id(Buildings.LIGHTHOUSE)
	var cottage: BuildingKind = Buildings.by_id(Buildings.COTTAGE)
	var shore: Array[Vector2i] = _land_cells(state, hut)
	assert_int(shore.size()).is_greater(10)
	for cell: Vector2i in shore:
		var wet: bool = false
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			wet = wet or not field.is_land(cell + side)
		assert_bool(wet).is_true()
	var inland: Vector2i = Vector2i(15, 14)
	assert_int(state.check(cottage, inland, 0)).is_equal(PlacementPreview.Reason.OK)
	assert_int(state.check(hut, inland, 0)).is_equal(PlacementPreview.Reason.NOT_SHORE)
	assert_int(state.check(light, inland, 0)).is_equal(PlacementPreview.Reason.NOT_SHORE)
	var tower_at: Vector2i = shore[0]
	var tower: PlacementPreview = state.preview(light, tower_at, 0)
	assert_int(tower.points).is_equal(light.value)
	state.commit(tower)
	var near: Vector2i = Vector2i(-1, -1)
	for cell: Vector2i in shore:
		if cell != tower_at and Vector2(cell).distance_to(Vector2(tower_at)) <= light.radius:
			near = cell
			break
	assert_bool(near != Vector2i(-1, -1)).is_true()
	var net: PlacementPreview = state.preview(hut, near, 0)
	assert_bool(net.valid).is_true()
	assert_int(net.changes.get(0, 0)).is_equal(light.bonus)
	var garden: BuildingKind = Buildings.by_id(Buildings.SUNDIAL_GARDEN)
	assert_float(Scorer.satisfaction(garden, 1.0)).is_equal(1.0)
	assert_float(Scorer.satisfaction(garden, 0.85)).is_equal(0.0)
	assert_float(Scorer.satisfaction(garden, 0.925)).is_equal_approx(0.5, 0.001)

extends GdUnitTestSuite
## The view's village and ground maths: footpaths, yard props inside their own cells, the
## sea bed falling away, dressing hidden under buildings and paths, the merged shadow of a
## sample, framing points, walkers on their paths.


func _island() -> IslandState:
	var island: IslandDef = AutumnIslands.emberhollow()
	return IslandState.new(IslandShape.build(island.recipe), island.sun_for_week(0))


func _place(state: IslandState, id: StringName, cell: Vector2i, turns: int) -> Placement:
	var kind: BuildingKind = Buildings.by_id(id)
	var preview: PlacementPreview = state.preview(kind, cell, turns)
	assert_bool(preview.valid).override_failure_message("%s at %s" % [id, cell]).is_true()
	state.commit(preview)
	return preview.placement


func test_paths_join_near_buildings_and_skip_far_ones() -> void:
	var state: IslandState = _island()
	assert_int(VillagePaths.build(state).size()).is_equal(0)
	_place(state, Buildings.COTTAGE, Vector2i(14, 17), 0)
	_place(state, Buildings.COTTAGE, Vector2i(17, 17), 0)
	_place(state, Buildings.CELLAR, Vector2i(15, 20), 0)
	var paths: Array[PackedVector2Array] = VillagePaths.build(state)
	assert_int(paths.size()).is_equal(2)
	for line: PackedVector2Array in paths:
		for point: Vector2 in line:
			var cell: Vector2i = Vector2i(floori(point.x), floori(point.y))
			assert_bool(state.terrain.heightfield.is_land(cell)).is_true()
	_place(state, Buildings.COTTAGE, Vector2i(22, 7), 0)
	assert_int(VillagePaths.build(state).size()).is_equal(2)


func test_path_ends_are_the_doorsteps() -> void:
	var state: IslandState = _island()
	var first: Placement = _place(state, Buildings.COTTAGE, Vector2i(14, 17), 0)
	var second: Placement = _place(state, Buildings.COTTAGE, Vector2i(16, 19), 2)
	var line: PackedVector2Array = VillagePaths.build(state)[0]
	var ends: Array[Vector2] = [line[0], line[line.size() - 1]]
	var steps: Array[Vector2] = [VillagePaths.doorstep(first), VillagePaths.doorstep(second)]
	for step: Vector2 in steps:
		var touches: bool = ends.any(
			func(end: Vector2) -> bool: return end.distance_to(step) < 0.001
		)
		assert_bool(touches).is_true()
	assert_vector(VillagePaths.doorstep(first)).is_equal_approx(
		Vector2(14.5, 18.12), Vector2.ONE * 0.001
	)


func test_smoothing_keeps_the_ends() -> void:
	var line: PackedVector2Array = PackedVector2Array(
		[Vector2.ZERO, Vector2(1.0, 0.0), Vector2(1.0, 1.0)]
	)
	var smooth: PackedVector2Array = VillagePaths.smooth(line)
	assert_vector(smooth[0]).is_equal(Vector2.ZERO)
	assert_vector(smooth[smooth.size() - 1]).is_equal(Vector2(1.0, 1.0))
	assert_int(smooth.size()).is_greater(line.size())


func test_yard_props_stay_inside_their_own_cells() -> void:
	for id: StringName in YardProps.TABLE:
		var kind: BuildingKind = Buildings.by_id(id)
		assert_object(kind).override_failure_message(String(id)).is_not_null()
		for turns: int in 4:
			for x: int in 3:
				var placed: Placement = Placement.new(kind, Vector2i(10 + x, 10), turns, 0.5)
				var area: Rect2 = (
					Rect2(Vector2(placed.cell), Vector2(kind.turned_size(turns))).grow(0.001)
				)
				for entry: Array in YardProps.props_of(placed):
					var local: Transform3D = entry[1]
					var world: Vector3 = BuildingView.model_transform(placed) * local.origin
					(
						assert_bool(area.has_point(Vector2(world.x, world.z)))
						. override_failure_message("%s %s turn %d" % [id, entry[0], turns])
						. is_true()
					)


func test_sea_bed_falls_away_from_the_coast_without_a_step() -> void:
	var state: IslandState = _island()
	var field: Heightfield = state.terrain.heightfield
	var coast: IslandRecipe = AutumnIslands.emberhollow().recipe
	var land: float = TerrainMesh.ground_height(field, coast, 15.0, 15.5)
	assert_float(land).is_equal_approx(field.height_at(15.0, 15.5), 0.0001)
	var near: float = TerrainMesh.ground_height(field, coast, 15.0, 29.0)
	var far: float = TerrainMesh.ground_height(field, coast, 15.0, 40.0)
	assert_float(far).is_less(near)
	assert_float(far).is_greater_equal(TerrainMesh.DEEPEST)
	var inside: float = TerrainMesh.ground_height(field, coast, 29.999, 15.5)
	var outside: float = TerrainMesh.ground_height(field, coast, 30.001, 15.5)
	assert_float(absf(inside - outside)).is_less(0.05)


func test_dressing_hides_under_buildings_and_paths_and_comes_back() -> void:
	var state: IslandState = _island()
	var before: IslandSnapshot = state.snapshot()
	var library: ModelLibrary = ModelLibrary.new()
	var dressing: GroundDressing = GroundDressing.new()
	dressing.dress(state.terrain, library, 7, 1.0, 1.0)
	assert_int(dressing.instance_count()).is_greater(500)
	var empty: Array[PackedVector2Array] = []
	dressing.refresh(state, empty)
	assert_int(dressing.hidden_count()).is_equal(0)
	_place(state, Buildings.COTTAGE, Vector2i(14, 17), 0)
	_place(state, Buildings.COTTAGE, Vector2i(18, 17), 0)
	dressing.refresh(state, empty)
	var under_buildings: int = dressing.hidden_count()
	assert_int(under_buildings).is_greater(0)
	dressing.refresh(state, VillagePaths.build(state))
	assert_int(dressing.hidden_count()).is_greater(under_buildings)
	state.restore(before)
	dressing.refresh(state, empty)
	assert_int(dressing.hidden_count()).is_equal(0)
	dressing.free()
	library.release()


func test_a_sample_shadow_is_one_outline_for_a_tall_building() -> void:
	var kind: BuildingKind = Buildings.by_id(Buildings.CHAPEL)
	var placed: Placement = Placement.new(kind, Vector2i(10, 10), 0, 0.5)
	var toward_sun: Vector3 = Vector3(0.6, 0.5, 0.3).normalized()
	var shadow: Array[PackedVector2Array] = ShadowFan.sample_shadow(placed, toward_sun)
	assert_int(shadow.size()).is_equal(1)
	var area: float = 0.0
	var outline: PackedVector2Array = shadow[0]
	for index: int in outline.size():
		var a: Vector2 = outline[index]
		var b: Vector2 = outline[(index + 1) % outline.size()]
		area += a.x * b.y - b.x * a.y
	assert_float(absf(area) * 0.5).is_greater(2.0)


func test_walkers_follow_their_polyline() -> void:
	var line: PackedVector2Array = PackedVector2Array(
		[Vector2.ZERO, Vector2(2.0, 0.0), Vector2(2.0, 3.0)]
	)
	assert_vector(Walkers.point_at(line, 1.0)).is_equal_approx(
		Vector2(1.0, 0.0), Vector2.ONE * 0.001
	)
	assert_vector(Walkers.point_at(line, 3.5)).is_equal_approx(
		Vector2(2.0, 1.5), Vector2.ONE * 0.001
	)
	assert_vector(Walkers.point_at(line, 99.0)).is_equal(Vector2(2.0, 3.0))


func test_birds_and_smoke_have_their_parts() -> void:
	var mesh: ArrayMesh = Birds.wing_mesh()
	assert_int(mesh.get_surface_count()).is_equal(1)
	assert_object(mesh.surface_get_material(0)).is_same(Materials.model_material())
	var cottage: Placement = Placement.new(
		Buildings.by_id(Buildings.COTTAGE), Vector2i(4, 4), 1, 1.0
	)
	var top: Vector3 = BuildingView.model_transform(cottage) * ChimneySmoke.CHIMNEY_TOPS[&"cottage"]
	assert_bool(Rect2(4.0, 4.0, 1.0, 1.0).has_point(Vector2(top.x, top.z))).is_true()
	assert_float(top.y).is_greater(cottage.bounds().end.y - 0.1)

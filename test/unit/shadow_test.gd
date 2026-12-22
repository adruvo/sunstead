extends GdUnitTestSuite
## BoxStore and ShadowSolver on a flat test island.


func _flat(size: int) -> Heightfield:
	var field: Heightfield = Heightfield.new(size, size)
	for z: int in size + 1:
		for x: int in size + 1:
			field.set_corner(x, z, 0.5)
	return field


func test_ray_box_slab_test() -> void:
	var box: AABB = AABB(Vector3(2, 0, 2), Vector3(1, 1, 1))
	assert_bool(BoxStore.ray_hits(Vector3(0, 0.5, 2.5), Vector3(1, 0, 0), box)).is_true()
	assert_bool(BoxStore.ray_hits(Vector3(0, 0.5, 2.5), Vector3(-1, 0, 0), box)).is_false()
	assert_bool(BoxStore.ray_hits(Vector3(0, 1.5, 2.5), Vector3(1, 0, 0), box)).is_false()
	# Along a face plane: not inside, so no hit.
	assert_bool(BoxStore.ray_hits(Vector3(0, 1.0, 2.5), Vector3(1, 0, 0), box)).is_false()
	# From inside the box: the ray leaves it, which counts as a hit.
	assert_bool(BoxStore.ray_hits(Vector3(2.5, 0.5, 2.5), Vector3(0, 1, 0), box)).is_true()
	var rising: Vector3 = Vector3(1, 1, 0).normalized()
	assert_bool(BoxStore.ray_hits(Vector3(1.2, 0.0, 2.5), rising, box)).is_true()
	assert_bool(BoxStore.ray_hits(Vector3(-2.0, 0.0, 2.5), rising, box)).is_false()


func test_store_registers_boxes_near_their_cells() -> void:
	var store: BoxStore = BoxStore.new(8, 8)
	var parts: Array[AABB] = [AABB(Vector3(3.2, 0, 3.2), Vector3(0.6, 2, 0.6))]
	store.add(4, parts)
	assert_bool(store.near(3, 3).has(0)).is_true()
	assert_bool(store.near(2, 4).has(0)).is_true()
	assert_bool(store.near(6, 6).has(0)).is_false()
	assert_int(store.near(-1, 0).size()).is_equal(0)
	assert_float(store.top).is_equal(2.0)
	var copy: BoxStore = store.duplicate_store()
	copy.add(5, parts)
	assert_int(store.boxes.size()).is_equal(1)
	assert_int(copy.boxes.size()).is_equal(2)


func test_a_tower_shades_the_point_behind_it_only_at_the_right_hours() -> void:
	var field: Heightfield = _flat(16)
	var store: BoxStore = BoxStore.new(16, 16)
	var tower: Array[AABB] = [AABB(Vector3(8.2, 0.5, 8.2), Vector3(0.6, 3.0, 0.6))]
	store.add(0, tower)
	var sun: SunPath = SunPath.new(46.0, 0.0)
	var solver: ShadowSolver = ShadowSolver.new(field, sun, store)
	var none: Array[AABB] = []
	# West of the tower: the morning sun (from the east) is blocked, the evening sun is not.
	var west: Vector3 = Vector3(6.5, 0.6, 8.5)
	var mask: int = solver.lit_mask(west, BoxStore.NOBODY, none)
	assert_int(mask & 0x0001).is_equal(0)
	assert_int(mask & 0x8000).is_not_equal(0)
	# Skipping the owner gives full sun on flat land.
	assert_int(solver.lit_mask(west, 0, none)).is_equal(ShadowSolver.ALL_LIT)
	# The same box passed as extra (not yet placed) blocks the same samples.
	var empty: BoxStore = BoxStore.new(16, 16)
	var fresh: ShadowSolver = ShadowSolver.new(field, sun, empty)
	assert_int(fresh.lit_mask(west, BoxStore.NOBODY, tower)).is_equal(mask)
	assert_int(ShadowSolver.shade_by(ShadowSolver.ALL_LIT, west, sun, tower, tower[0])).is_equal(
		mask
	)

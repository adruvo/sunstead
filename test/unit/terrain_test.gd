extends GdUnitTestSuite
## Heightfield, ValueNoise, IslandRecipe, IslandShape, IslandTerrain and IslandFeature.


func _slope() -> Heightfield:
	var field: Heightfield = Heightfield.new(4, 4)
	for z: int in 5:
		for x: int in 5:
			field.set_corner(x, z, float(x) * 0.5 + 0.3)
	return field


func test_heights_are_quantized_and_bilinear() -> void:
	var field: Heightfield = _slope()
	field.set_corner(0, 0, 0.1234567)
	assert_float(field.corner(0, 0) * Heightfield.QUANTUM).is_equal(roundf(0.1234567 * 1024.0))
	assert_float(field.height_at(1.5, 2.0)).is_equal_approx(1.05, 0.001)
	assert_float(field.height_at(-1.0, 1.0)).is_equal(Heightfield.SEA_FLOOR)
	assert_float(field.max_height()).is_equal_approx(2.3, 0.001)


func test_land_shore_and_steps() -> void:
	var field: Heightfield = Heightfield.new(3, 3)
	for z: int in 4:
		for x: int in 4:
			field.set_corner(x, z, 0.5)
	field.set_corner(3, 3, -0.6)
	assert_bool(field.is_land(Vector2i(0, 0))).is_true()
	assert_bool(field.is_land(Vector2i(2, 2))).is_false()
	assert_bool(field.is_shore(Vector2i(1, 2))).is_true()
	assert_bool(field.is_shore(Vector2i(1, 1))).is_false()
	assert_bool(field.contains_cell(Vector2i(3, 0))).is_false()
	assert_float(field.cell_mean(Vector2i(0, 0))).is_equal_approx(0.5, 0.0001)


func test_a_hill_blocks_rays_towards_it_and_not_away() -> void:
	var field: Heightfield = _slope()
	var foot: Vector3 = Vector3(0.5, 0.6, 2.0)
	assert_bool(field.blocks(foot, Vector3(1.0, 0.2, 0.0).normalized())).is_true()
	assert_bool(field.blocks(foot, Vector3(-1.0, 0.2, 0.0).normalized())).is_false()
	assert_bool(field.blocks(foot, Vector3(0.0, 1.0, 0.0))).is_false()
	assert_bool(field.blocks(foot, Vector3(1.0, -0.1, 0.0))).is_true()


func test_value_noise_is_stable_and_in_range() -> void:
	assert_float(ValueNoise.hash01(3, 4, 5)).is_equal(ValueNoise.hash01(3, 4, 5))
	assert_float(ValueNoise.hash01(3, 4, 5)).is_not_equal(ValueNoise.hash01(4, 3, 5))
	for index: int in 200:
		var value: float = ValueNoise.fractal(float(index) * 0.37, float(index) * 0.11, 3.0, 9)
		assert_float(value).is_between(0.0, 1.0)


func test_island_shape_is_deterministic_and_has_land_sea_and_features() -> void:
	var recipe: IslandRecipe = Islands.emberhollow().recipe
	var first: IslandTerrain = IslandShape.build(recipe)
	var second: IslandTerrain = IslandShape.build(recipe)
	var land: int = 0
	for z: int in recipe.size.y:
		for x: int in recipe.size.x:
			var cell: Vector2i = Vector2i(x, z)
			assert_float(first.heightfield.cell_mean(cell)).is_equal(
				second.heightfield.cell_mean(cell)
			)
			if first.heightfield.is_land(cell):
				land += 1
	assert_int(land).is_between(250, 600)
	assert_bool(first.heightfield.is_land(Vector2i(0, 0))).is_false()
	assert_int(first.features.size()).is_equal(second.features.size())
	assert_int(first.features.size()).is_greater(20)
	for index: int in first.features.size():
		var feature: IslandFeature = first.features[index]
		assert_object(first.feature_at(feature.cell)).is_same(feature)
		assert_bool(first.heightfield.is_land(feature.cell)).is_true()
		assert_vector(feature.position).is_equal(second.features[index].position)
	assert_float(first.heightfield.max_height()).is_greater(1.8)


func test_feature_boxes_stand_on_the_ground() -> void:
	var ground: Vector3 = Vector3(3.5, 0.8, 4.5)
	for kind: IslandFeature.Kind in [
		IslandFeature.Kind.ROUND_TREE, IslandFeature.Kind.PINE, IslandFeature.Kind.ROCK
	]:
		var feature: IslandFeature = IslandFeature.new(kind, Vector2i(3, 4), ground, 1.0, 0.0)
		assert_int(feature.boxes.size()).is_greater(0)
		for part: AABB in feature.boxes:
			assert_float(part.position.y).is_greater_equal(ground.y - 0.06)
			assert_bool(part.has_point(Vector3(ground.x, part.get_center().y, ground.z))).is_true()


func test_recipe_builders_record_shapes() -> void:
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.add_ridge(Vector2(1, 2), Vector2(3, 4), 2.0, 1.0).add_hill(Vector2(5, 5), 2.0, 1.0)
	recipe.add_grove(Vector2(1, 1), 1.0, 3).add_pines(Vector2(2, 2), 1.0, 2)
	recipe.add_rocks(Vector2(3, 3), 1.0, 1)
	assert_int(recipe.ridge_lines.size()).is_equal(1)
	assert_vector(recipe.ridge_shapes[0]).is_equal(Vector2(2.0, 1.0))
	assert_int(recipe.hills.size()).is_equal(1)
	assert_float(recipe.groves[0].w).is_equal(3.0)
	assert_float(recipe.pine_groves[0].w).is_equal(2.0)
	assert_float(recipe.rock_groups[0].w).is_equal(1.0)

class_name IslandShape
extends RefCounted
## Turns an IslandRecipe into an IslandTerrain. Deterministic: the same recipe always gives
## the same heights and the same trees.

const SEA_DEPTH: float = 0.7
## Features are not put on cells lower than this (beach) or steeper than this.
const FEATURE_MIN_HEIGHT: float = 0.3
const FEATURE_MAX_STEP: float = 0.9


static func build(recipe: IslandRecipe) -> IslandTerrain:
	var field: Heightfield = Heightfield.new(recipe.size.x, recipe.size.y)
	for z: int in recipe.size.y + 1:
		for x: int in recipe.size.x + 1:
			field.set_corner(x, z, height(recipe, float(x), float(z)))
	var terrain: IslandTerrain = IslandTerrain.new(field)
	for index: int in recipe.landmark_ids.size():
		var cell: Vector2i = recipe.landmark_cells[index]
		var id: StringName = recipe.landmark_ids[index]
		var size: Vector2i = Landmarks.footprint(id)
		var middle: Vector2 = Vector2(cell) + Vector2(size) * 0.5
		if recipe.landmark_turns[index] % 2 == 1:
			middle = Vector2(cell) + Vector2(size.y, size.x) * 0.5
		var ground: float = field.height_at(middle.x, middle.y)
		terrain.features.append(
			IslandFeature.make_landmark(id, cell, recipe.landmark_turns[index], ground)
		)
	_scatter(terrain, recipe, recipe.groves, IslandFeature.Kind.ROUND_TREE, 101)
	_scatter(terrain, recipe, recipe.pine_groves, IslandFeature.Kind.PINE, 211)
	_scatter(terrain, recipe, recipe.rock_groups, IslandFeature.Kind.ROCK, 307)
	return terrain


## Height of the island surface at a point, before quantizing.
static func height(recipe: IslandRecipe, x: float, z: float) -> float:
	var dx: float = x - recipe.centre.x
	var dz: float = z - recipe.centre.y
	var wobble: float = (
		1.0 + recipe.wobble * (ValueNoise.fractal(x, z, 7.0, recipe.seed_value) - 0.5)
	)
	var shore: float = _shore(recipe, dx, dz)
	var distance: float = sqrt(dx * dx + dz * dz) / (recipe.radius * wobble)
	var inland: float = 1.0 - distance
	var ground: float = recipe.base_height * _smoothstep(0.0, shore, inland)
	for index: int in recipe.land_blobs.size():
		var blob_inland: float = 1.0 - recipe.blob_distance(index, x, z) / wobble
		var share: float = recipe.land_heights[index]
		ground = maxf(ground, recipe.base_height * share * _smoothstep(0.0, shore, blob_inland))
		inland = maxf(inland, blob_inland)
	if not recipe.bites.is_empty():
		# A bite's rim is a coast too: measured in shares of a 10 cell radius, like the land.
		var cut: float = -recipe.bite_depth(x, z) * wobble / 10.0
		inland = minf(inland, cut)
		ground = minf(ground, recipe.base_height * _smoothstep(0.0, shore, cut))
	var shelf: float = 1.0 - _smoothstep(-0.25, 0.05, inland)
	var result: float = ground - SEA_DEPTH * shelf
	var relief: float = _smoothstep(0.02, 0.3, inland)
	for index: int in recipe.ridge_lines.size():
		var line: Vector4 = recipe.ridge_lines[index]
		var shape: Vector2 = recipe.ridge_shapes[index]
		var gap: float = _segment_distance(x, z, line) / shape.x
		result += relief * shape.y * _bump(gap)
	for hill: Vector4 in recipe.hills:
		var hx: float = x - hill.x
		var hz: float = z - hill.y
		result += relief * hill.w * _bump(sqrt(hx * hx + hz * hz) / hill.z)
	var grain: float = ValueNoise.fractal(x, z, 3.0, recipe.seed_value + 5) - 0.5
	result += relief * recipe.noise_height * grain
	for index: int in recipe.channel_lines.size():
		var shape: Vector2 = recipe.channel_shapes[index]
		var gap: float = _segment_distance(x, z, recipe.channel_lines[index]) / shape.x
		result -= shape.y * _bump(gap)
	return result


## The shore width at a point: recipe.shore, steeper towards the cliff side.
static func _shore(recipe: IslandRecipe, dx: float, dz: float) -> float:
	if recipe.cliff_side == Vector2.ZERO:
		return recipe.shore
	var length: float = sqrt(dx * dx + dz * dz)
	if length < 0.001:
		return recipe.shore
	var facing: float = (dx * recipe.cliff_side.x + dz * recipe.cliff_side.y) / length
	var t: float = _smoothstep(0.05, 0.6, facing)
	return recipe.shore + (recipe.cliff_shore - recipe.shore) * t


static func _scatter(
	terrain: IslandTerrain,
	recipe: IslandRecipe,
	groups: Array[Vector4],
	kind: IslandFeature.Kind,
	salt: int
) -> void:
	var field: Heightfield = terrain.heightfield
	for group_index: int in groups.size():
		var group: Vector4 = groups[group_index]
		var rng: SimRng = SimRng.new(recipe.seed_value * 7919 + salt + group_index * 31)
		var wanted: int = int(group.w)
		var placed: int = 0
		var tries: int = 0
		while placed < wanted and tries < wanted * 40:
			tries += 1
			var ox: float = rng.range_float(-group.z, group.z)
			var oz: float = rng.range_float(-group.z, group.z)
			if ox * ox + oz * oz > group.z * group.z:
				continue
			var cell: Vector2i = Vector2i(floori(group.x + ox), floori(group.y + oz))
			if not _fits_feature(terrain, cell):
				continue
			var jitter: Vector2 = Vector2(rng.range_float(-0.1, 0.1), rng.range_float(-0.1, 0.1))
			var spot: Vector2 = Vector2(float(cell.x) + 0.5, float(cell.y) + 0.5) + jitter
			var ground: Vector3 = Vector3(spot.x, field.height_at(spot.x, spot.y), spot.y)
			var size: float = rng.range_float(0.85, 1.2)
			var spin: float = rng.next_float()
			terrain.features.append(IslandFeature.new(kind, cell, ground, size, spin))
			placed += 1


static func _fits_feature(terrain: IslandTerrain, cell: Vector2i) -> bool:
	var field: Heightfield = terrain.heightfield
	if not field.is_land(cell) or field.cell_min(cell) < FEATURE_MIN_HEIGHT:
		return false
	if field.cell_max(cell) - field.cell_min(cell) > FEATURE_MAX_STEP:
		return false
	return terrain.feature_at(cell) == null


static func _segment_distance(x: float, z: float, line: Vector4) -> float:
	var ax: float = line.x
	var az: float = line.y
	var bx: float = line.z - ax
	var bz: float = line.w - az
	var length_squared: float = bx * bx + bz * bz
	var t: float = 0.0
	if length_squared > 0.0:
		t = clampf(((x - ax) * bx + (z - az) * bz) / length_squared, 0.0, 1.0)
	var px: float = x - (ax + bx * t)
	var pz: float = z - (az + bz * t)
	return sqrt(px * px + pz * pz)


## 1 at the centre, 0 at distance 1 and beyond, smooth.
static func _bump(distance: float) -> float:
	if distance >= 1.0:
		return 0.0
	var inner: float = 1.0 - distance * distance
	return inner * inner


static func _smoothstep(edge0: float, edge1: float, value: float) -> float:
	var t: float = clampf((value - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

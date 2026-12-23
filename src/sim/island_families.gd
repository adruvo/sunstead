class_name IslandFamilies
extends RefCounted
## The families of island shapes the generator varies. Each one is a silhouette a map
## maker would draw on its own: a lobed rise, a long spine, twin isles across a strait,
## twins tied by a sand bar, a crescent bay, a hooked spit, a star of headlands, an atoll
## round a lagoon, a lake that drains to the sea, a river valley, a cliff plateau above a
## beach, a bowl under a ridge, a tall fell, and an island with islets off its coast.
## Each sets the coast, the relief, the water and the extra land of a recipe along a main
## axis; the generator adds coves, trees, rocks and the landmarks afterwards.

## Directions of three headlands as (along the axis, across it): a three pointed star.
const THREE_FINGERS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(-0.5, 0.87), Vector2(-0.5, -0.87)]
## Directions of the islets as (along the axis, across it).
const ISLET_SIDES: Array[Vector2] = [Vector2(1.0, 0.2), Vector2(-0.4, 1.0), Vector2(0.3, -1.0)]


static func shape(
	recipe: IslandRecipe, family: IslandGenerator.Family, axis: Vector2, rng: SimRng
) -> void:
	var side: Vector2 = Vector2(-axis.y, axis.x)
	match family:
		IslandGenerator.Family.RISE:
			_rise(recipe, axis, side, rng)
		IslandGenerator.Family.SPINE:
			_spine(recipe, axis, side, rng)
		IslandGenerator.Family.TWIN:
			_twin(recipe, axis, side, rng, false)
		IslandGenerator.Family.TOMBOLO:
			_twin(recipe, axis, side, rng, true)
		IslandGenerator.Family.BAY:
			_bay(recipe, axis, side, rng)
		IslandGenerator.Family.SPIT:
			_spit(recipe, axis, side, rng)
		IslandGenerator.Family.HEADLANDS:
			_headlands(recipe, axis, side, rng)
		IslandGenerator.Family.ATOLL:
			_atoll(recipe, axis, side, rng)
		IslandGenerator.Family.LAKE:
			_lake(recipe, axis, side, rng)
		IslandGenerator.Family.RIVER:
			_river(recipe, axis, side, rng)
		IslandGenerator.Family.CLIFF:
			_cliff(recipe, axis, side, rng)
		IslandGenerator.Family.BOWL:
			_bowl(recipe, axis, side, rng)
		IslandGenerator.Family.FELL:
			_fell(recipe, axis, side, rng)
		IslandGenerator.Family.ISLETS:
			_islets(recipe, axis, side, rng)


## A unit direction made of the axis and its side, so lobes do not line up with the grid.
static func turn(axis: Vector2, side: Vector2, along: float, across: float) -> Vector2:
	return (axis * along + side * across).normalized()


static func _rise(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(8.6, 9.6)
	for index: int in rng.range_int(2, 3):
		var out: Vector2 = turn(axis, side, rng.range_float(-1.0, 1.0), rng.range_float(-1.0, 1.0))
		var radii: Vector2 = Vector2(rng.range_float(4.2, 5.6), rng.range_float(3.0, 4.0))
		recipe.add_land(c + out * rng.range_float(6.0, 7.6), radii, out, rng.range_float(0.8, 1.0))
	recipe.add_hill(c + axis * rng.range_float(-2.0, 2.0), rng.range_float(4.2, 5.6), 1.5)
	recipe.add_hill(c + side * rng.range_float(3.5, 5.5), 2.8, rng.range_float(0.4, 0.9))


static func _spine(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(5.0, 6.0)
	var bend: float = rng.range_float(-1.6, 1.6)
	for step: float in [-1.0, 0.0, 1.0]:
		var at: Vector2 = c + axis * 6.2 * step + side * bend * absf(step)
		var radii: Vector2 = Vector2(rng.range_float(6.4, 7.0), rng.range_float(6.6, 7.4))
		recipe.add_land(at, radii, axis, 1.0)
	recipe.add_ridge(
		c - axis * 9.0 + side * bend,
		c + axis * 9.0 + side * (bend + rng.range_float(-1.0, 1.0)),
		rng.range_float(2.8, 3.4),
		rng.range_float(1.3, 1.8)
	)


## Two isles; tied ones share a narrow sand bar pinched by the sea on both sides.
static func _twin(
	recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng, tied: bool
) -> void:
	var c: Vector2 = recipe.centre
	var apart: float = rng.range_float(7.2, 7.6)
	recipe.radius = 0.5
	var lean: Vector2 = side * rng.range_float(-1.5, 1.5)
	var big: Vector2 = c - axis * apart + lean
	var small: Vector2 = c + axis * apart - lean
	var big_radii: Vector2 = Vector2(rng.range_float(6.4, 7.0), rng.range_float(10.4, 11.2))
	recipe.add_land(big, big_radii, axis, 1.0)
	var small_radii: Vector2 = Vector2(rng.range_float(5.8, 6.4), rng.range_float(9.4, 10.2))
	recipe.add_land(small, small_radii, axis, 0.9)
	recipe.add_hill(big, rng.range_float(3.2, 4.2), rng.range_float(0.9, 1.6))
	recipe.add_hill(small, rng.range_float(2.6, 3.4), rng.range_float(0.5, 1.2))
	if tied:
		recipe.add_land(c, Vector2(apart, 1.3), axis, 0.6)
		recipe.add_bite(c + side * 4.8, 2.6)
		recipe.add_bite(c - side * 4.8, 2.6)
	else:
		recipe.add_bite(c, rng.range_float(2.0, 2.6))


static func _bay(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(11.0, 12.0)
	recipe.add_bite(c + axis * rng.range_float(8.8, 10.2), rng.range_float(5.4, 6.8))
	recipe.add_hill(c - axis * 4.0, rng.range_float(4.0, 5.0), rng.range_float(0.9, 1.5))
	recipe.add_hill(c + axis * 4.0 + side * 6.5, 2.6, rng.range_float(0.8, 1.4))


## A round island with a long sand spit that hooks back towards it.
static func _spit(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	recipe.centre -= axis * 3.0
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(9.6, 10.4)
	var hook: float = rng.range_float(1.6, 2.4) * (1.0 if rng.chance(0.5) else -1.0)
	var root: Vector2 = c + axis * 9.0
	recipe.add_land(root, Vector2(4.2, 2.4), axis, 0.75)
	recipe.add_land(root + axis * 4.0 + side * hook, Vector2(3.2, 1.5), axis, 0.6)
	var tip: Vector2 = turn(axis, side, 0.3, hook)
	recipe.add_land(root + axis * 6.0 + side * hook * 2.6, Vector2(2.6, 1.3), tip, 0.55)
	recipe.add_hill(c - axis * 2.0, rng.range_float(4.0, 5.0), rng.range_float(1.0, 1.6))


## A small core with three or four long fingers of high ground and coves between them.
static func _headlands(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(8.0, 8.6)
	var outs: Array[Vector2] = []
	if rng.chance(0.5):
		for way: Vector2 in THREE_FINGERS:
			outs.append(turn(axis, side, way.x, way.y))
	else:
		var tilt: float = rng.range_float(0.1, 0.4)
		outs = [
			turn(axis, side, 1.0, tilt),
			turn(axis, side, -tilt, 1.0),
			turn(axis, side, -1.0, -tilt),
			turn(axis, side, tilt, -1.0),
		]
	for out: Vector2 in outs:
		var reach: float = rng.range_float(6.0, 7.0)
		var radii: Vector2 = Vector2(rng.range_float(5.0, 5.8), rng.range_float(3.0, 3.6))
		recipe.add_land(c + out * reach, radii, out, 1.0)
		recipe.add_ridge(c, c + out * (reach + 3.0), 2.6, rng.range_float(0.4, 0.75))


## A ring of land round a lagoon, a pass to the open sea and sometimes an islet inside.
static func _atoll(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(12.6, 13.2)
	recipe.base_height = rng.range_float(0.46, 0.56)
	recipe.wobble = rng.range_float(0.16, 0.24)
	var lagoon: Vector2 = c + side * rng.range_float(-1.0, 1.0)
	recipe.add_bite(lagoon, rng.range_float(5.6, 6.6))
	recipe.add_bite(c + axis * 13.0, rng.range_float(1.8, 2.3))
	if rng.chance(0.6):
		recipe.add_land(lagoon - axis * 1.2, Vector2(1.8, 1.4), side, 0.6)
	recipe.add_hill(c - axis * 9.0 + side * 3.0, 2.6, rng.range_float(0.5, 0.9))


## A lake in the middle that drains to the sea through a short river.
static func _lake(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(11.0, 11.8)
	var lake: Vector2 = c + side * rng.range_float(-1.5, 1.5) - axis * 1.5
	recipe.add_hill(lake + axis * 1.5, rng.range_float(3.0, 3.6), -1.5)
	recipe.add_hill(lake - axis * 1.6 + side * rng.range_float(-1.2, 1.2), 2.8, -1.45)
	var mouth: Vector2 = lake + turn(axis, side, 1.0, rng.range_float(-0.5, 0.5)) * 13.0
	recipe.add_channel(lake + axis * 2.5, mouth, rng.range_float(1.1, 1.4), 1.0)
	recipe.add_ridge(
		c - axis * 8.0 - side * 5.0, c - axis * 8.0 + side * 5.0, 2.4, rng.range_float(1.0, 1.5)
	)


## A spring in the hills and a river that winds down a valley to the sea.
static func _river(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(11.0, 11.8)
	var spring: Vector2 = c - axis * 5.0 + side * rng.range_float(-2.0, 2.0)
	var bend: Vector2 = c + axis * 2.0 + side * rng.range_float(-3.0, 3.0)
	var mouth: Vector2 = c + axis * 13.5 + side * rng.range_float(-2.5, 2.5)
	recipe.add_hill(spring - axis * 2.0, rng.range_float(4.2, 5.0), rng.range_float(1.5, 2.1))
	var width: float = rng.range_float(1.0, 1.3)
	recipe.add_channel(spring, bend, width * 0.8, 1.15)
	recipe.add_channel(bend, mouth, width, 1.15)
	recipe.add_hill(bend + side * 5.0, 3.0, rng.range_float(0.5, 0.9))


## A high plateau that ends in cliffs on one side and slopes to a beach on the other.
static func _cliff(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(10.4, 11.4)
	recipe.base_height = rng.range_float(0.95, 1.2)
	recipe.shore = rng.range_float(0.3, 0.38)
	recipe.cliff_side = axis
	recipe.cliff_shore = rng.range_float(0.04, 0.07)
	recipe.add_land(c - axis * 7.0, Vector2(6.0, 4.5), side, 0.55)
	recipe.add_hill(c + axis * 4.0 + side * rng.range_float(-3.0, 3.0), 4.4, 0.7)
	recipe.add_bite(c + axis * 11.5 + side * rng.range_float(-4.0, 4.0), 2.2)


static func _bowl(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(10.8, 11.6)
	var back: Vector2 = c - axis * 7.0
	recipe.add_ridge(back - side * 6.5, back + side * 1.0, 3.0, rng.range_float(1.3, 1.8))
	recipe.add_ridge(
		back + side * 1.0, back + side * 6.0 + axis * 2.5, 2.8, rng.range_float(1.1, 1.6)
	)
	recipe.add_hill(c + axis * 1.0, 4.8, -0.3)
	recipe.add_bite(c + axis * 11.6, rng.range_float(2.4, 3.2))


static func _fell(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(9.6, 10.4)
	recipe.add_land(c - axis * 6.0 + side * 3.0, Vector2(5.4, 4.0), side, 0.8)
	recipe.add_hill(
		c + axis * rng.range_float(1.0, 3.0), rng.range_float(5.0, 6.0), rng.range_float(2.2, 2.8)
	)
	recipe.add_hill(c - axis * 6.0, 2.5, -0.12)


## A main island with two or three islets off its coast.
static func _islets(recipe: IslandRecipe, axis: Vector2, side: Vector2, rng: SimRng) -> void:
	var c: Vector2 = recipe.centre
	recipe.radius = rng.range_float(10.2, 11.0)
	recipe.add_hill(c + side * rng.range_float(-2.0, 2.0), 4.6, rng.range_float(1.0, 1.6))
	for index: int in rng.range_int(2, 3):
		var way: Vector2 = ISLET_SIDES[index]
		var out: Vector2 = turn(axis, side, way.x, way.y)
		var at: Vector2 = c + out * (recipe.radius + 2.8)
		recipe.add_land(at, Vector2(2.6, 2.1), out, rng.range_float(0.7, 0.9))

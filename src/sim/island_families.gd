class_name IslandFamilies
extends RefCounted
## The families of island shapes the generator varies, each a lesson the campaign taught:
## a wooded rise, a rock spine, twin isles on a sand bar, a bay, a peninsula, a bowl under
## a ridge, a lake in the middle and a tall fell. Each sets the coast, the relief and the
## extra land of a recipe along a main axis; the generator adds trees, rocks and the
## landmark afterwards.


static func shape(
	recipe: IslandRecipe, family: IslandGenerator.Family, axis: Vector2, rng: SimRng
) -> void:
	var side: Vector2 = Vector2(-axis.y, axis.x)
	var c: Vector2 = recipe.centre
	match family:
		IslandGenerator.Family.RISE:
			recipe.radius = rng.range_float(10.4, 11.4)
			recipe.add_hill(
				c + axis * rng.range_float(-2.0, 2.0),
				rng.range_float(4.2, 5.8),
				rng.range_float(1.3, 1.9)
			)
			recipe.add_hill(
				c + side * rng.range_float(4.0, 6.0),
				rng.range_float(2.4, 3.2),
				rng.range_float(0.5, 0.9)
			)
			if rng.chance(0.6):
				recipe.add_hill(c - axis * 5.5 + side * rng.range_float(-2.0, 2.0), 2.6, -0.15)
		IslandGenerator.Family.SPINE:
			recipe.radius = rng.range_float(8.0, 9.0)
			var reach: float = rng.range_float(6.5, 8.0)
			recipe.add_land(c + axis * 5.0, Vector2(6.0, 4.8), axis, 1.0)
			recipe.add_land(c - axis * 5.0, Vector2(5.8, 4.6), axis, 1.0)
			recipe.add_ridge(
				c - axis * reach,
				c + axis * reach + side * rng.range_float(-1.0, 1.0),
				rng.range_float(3.0, 3.6),
				rng.range_float(1.2, 1.6)
			)
		IslandGenerator.Family.TWIN:
			recipe.radius = rng.range_float(6.6, 7.2)
			recipe.centre = c - axis * 5.4
			recipe.add_land(c + axis * 6.0, Vector2(5.6, 5.4), axis, 1.0)
			recipe.add_land(c + axis * 0.4, Vector2(4.4, 1.9), axis, 0.55)
			recipe.add_hill(c - axis * 5.6, 3.2, rng.range_float(0.9, 1.5))
			recipe.add_hill(c + axis * 6.2, 3.0, rng.range_float(0.6, 1.2))
		IslandGenerator.Family.BAY:
			recipe.radius = rng.range_float(10.8, 11.6)
			recipe.add_hill(c + axis * 10.5, rng.range_float(4.6, 5.6), -1.6)
			recipe.add_hill(c + axis * 5.5 + side * 6.0, 2.6, rng.range_float(0.9, 1.4))
			recipe.add_hill(c - axis * 3.0, 4.0, rng.range_float(0.8, 1.3))
		IslandGenerator.Family.PENINSULA:
			recipe.radius = rng.range_float(8.6, 9.6)
			recipe.centre = c - axis * 2.6
			recipe.add_land(
				c + axis * 6.0 + side * rng.range_float(-1.5, 1.5), Vector2(7.2, 2.9), axis, 0.85
			)
			recipe.add_hill(c - axis * 3.5, rng.range_float(3.5, 4.5), rng.range_float(0.8, 1.4))
		IslandGenerator.Family.BOWL:
			recipe.radius = rng.range_float(10.6, 11.4)
			var back: Vector2 = c - axis * 7.0
			recipe.add_ridge(back - side * 6.5, back + side * 1.0, 3.0, rng.range_float(1.3, 1.7))
			recipe.add_ridge(
				back + side * 1.0, back + side * 6.0 + axis * 2.5, 2.8, rng.range_float(1.1, 1.5)
			)
			recipe.add_hill(c + axis * 1.0, 4.8, -0.3)
		IslandGenerator.Family.LAKE:
			# Two hollows side by side make a lake with a waist, not a round pond.
			recipe.radius = rng.range_float(11.2, 11.8)
			var lake: Vector2 = c + side * rng.range_float(-1.5, 1.5)
			recipe.add_hill(lake + axis * 1.7, rng.range_float(3.2, 3.8), -1.5)
			recipe.add_hill(
				lake - axis * 1.9 + side * rng.range_float(-1.2, 1.2),
				rng.range_float(2.6, 3.2),
				-1.45
			)
			recipe.add_hill(c + axis * 7.0 + side * 3.0, 2.8, rng.range_float(0.7, 1.1))
			recipe.add_ridge(
				c - axis * 8.0 - side * 5.0,
				c - axis * 8.0 + side * 5.0,
				2.2,
				rng.range_float(0.9, 1.4)
			)
		IslandGenerator.Family.FELL:
			recipe.radius = rng.range_float(10.2, 11.0)
			recipe.add_hill(
				c + axis * rng.range_float(1.0, 3.5),
				rng.range_float(5.0, 6.2),
				rng.range_float(2.0, 2.6)
			)
			recipe.add_hill(c - axis * 6.0, 2.5, -0.12)

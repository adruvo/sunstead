class_name IslandRecipe
extends RefCounted
## How an island is shaped: coast, ridges, hills, groves and rocks. Hand-made per island in
## src/data/islands.gd; IslandShape turns it into heights and features.

var size: Vector2i = Vector2i(30, 30)
var seed_value: int = 1
var centre: Vector2 = Vector2(15.0, 15.0)
## Radius of the coast in cells and how much it wobbles (0 to 1).
var radius: float = 12.0
var wobble: float = 0.35
var base_height: float = 0.5
var noise_height: float = 0.18
## How far inland (share of the coast distance) the ground takes to rise from the sea to
## base_height: wide sandy beaches at 0.35, steep shores below 0.15.
var shore: float = 0.35
## A side of the island (a unit direction from the centre) whose shore rises as steeply
## as cliff_shore: a cliff coast facing one way, a beach on the other. Zero: no cliffs.
var cliff_side: Vector2 = Vector2.ZERO
var cliff_shore: float = 0.06
## Sea cut into the land: circles (x, z, radius) that make bays, coves, straits and
## lagoons, with a beach around their rim.
var bites: Array[Vector3] = []
## Rivers: lines from (x, z) to (z, w) in cells dug below the sea, with shape (width, depth).
var channel_lines: Array[Vector4] = []
var channel_shapes: Array[Vector2] = []
## Ridges: line from (x, y) to (z, w) in cells, with shape (width, height).
var ridge_lines: Array[Vector4] = []
var ridge_shapes: Array[Vector2] = []
## Hills and dips: (x, z, radius, height). Negative height digs a hollow.
var hills: Array[Vector4] = []
## Groves of trees and rock groups: (x, z, radius, count).
var groves: Array[Vector4] = []
var pine_groves: Array[Vector4] = []
var rock_groups: Array[Vector4] = []
## More land joined to the main coast: ellipses (x, z, radius along, radius across) whose
## long axis points along a direction, each with its own share of base_height (a low sand
## bar, a high headland). Directions, not angles: the rules stay free of sin and cos.
var land_blobs: Array[Vector4] = []
var land_axes: Array[Vector2] = []
var land_heights: PackedFloat64Array = PackedFloat64Array()
## Landmarks: id, the top-left cell of the footprint and a quarter turn.
var landmark_ids: Array[StringName] = []
var landmark_cells: Array[Vector2i] = []
var landmark_turns: PackedInt32Array = PackedInt32Array()


func add_ridge(from: Vector2, to: Vector2, ridge_width: float, height: float) -> IslandRecipe:
	ridge_lines.append(Vector4(from.x, from.y, to.x, to.y))
	ridge_shapes.append(Vector2(ridge_width, height))
	return self


func add_hill(at: Vector2, hill_radius: float, height: float) -> IslandRecipe:
	hills.append(Vector4(at.x, at.y, hill_radius, height))
	return self


func add_grove(at: Vector2, grove_radius: float, count: int) -> IslandRecipe:
	groves.append(Vector4(at.x, at.y, grove_radius, float(count)))
	return self


func add_pines(at: Vector2, grove_radius: float, count: int) -> IslandRecipe:
	pine_groves.append(Vector4(at.x, at.y, grove_radius, float(count)))
	return self


func add_rocks(at: Vector2, group_radius: float, count: int) -> IslandRecipe:
	rock_groups.append(Vector4(at.x, at.y, group_radius, float(count)))
	return self


func add_land(at: Vector2, radii: Vector2, axis: Vector2, height_share: float) -> IslandRecipe:
	land_blobs.append(Vector4(at.x, at.y, radii.x, radii.y))
	var length: float = sqrt(axis.x * axis.x + axis.y * axis.y)
	land_axes.append(Vector2(axis.x / length, axis.y / length))
	land_heights.append(height_share)
	return self


func add_bite(at: Vector2, bite_radius: float) -> IslandRecipe:
	bites.append(Vector3(at.x, at.y, bite_radius))
	return self


func add_channel(from: Vector2, to: Vector2, channel_width: float, depth: float) -> IslandRecipe:
	channel_lines.append(Vector4(from.x, from.y, to.x, to.y))
	channel_shapes.append(Vector2(channel_width, depth))
	return self


## Grows the coast, relief and water of the recipe about a point by a factor (heights
## stay). The generator draws its families at one size and scales each island.
func scale_about(at: Vector2, factor: float) -> void:
	centre = at + (centre - at) * factor
	radius *= factor
	for index: int in land_blobs.size():
		var blob: Vector4 = land_blobs[index]
		var middle: Vector2 = at + (Vector2(blob.x, blob.y) - at) * factor
		land_blobs[index] = Vector4(middle.x, middle.y, blob.z * factor, blob.w * factor)
	for index: int in hills.size():
		var hill: Vector4 = hills[index]
		var middle: Vector2 = at + (Vector2(hill.x, hill.y) - at) * factor
		hills[index] = Vector4(middle.x, middle.y, hill.z * factor, hill.w)
	for index: int in bites.size():
		var bite: Vector3 = bites[index]
		var middle: Vector2 = at + (Vector2(bite.x, bite.y) - at) * factor
		bites[index] = Vector3(middle.x, middle.y, bite.z * factor)
	_scale_lines(ridge_lines, ridge_shapes, at, factor)
	_scale_lines(channel_lines, channel_shapes, at, factor)


static func _scale_lines(
	lines: Array[Vector4], shapes: Array[Vector2], at: Vector2, factor: float
) -> void:
	for index: int in lines.size():
		var line: Vector4 = lines[index]
		var from: Vector2 = at + (Vector2(line.x, line.y) - at) * factor
		var to: Vector2 = at + (Vector2(line.z, line.w) - at) * factor
		lines[index] = Vector4(from.x, from.y, to.x, to.y)
		shapes[index] = Vector2(shapes[index].x * factor, shapes[index].y)


## How far inside a bite a point is, in cells (negative outside it).
func bite_depth(x: float, z: float) -> float:
	var deepest: float = -INF
	for bite: Vector3 in bites:
		var dx: float = x - bite.x
		var dz: float = z - bite.y
		deepest = maxf(deepest, bite.z - sqrt(dx * dx + dz * dz))
	return deepest


func add_landmark(id: StringName, cell: Vector2i, quarter_turns: int) -> IslandRecipe:
	landmark_ids.append(id)
	landmark_cells.append(cell)
	landmark_turns.append(posmod(quarter_turns, 4))
	return self


## Distance in cells past the coast (negative inland), from the main circle and every
## land blob, without the noise wobble. The view uses it for the sea bed and the boat.
func coast_distance(x: float, z: float) -> float:
	var best: float = Vector2(x - centre.x, z - centre.y).length() - radius
	for index: int in land_blobs.size():
		var blob: Vector4 = land_blobs[index]
		var reach: float = (blob.z + blob.w) * 0.5
		best = minf(best, (blob_distance(index, x, z) - 1.0) * reach)
	if not bites.is_empty():
		best = maxf(best, bite_depth(x, z))
	return best


## Distance of a point from blob index in units of its radii: 1 on its rim.
func blob_distance(index: int, x: float, z: float) -> float:
	var blob: Vector4 = land_blobs[index]
	var axis: Vector2 = land_axes[index]
	var dx: float = x - blob.x
	var dz: float = z - blob.y
	var along: float = dx * axis.x + dz * axis.y
	var across: float = -dx * axis.y + dz * axis.x
	var u: float = along / blob.z
	var v: float = across / blob.w
	return sqrt(u * u + v * v)


## A circle (x, z, radius) around all the land, for the boat's rounds.
func bounding_circle() -> Vector3:
	if land_blobs.is_empty():
		return Vector3(centre.x, centre.y, radius)
	var low: Vector2 = centre - Vector2.ONE * radius
	var high: Vector2 = centre + Vector2.ONE * radius
	for blob: Vector4 in land_blobs:
		var reach: float = maxf(blob.z, blob.w)
		low = low.min(Vector2(blob.x, blob.y) - Vector2.ONE * reach)
		high = high.max(Vector2(blob.x, blob.y) + Vector2.ONE * reach)
	var middle: Vector2 = (low + high) * 0.5
	return Vector3(middle.x, middle.y, (high - low).length() * 0.5)

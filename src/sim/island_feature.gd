class_name IslandFeature
extends RefCounted
## A tree, a rock or the island's landmark. It fills its cells and casts shadow through
## its boxes.

enum Kind { ROUND_TREE, PINE, ROCK, LANDMARK }

var kind: Kind
var cell: Vector2i
## Every cell it fills (a landmark can fill several).
var cells: Array[Vector2i] = []
## Landmarks only: the row of src/data/landmarks.gd.
var landmark: StringName = &""
## Where the view puts the model (on the ground) and how big it is.
var position: Vector3
var scale: float
## Turn of the model in quarter turns of a full circle, 0 to 1. View only.
var turn: float
var boxes: Array[AABB] = []


func _init(
	feature_kind: Kind, at_cell: Vector2i, ground: Vector3, size: float, spin: float
) -> void:
	kind = feature_kind
	cell = at_cell
	position = ground
	scale = size
	turn = spin
	cells = [at_cell]
	boxes = shape_boxes(feature_kind, ground, size)


## The landmark id standing with the top-left of its footprint on cell, turned by quarter
## turns (clockwise seen from above, like Placement), on the ground height given.
static func make_landmark(
	id: StringName, at_cell: Vector2i, quarter_turns: int, ground_height: float
) -> IslandFeature:
	var size: Vector2i = Landmarks.footprint(id)
	var turns: int = posmod(quarter_turns, 4)
	var turned: Vector2i = Vector2i(size.y, size.x) if turns % 2 == 1 else size
	var middle: Vector3 = Vector3(
		at_cell.x + turned.x * 0.5, ground_height, at_cell.y + turned.y * 0.5
	)
	# Seen from above a clockwise quarter turn is a negative turn about +y.
	var feature: IslandFeature = IslandFeature.new(
		Kind.LANDMARK, at_cell, middle, 1.0, -float(turns) / 4.0
	)
	feature.landmark = id
	feature.cells = []
	for dz: int in turned.y:
		for dx: int in turned.x:
			feature.cells.append(at_cell + Vector2i(dx, dz))
	feature.boxes = []
	for local: AABB in Landmarks.local_boxes(id):
		var a: Vector3 = _turn(local.position, turns)
		var b: Vector3 = _turn(local.end, turns)
		feature.boxes.append(AABB(middle + a.min(b), (a - b).abs()))
	return feature


static func _turn(point: Vector3, turns: int) -> Vector3:
	var x: float = point.x
	var z: float = point.z
	for _step: int in turns:
		var old_x: float = x
		x = -z
		z = old_x
	return Vector3(x, point.y, z)


## Scored volume of a feature. The models in art/blender/nature.py hug these boxes.
static func shape_boxes(feature_kind: Kind, ground: Vector3, size: float) -> Array[AABB]:
	var result: Array[AABB] = []
	match feature_kind:
		Kind.ROUND_TREE:
			var crown: float = 0.3 * size
			result.append(_box(ground, crown, 0.38 * size, 1.15 * size))
		Kind.PINE:
			result.append(_box(ground, 0.28 * size, 0.25 * size, 0.75 * size))
			result.append(_box(ground, 0.17 * size, 0.75 * size, 1.3 * size))
		Kind.ROCK:
			result.append(_box(ground, 0.3 * size, -0.05, 0.32 * size))
		Kind.LANDMARK:
			pass
	return result


static func _box(ground: Vector3, half: float, bottom: float, top: float) -> AABB:
	return AABB(
		Vector3(ground.x - half, ground.y + bottom, ground.z - half),
		Vector3(half * 2.0, top - bottom, half * 2.0)
	)

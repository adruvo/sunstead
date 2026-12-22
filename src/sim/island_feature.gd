class_name IslandFeature
extends RefCounted
## A tree or a rock that belongs to the island. It fills its cell and casts shadow through
## its boxes.

enum Kind { ROUND_TREE, PINE, ROCK }

var kind: Kind
var cell: Vector2i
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
	boxes = shape_boxes(feature_kind, ground, size)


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
	return result


static func _box(ground: Vector3, half: float, bottom: float, top: float) -> AABB:
	return AABB(
		Vector3(ground.x - half, ground.y + bottom, ground.z - half),
		Vector3(half * 2.0, top - bottom, half * 2.0)
	)

class_name Landmarks
extends RefCounted
## The one-of-a-kind landmark of each island: its footprint in cells and its scored boxes.
## Local frame: the origin is the middle of the footprint on the ground, x east, y up,
## z south, before the landmark's quarter turn. The models in art/blender/landmarks.py
## (named landmark_<id>) hug these boxes; test/unit/world_test.gd checks it.

const BEACON_CAIRN: StringName = &"beacon_cairn"
const GREAT_WILLOW: StringName = &"great_willow"
const BELL_ROCK: StringName = &"bell_rock"

## id: [footprint, [box from, box to, ...]]
const TABLE: Dictionary[StringName, Array] = {
	BEACON_CAIRN:
	[
		Vector2i(1, 1),
		[
			Vector3(-0.38, -0.05, -0.38),
			Vector3(0.38, 0.62, 0.38),
			Vector3(-0.16, 0.62, -0.16),
			Vector3(0.16, 1.55, 0.16),
		],
	],
	GREAT_WILLOW:
	[
		Vector2i(2, 2),
		[
			Vector3(-0.25, 0.0, -0.25),
			Vector3(0.25, 0.7, 0.25),
			Vector3(-0.95, 0.45, -0.95),
			Vector3(0.95, 1.95, 0.95),
		],
	],
	BELL_ROCK:
	[
		Vector2i(2, 2),
		[
			Vector3(-0.95, -0.1, -0.85),
			Vector3(0.95, 1.25, 0.85),
			Vector3(-0.4, 1.25, -0.22),
			Vector3(0.4, 2.05, 0.22),
		],
	],
}


static func ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in TABLE:
		result.append(id)
	return result


static func has(id: StringName) -> bool:
	return TABLE.has(id)


static func footprint(id: StringName) -> Vector2i:
	var row: Array = TABLE[id]
	var size: Vector2i = row[0]
	return size


## Local boxes before turning.
static func local_boxes(id: StringName) -> Array[AABB]:
	var row: Array = TABLE[id]
	var corners: Array = row[1]
	var result: Array[AABB] = []
	for index: int in range(0, corners.size(), 2):
		var low: Vector3 = corners[index]
		var high: Vector3 = corners[index + 1]
		result.append(AABB(low, high - low))
	return result


static func model_name(id: StringName) -> String:
	return "landmark_%s" % id

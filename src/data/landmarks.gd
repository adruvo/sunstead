class_name Landmarks
extends RefCounted
## The one-of-a-kind landmark of each island: its footprint in cells and its scored boxes.
## Local frame: the origin is the middle of the footprint on the ground, x east, y up,
## z south, before the landmark's quarter turn. The models in art/blender/landmarks.py and
## art/blender/summer_autumn_landmarks.py and art/blender/winter_landmarks.py (named
## landmark_<id>) hug these boxes;
## test/unit/world_test.gd checks it. Sea stacks stand on the sea bed, so their boxes
## reach below the ground of their cell.

const BEACON_CAIRN: StringName = &"beacon_cairn"
const GREAT_WILLOW: StringName = &"great_willow"
const BELL_ROCK: StringName = &"bell_rock"
const WRECK: StringName = &"wreck"
const TIDE_STONE: StringName = &"tide_stone"
const STONE_RING: StringName = &"stone_ring"
const CIDER_MILL: StringName = &"cider_mill"
const SEA_STACK: StringName = &"sea_stack"
const ROOKERY_STACK: StringName = &"rookery_stack"
const FROZEN_FALLS: StringName = &"frozen_falls"
const LANTERN_ARCH: StringName = &"lantern_arch"
const YULE_FIR: StringName = &"yule_fir"

## id: [footprint, [box from, box to, ...]]
const TABLE: Dictionary[StringName, Array] = {
	BEACON_CAIRN:
	[
		Vector2i(1, 1),
		[
			Vector3(-0.45, -0.05, -0.45),
			Vector3(0.45, 0.84, 0.45),
			Vector3(-0.2, 0.84, -0.2),
			Vector3(0.2, 2.12, 0.2),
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
	WRECK:
	[
		Vector2i(3, 1),
		[
			Vector3(-1.4, -0.1, -0.42),
			Vector3(1.4, 0.85, 0.42),
			Vector3(0.35, 0.85, -0.08),
			Vector3(0.55, 1.6, 0.08),
		],
	],
	TIDE_STONE:
	[
		Vector2i(1, 1),
		[
			Vector3(-0.28, -0.05, -0.22),
			Vector3(0.28, 1.75, 0.22),
		],
	],
	STONE_RING:
	[
		Vector2i(3, 3),
		[
			Vector3(0.93, 0.0, -0.17),
			Vector3(1.27, 1.0, 0.17),
			Vector3(0.38, 0.0, 0.783),
			Vector3(0.72, 0.8, 1.123),
			Vector3(-0.72, 0.0, 0.783),
			Vector3(-0.38, 1.0, 1.123),
			Vector3(-1.27, 0.0, -0.17),
			Vector3(-0.93, 0.8, 0.17),
			Vector3(-0.72, 0.0, -1.123),
			Vector3(-0.38, 1.0, -0.783),
			Vector3(0.38, 0.0, -1.123),
			Vector3(0.72, 0.8, -0.783),
			Vector3(-0.3, 0.0, -0.3),
			Vector3(0.3, 0.55, 0.3),
		],
	],
	CIDER_MILL:
	[
		Vector2i(2, 2),
		[
			Vector3(-0.8, 0.0, -0.8),
			Vector3(0.8, 0.75, 0.8),
			Vector3(-0.9, 0.75, -0.9),
			Vector3(0.9, 1.05, 0.9),
			Vector3(-0.5, 1.05, -0.5),
			Vector3(0.5, 1.45, 0.5),
		],
	],
	SEA_STACK:
	[
		Vector2i(1, 1),
		[
			Vector3(-0.45, -1.2, -0.45),
			Vector3(0.45, 3.0, 0.45),
		],
	],
	ROOKERY_STACK:
	[
		Vector2i(2, 2),
		[
			Vector3(-0.9, -1.2, -0.85),
			Vector3(0.9, 1.1, 0.85),
			Vector3(-0.62, 1.1, -0.58),
			Vector3(0.62, 2.55, 0.58),
			Vector3(-0.42, 2.55, -0.38),
			Vector3(0.42, 2.85, 0.38),
		],
	],
	FROZEN_FALLS:
	[
		Vector2i(3, 2),
		[
			Vector3(-1.45, -0.1, -0.95),
			Vector3(1.45, 1.7, 0.95),
			Vector3(-0.9, 1.7, -0.7),
			Vector3(0.9, 2.1, 0.8),
			Vector3(-0.55, 2.1, -0.62),
			Vector3(0.65, 2.5, 0.2),
			Vector3(-0.15, 2.5, -0.45),
			Vector3(0.45, 2.76, -0.05),
		],
	],
	LANTERN_ARCH:
	[
		Vector2i(3, 1),
		[
			Vector3(-1.45, -0.1, -0.4),
			Vector3(-0.8, 1.25, 0.4),
			Vector3(0.8, -0.1, -0.4),
			Vector3(1.45, 1.25, 0.4),
			Vector3(-1.45, 1.25, -0.36),
			Vector3(1.45, 1.75, 0.36),
		],
	],
	YULE_FIR:
	[
		Vector2i(1, 1),
		[
			Vector3(-0.12, 0.0, -0.12),
			Vector3(0.12, 0.4, 0.12),
			Vector3(-0.48, 0.35, -0.48),
			Vector3(0.48, 1.6, 0.48),
			Vector3(-0.34, 1.6, -0.34),
			Vector3(0.34, 2.6, 0.34),
			Vector3(-0.16, 2.6, -0.16),
			Vector3(0.16, 3.35, 0.16),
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

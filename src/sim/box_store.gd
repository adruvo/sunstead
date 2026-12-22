class_name BoxStore
extends RefCounted
## All shadow boxes on the island (trees, rocks, buildings) with a grid that lists, per
## cell, the boxes within one cell of it, so a ray only tests boxes near its path.

## Owner id of island features (trees and rocks). Buildings use their placement index.
const FEATURE_OWNER: int = -1
## Owner id that matches no box: pass it when no box should be skipped.
const NOBODY: int = -2

var width: int
var depth: int
var boxes: Array[AABB] = []
var owners: PackedInt32Array = PackedInt32Array()
var top: float = 0.0
var _cells: Array[PackedInt32Array] = []


func _init(cells_wide: int, cells_deep: int) -> void:
	width = cells_wide
	depth = cells_deep
	for _index: int in width * depth:
		_cells.append(PackedInt32Array())


func add(owner: int, parts: Array[AABB]) -> void:
	for part: AABB in parts:
		var index: int = boxes.size()
		boxes.append(part)
		owners.append(owner)
		top = maxf(top, part.end.y)
		var from_x: int = maxi(floori(part.position.x) - 1, 0)
		var from_z: int = maxi(floori(part.position.z) - 1, 0)
		var to_x: int = mini(floori(part.end.x) + 1, width - 1)
		var to_z: int = mini(floori(part.end.z) + 1, depth - 1)
		for z: int in range(from_z, to_z + 1):
			for x: int in range(from_x, to_x + 1):
				_cells[z * width + x].append(index)


## Box indices registered at a cell (boxes within one cell of it).
func near(x: int, z: int) -> PackedInt32Array:
	if x < 0 or z < 0 or x >= width or z >= depth:
		return PackedInt32Array()
	return _cells[z * width + x]


func duplicate_store() -> BoxStore:
	var copy: BoxStore = BoxStore.new(width, depth)
	copy.boxes = boxes.duplicate()
	copy.owners = owners.duplicate()
	copy.top = top
	for index: int in _cells.size():
		copy._cells[index] = _cells[index].duplicate()
	return copy


## Slab test: does the ray from origin along direction pass through the box (t > 0)?
static func ray_hits(origin: Vector3, direction: Vector3, part: AABB) -> bool:
	var t_near: float = 0.0
	var t_far: float = INF
	for axis: int in 3:
		var o: float = origin[axis]
		var d: float = direction[axis]
		var low: float = part.position[axis]
		var high: float = low + part.size[axis]
		if absf(d) < 0.0000001:
			if o <= low or o >= high:
				return false
			continue
		var t1: float = (low - o) / d
		var t2: float = (high - o) / d
		if t1 > t2:
			var swap: float = t1
			t1 = t2
			t2 = swap
		t_near = maxf(t_near, t1)
		t_far = minf(t_far, t2)
		if t_near >= t_far:
			return false
	return t_far > 0.0001

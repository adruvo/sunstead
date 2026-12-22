class_name Placement
extends RefCounted
## A building kind standing on a cell with a rotation. Gives everything in world
## coordinates. Rotation r turns the building r quarter turns clockwise seen from above:
## the door faces south, west, north, east for r = 0, 1, 2, 3.

var kind: BuildingKind
var cell: Vector2i
var rotation: int
## Height of the plinth top: the highest terrain corner under the footprint.
var base: float
var boxes: Array[AABB] = []
var probes: PackedVector3Array = PackedVector3Array()
var cells: Array[Vector2i] = []


func _init(building: BuildingKind, at_cell: Vector2i, turns: int, base_height: float) -> void:
	kind = building
	cell = at_cell
	rotation = posmod(turns, 4)
	base = base_height
	var turned: Vector2i = kind.turned_size(rotation)
	for dz: int in turned.y:
		for dx: int in turned.x:
			cells.append(cell + Vector2i(dx, dz))
	for part: AABB in kind.boxes:
		var a: Vector3 = to_world(part.position)
		var b: Vector3 = to_world(part.end)
		boxes.append(AABB(a.min(b), (a - b).abs()))
	for point: Vector3 in kind.probes:
		probes.append(to_world(point))


## Footprint cells of a kind at a cell, without building a placement.
static func footprint(building: BuildingKind, at_cell: Vector2i, turns: int) -> Array[Vector2i]:
	var turned: Vector2i = building.turned_size(posmod(turns, 4))
	var result: Array[Vector2i] = []
	for dz: int in turned.y:
		for dx: int in turned.x:
			result.append(at_cell + Vector2i(dx, dz))
	return result


## World point of a local point (see BuildingKind for the local frame).
func to_world(local: Vector3) -> Vector3:
	var half: Vector2 = Vector2(kind.size) * 0.5
	var vx: float = local.x - half.x
	var vz: float = local.z - half.y
	for _turn: int in rotation:
		var old_x: float = vx
		vx = -vz
		vz = old_x
	var turned_half: Vector2 = Vector2(kind.turned_size(rotation)) * 0.5
	return Vector3(
		float(cell.x) + turned_half.x + vx, base + local.y, float(cell.y) + turned_half.y + vz
	)


## Centre of the footprint on the ground plane.
func centre() -> Vector2:
	var turned: Vector2 = Vector2(kind.turned_size(rotation))
	return Vector2(cell) + turned * 0.5


## Union of all boxes.
func bounds() -> AABB:
	var result: AABB = boxes[0]
	for part: AABB in boxes:
		result = result.merge(part)
	return result

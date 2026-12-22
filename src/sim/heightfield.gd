class_name Heightfield
extends RefCounted
## Terrain heights at the corners of a grid of cells. Cell (x, z) covers [x, x + 1] by
## [z, z + 1] in world units. Heights are quantized to 1/1024 so they are the same on every
## platform. Below 0 is sea.

const QUANTUM: float = 1024.0
## A cell is land when its mean height is above this.
const LAND_LEVEL: float = 0.12
## Largest height difference inside a footprint that a building may stand on.
const MAX_STEP: float = 0.6
const SEA_FLOOR: float = -1.0

var width: int
var depth: int
var _corners: PackedFloat64Array = PackedFloat64Array()
var _max_height: float = 0.0


func _init(cells_wide: int, cells_deep: int) -> void:
	width = cells_wide
	depth = cells_deep
	_corners.resize((width + 1) * (depth + 1))
	_corners.fill(SEA_FLOOR)
	_max_height = SEA_FLOOR


func set_corner(x: int, z: int, height: float) -> void:
	var value: float = roundf(height * QUANTUM) / QUANTUM
	_corners[z * (width + 1) + x] = value
	_max_height = maxf(_max_height, value)


func corner(x: int, z: int) -> float:
	return _corners[z * (width + 1) + x]


func max_height() -> float:
	return _max_height


func contains_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < depth


## Bilinear height at a world position. Sea floor outside the grid.
func height_at(x: float, z: float) -> float:
	if x < 0.0 or z < 0.0 or x >= float(width) or z >= float(depth):
		return SEA_FLOOR
	var ix: int = int(x)
	var iz: int = int(z)
	var fx: float = x - float(ix)
	var fz: float = z - float(iz)
	var row: int = width + 1
	var at: int = iz * row + ix
	var top: float = _corners[at] + (_corners[at + 1] - _corners[at]) * fx
	var bottom: float = _corners[at + row] + (_corners[at + row + 1] - _corners[at + row]) * fx
	return top + (bottom - top) * fz


func cell_min(cell: Vector2i) -> float:
	return minf(
		minf(corner(cell.x, cell.y), corner(cell.x + 1, cell.y)),
		minf(corner(cell.x, cell.y + 1), corner(cell.x + 1, cell.y + 1))
	)


func cell_max(cell: Vector2i) -> float:
	return maxf(
		maxf(corner(cell.x, cell.y), corner(cell.x + 1, cell.y)),
		maxf(corner(cell.x, cell.y + 1), corner(cell.x + 1, cell.y + 1))
	)


func cell_mean(cell: Vector2i) -> float:
	var total: float = (
		corner(cell.x, cell.y)
		+ corner(cell.x + 1, cell.y)
		+ corner(cell.x, cell.y + 1)
		+ corner(cell.x + 1, cell.y + 1)
	)
	return total * 0.25


func is_land(cell: Vector2i) -> bool:
	return contains_cell(cell) and cell_mean(cell) > LAND_LEVEL and cell_min(cell) > 0.0


## True when a land cell touches the sea on one of its four sides.
func is_shore(cell: Vector2i) -> bool:
	if not is_land(cell):
		return false
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not is_land(cell + step):
			return true
	return false


## True when the ray from origin along direction passes below the terrain before it rises
## above the highest point of the island. Steps of a quarter cell.
func blocks(origin: Vector3, direction: Vector3) -> bool:
	if direction.y <= 0.0:
		return true
	if origin.y >= _max_height:
		return false
	var flat: float = sqrt(direction.x * direction.x + direction.z * direction.z)
	if flat < 0.000001:
		return false
	var step: float = 0.25 / flat
	var limit: float = (_max_height - origin.y) / direction.y
	var t: float = step
	while t <= limit:
		var x: float = origin.x + direction.x * t
		var z: float = origin.z + direction.z * t
		if x < 0.0 or z < 0.0 or x >= float(width) or z >= float(depth):
			return false
		if origin.y + direction.y * t < height_at(x, z) - 0.001:
			return true
		t += step
	return false

class_name ShadowSolver
extends RefCounted
## Decides for a point and each of the 16 sun samples whether it stands in the sun. Uses the
## terrain and the boxes in a BoxStore. Bit i of a mask is set when sample i is lit.

const ALL_LIT: int = 0xFFFF

var heightfield: Heightfield
var sun: SunPath
var store: BoxStore
var _stamps: PackedInt32Array = PackedInt32Array()
var _ray: int = 0


func _init(field: Heightfield, sun_path: SunPath, box_store: BoxStore) -> void:
	heightfield = field
	sun = sun_path
	store = box_store


## Lit mask of a point. Boxes of skip_owner are ignored; extra boxes (a building not yet
## placed) are tested as well.
func lit_mask(point: Vector3, skip_owner: int, extra: Array[AABB]) -> int:
	var mask: int = 0
	for index: int in SunPath.SAMPLES:
		var direction: Vector3 = sun.sample(index)
		if _is_lit(point, direction, skip_owner, extra):
			mask |= 1 << index
	return mask


## Clears the bits of mask whose rays pass through one of the boxes. For a new building:
## it can only take light away from others.
static func shade_by(
	mask: int, point: Vector3, sun_path: SunPath, parts: Array[AABB], bounds: AABB
) -> int:
	var result: int = mask
	for index: int in SunPath.SAMPLES:
		var bit: int = 1 << index
		if result & bit == 0:
			continue
		var direction: Vector3 = sun_path.sample(index)
		if not BoxStore.ray_hits(point, direction, bounds):
			continue
		for part: AABB in parts:
			if BoxStore.ray_hits(point, direction, part):
				result &= ~bit
				break
	return result


func _is_lit(point: Vector3, direction: Vector3, skip_owner: int, extra: Array[AABB]) -> bool:
	for part: AABB in extra:
		if BoxStore.ray_hits(point, direction, part):
			return false
	if heightfield.blocks(point, direction):
		return false
	return not _boxes_block(point, direction, skip_owner)


func _boxes_block(point: Vector3, direction: Vector3, skip_owner: int) -> bool:
	if store.boxes.is_empty() or point.y >= store.top or direction.y <= 0.0:
		return direction.y <= 0.0
	if _stamps.size() < store.boxes.size():
		_stamps.resize(store.boxes.size() + 64)
	_ray += 1
	var flat: float = sqrt(direction.x * direction.x + direction.z * direction.z)
	var limit: float = (store.top - point.y) / direction.y
	var step: float = 0.25 / flat if flat > 0.000001 else limit + 1.0
	var t: float = 0.0
	var last_x: int = -100000
	var last_z: int = -100000
	while t <= limit + step:
		var x: int = floori(point.x + direction.x * t)
		var z: int = floori(point.z + direction.z * t)
		if x < -1 or z < -1 or x > store.width or z > store.depth:
			return false
		if x != last_x or z != last_z:
			last_x = x
			last_z = z
			for index: int in store.near(x, z):
				if _stamps[index] == _ray:
					continue
				_stamps[index] = _ray
				if store.owners[index] == skip_owner:
					continue
				if BoxStore.ray_hits(point, direction, store.boxes[index]):
					return true
		t += step
	return false

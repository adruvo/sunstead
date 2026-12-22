class_name Walkers
extends Node3D
## Villagers walking the footpaths between the buildings (VillageGround), stopping at the
## ends before they turn back. Instanced, one draw call per look. View only.

const PER_PATH: float = 0.6
const MOST: int = 10
const SPEED: float = 0.22
const LOOKS: int = 3

var _set: InstancedSet
var _field: Heightfield
var _paths: Array[PackedVector2Array] = []
var _lengths: PackedFloat32Array = PackedFloat32Array()
var _walkers: Array[Walker] = []


func setup(library: ModelLibrary, field: Heightfield) -> void:
	name = "Walkers"
	_field = field
	_set = InstancedSet.new()
	_set.setup(library, true)
	add_child(_set)


## New paths: walkers are spread over them again (stable per path count).
func set_paths(paths: Array[PackedVector2Array]) -> void:
	_paths = paths
	_lengths.clear()
	for line: PackedVector2Array in paths:
		_lengths.append(_length(line))
	_walkers.clear()
	var wanted: int = mini(ceili(paths.size() * PER_PATH), MOST)
	for index: int in wanted:
		var path: int = (index * 5 + 1) % paths.size()
		var walker: Walker = Walker.new()
		walker.path = path
		walker.at = _lengths[path] * fposmod(index * 0.37, 1.0)
		walker.way = 1.0 if index % 2 == 0 else -1.0
		walker.look = index % LOOKS
		_walkers.append(walker)
	advance(0.0)


func walker_count() -> int:
	return _walkers.size()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_set.clear()
	for walker: Walker in _walkers:
		_step(walker, delta)
		var line: PackedVector2Array = _paths[walker.path]
		var spot: Vector2 = point_at(line, walker.at)
		var next: float = clampf(walker.at + walker.way * 0.05, 0.0, _lengths[walker.path])
		var ahead: Vector2 = point_at(line, next) - spot
		if ahead.length() > 0.0001:
			walker.yaw = atan2(ahead.x, ahead.y)
		var bob: float = absf(sin(walker.at * 40.0)) * 0.012 if walker.rest <= 0.0 else 0.0
		var height: float = _field.height_at(spot.x, spot.y) + bob
		_set.add(
			"villager_%d" % walker.look,
			Transform3D(Basis(Vector3.UP, walker.yaw), Vector3(spot.x, height, spot.y))
		)
	_set.commit()


## The point a distance along a polyline.
static func point_at(line: PackedVector2Array, distance: float) -> Vector2:
	var left: float = distance
	for index: int in line.size() - 1:
		var piece: float = line[index].distance_to(line[index + 1])
		if left <= piece and piece > 0.0:
			return line[index].lerp(line[index + 1], left / piece)
		left -= piece
	return line[line.size() - 1]


func _step(walker: Walker, delta: float) -> void:
	if walker.rest > 0.0:
		walker.rest -= delta
		return
	var length: float = _lengths[walker.path]
	walker.at += walker.way * SPEED * delta
	if walker.at <= 0.0 or walker.at >= length:
		walker.at = clampf(walker.at, 0.0, length)
		walker.way = -walker.way
		walker.rest = 1.5 + fposmod(walker.at * 7.3, 2.5)


static func _length(line: PackedVector2Array) -> float:
	var total: float = 0.0
	for index: int in line.size() - 1:
		total += line[index].distance_to(line[index + 1])
	return total


## One villager: which path, how far along it, which way, how long it still rests.
class Walker:
	extends RefCounted
	var path: int = 0
	var at: float = 0.0
	var way: float = 1.0
	var rest: float = 0.0
	var look: int = 0
	var yaw: float = 0.0

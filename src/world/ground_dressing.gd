class_name GroundDressing
extends Node3D
## Low plants and stones on free land, one MultiMesh per model: grass tufts everywhere,
## wild flowers in meadow patches, bushes around the trees and on slopes, pebbles on slopes,
## near rocks and on the beach, driftwood on the sand. View only, too low to matter for
## the score and drawn without shadows. Whatever stands on a building's cells or on a
## footpath is hidden, and comes back on undo.

const MODELS: Array[String] = [
	"tuft_0",
	"tuft_1",
	"tuft_2",
	"flowers_0",
	"flowers_1",
	"flowers_2",
	"bush_0",
	"bush_1",
	"bush_2",
	"pebbles_0",
	"pebbles_1",
	"pebbles_2",
	"driftwood_0",
	"driftwood_1",
	"driftwood_2",
]
const TUFT: int = 0
const FLOWERS: int = 3
const BUSH: int = 6
const PEBBLES: int = 9
const DRIFTWOOD: int = 12
const BEACH_TOP: float = 0.34
const FLAT_STEP: float = 0.35
const PATH_CLEARANCE: float = 0.26

## Shares of grass tufts and wild flowers that stand up (Seasons look "grass", "flowers").
var grass_share: float = 1.0
var flower_share: float = 1.0
var _state: IslandState
var _paths: Array[PackedVector2Array] = []
var _multis: Array[MultiMesh] = []
var _transforms: Array[Array] = []
var _layer: PackedInt32Array = PackedInt32Array()
var _slot: PackedInt32Array = PackedInt32Array()
var _spot: PackedVector2Array = PackedVector2Array()
var _by_cell: Dictionary[Vector2i, PackedInt32Array] = {}
var _hidden: Dictionary[int, bool] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _patches: FastNoiseLite = FastNoiseLite.new()


## Lays the dressing for a season's shares of grass and flowers, replacing what was laid
## before. The same seed puts every stone and bush on the same spot in every season; only
## how much grass and how many flowers stand up changes.
func dress(
	terrain: IslandTerrain, library: ModelLibrary, dressing_seed: int, grass: float, flowers: float
) -> void:
	grass_share = grass
	flower_share = flowers
	for child: Node in get_children():
		child.free()
	_multis.clear()
	_transforms.clear()
	_layer.clear()
	_slot.clear()
	_spot.clear()
	_by_cell.clear()
	_hidden.clear()
	_build(terrain, library, dressing_seed)
	if _state != null:
		refresh(_state, _paths)


func _build(terrain: IslandTerrain, library: ModelLibrary, dressing_seed: int) -> void:
	for model_name: String in MODELS:
		_transforms.append([])
	_rng.seed = dressing_seed
	_patches.seed = dressing_seed
	_patches.frequency = 0.11
	var near_trees: Dictionary[Vector2i, bool] = _around_features(terrain, false)
	var near_rocks: Dictionary[Vector2i, bool] = _around_features(terrain, true)
	var field: Heightfield = terrain.heightfield
	for z: int in field.depth:
		for x: int in field.width:
			var cell: Vector2i = Vector2i(x, z)
			if field.is_land(cell) and terrain.feature_at(cell) == null:
				_dress_cell(field, cell, near_trees.has(cell), near_rocks.has(cell))
	for layer: int in MODELS.size():
		var multi: MultiMesh = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = library.mesh_of(MODELS[layer])
		var list: Array = _transforms[layer]
		multi.instance_count = list.size()
		for index: int in list.size():
			var placed: Transform3D = list[index]
			multi.set_instance_transform(index, placed)
		var holder: MultiMeshInstance3D = MultiMeshInstance3D.new()
		holder.multimesh = multi
		holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.name = MODELS[layer].to_pascal_case()
		add_child(holder)
		_multis.append(multi)


## Hides the dressing under buildings and on paths, shows the rest.
func refresh(state: IslandState, paths: Array[PackedVector2Array]) -> void:
	_state = state
	_paths = paths
	var hide: Dictionary[int, bool] = {}
	for placed: Placement in state.placements:
		for cell: Vector2i in placed.cells:
			for id: int in _by_cell.get(cell, PackedInt32Array()):
				hide[id] = true
	for line: PackedVector2Array in paths:
		for index: int in line.size() - 1:
			_hide_near(line[index], line[index + 1], hide)
	for id: int in _hidden:
		if not hide.has(id):
			_set_shown(id, true)
	for id: int in hide:
		if not _hidden.has(id):
			_set_shown(id, false)
	_hidden = hide


func instance_count() -> int:
	return _layer.size()


func hidden_count() -> int:
	return _hidden.size()


func _dress_cell(field: Heightfield, cell: Vector2i, by_tree: bool, by_rock: bool) -> void:
	var low: float = field.cell_min(cell)
	var step: float = field.cell_max(cell) - low
	var patch: float = _patches.get_noise_2d(cell.x, cell.y)
	if low < BEACH_TOP:
		if _rng.randf() < 0.12:
			_put(field, cell, PEBBLES, 0.8, 1.3)
		if low < 0.16 and _rng.randf() < 0.06:
			_put(field, cell, DRIFTWOOD, 0.8, 1.2)
		return
	var tufts: int = 3 if step <= FLAT_STEP else 2
	# Every chance is drawn and every spot is rolled in every season, so the dice stay in
	# step and only the season's shares decide what stands.
	for count: int in tufts:
		_put(field, cell, TUFT, 0.8, 1.5, _rng.randf() < grass_share)
	var flower_chance: float = (0.04 + 0.6 * smoothstep(0.15, 0.55, patch)) * flower_share
	for count: int in 2:
		_put(field, cell, FLOWERS, 0.9, 1.5, _rng.randf() < flower_chance)
	var bush_chance: float = 0.03 + (0.3 if by_tree else 0.0) + (0.12 if step > FLAT_STEP else 0.0)
	if _rng.randf() < bush_chance:
		_put(field, cell, BUSH, 0.8, 1.35)
	var stone_chance: float = 0.04 + (0.35 if by_rock else 0.0) + (0.3 if step > FLAT_STEP else 0.0)
	if _rng.randf() < stone_chance:
		_put(field, cell, PEBBLES, 0.9, 1.6)


func _put(
	field: Heightfield,
	cell: Vector2i,
	first: int,
	smallest: float,
	largest: float,
	stands: bool = true
) -> void:
	var layer: int = first + _rng.randi_range(0, 2)
	var spot: Vector2 = Vector2(
		cell.x + _rng.randf_range(0.1, 0.9), cell.y + _rng.randf_range(0.1, 0.9)
	)
	var ground: Vector3 = Vector3(spot.x, field.height_at(spot.x, spot.y) - 0.01, spot.y)
	var turn: Basis = Basis(Vector3.UP, _rng.randf() * TAU).scaled(
		Vector3.ONE * _rng.randf_range(smallest, largest)
	)
	if not stands:
		return
	var list: Array = _transforms[layer]
	var id: int = _layer.size()
	_layer.append(layer)
	_slot.append(list.size())
	_spot.append(spot)
	list.append(Transform3D(turn, ground))
	if not _by_cell.has(cell):
		_by_cell[cell] = PackedInt32Array()
	_by_cell[cell].append(id)


func _hide_near(a: Vector2, b: Vector2, hide: Dictionary[int, bool]) -> void:
	var low: Vector2i = Vector2i((a.min(b) - Vector2.ONE * PATH_CLEARANCE).floor())
	var high: Vector2i = Vector2i((a.max(b) + Vector2.ONE * PATH_CLEARANCE).floor())
	for z: int in range(low.y, high.y + 1):
		for x: int in range(low.x, high.x + 1):
			for id: int in _by_cell.get(Vector2i(x, z), PackedInt32Array()):
				var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(_spot[id], a, b)
				if nearest.distance_to(_spot[id]) < PATH_CLEARANCE:
					hide[id] = true


func _set_shown(id: int, shown: bool) -> void:
	var layer: int = _layer[id]
	var placed: Transform3D = _transforms[layer][_slot[id]]
	if not shown:
		placed = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), placed.origin)
	_multis[layer].set_instance_transform(_slot[id], placed)


## Cells next to the trees (or next to the rocks).
static func _around_features(terrain: IslandTerrain, rocks: bool) -> Dictionary[Vector2i, bool]:
	var cells: Dictionary[Vector2i, bool] = {}
	for feature: IslandFeature in terrain.features:
		if (feature.kind == IslandFeature.Kind.ROCK) != rocks:
			continue
		for cell: Vector2i in feature.cells:
			for z: int in range(-1, 2):
				for x: int in range(-1, 2):
					cells[cell + Vector2i(x, z)] = true
	return cells

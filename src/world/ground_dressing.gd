class_name GroundDressing
extends Node3D
## Grass tufts and wild flowers on free land, drawn with MultiMesh. Tufts under a building
## are hidden when it is placed and come back on undo.

const PER_CELL: int = 3
const FLOWER_CHANCE: float = 0.12
const BEACH_TOP: float = 0.34
const MAX_STEP: float = 0.35

var _layers: Array[MultiMesh] = []
## Instance transforms per layer, and per cell the [layer, index] pairs on it.
var _transforms: Array[Array] = []
var _by_cell: Dictionary[Vector2i, Array] = {}


func build(terrain: IslandTerrain, library: ModelLibrary, dressing_seed: int) -> void:
	var models: Array[String] = [
		"tuft_0", "tuft_1", "tuft_2", "flowers_0", "flowers_1", "flowers_2"
	]
	for model_name: String in models:
		_transforms.append([])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = dressing_seed
	var field: Heightfield = terrain.heightfield
	for z: int in field.depth:
		for x: int in field.width:
			var cell: Vector2i = Vector2i(x, z)
			if not _grassy(terrain, cell):
				continue
			for count: int in PER_CELL:
				var spot: Vector2 = Vector2(x + rng.randf(), z + rng.randf())
				var layer: int = rng.randi_range(0, 2)
				if rng.randf() < FLOWER_CHANCE:
					layer += 3
				var ground: Vector3 = Vector3(spot.x, field.height_at(spot.x, spot.y), spot.y)
				var spin: Basis = Basis(Vector3.UP, rng.randf() * TAU).scaled(
					Vector3.ONE * rng.randf_range(0.8, 1.5)
				)
				var list: Array = _transforms[layer]
				var pair: Array[int] = [layer, list.size()]
				list.append(Transform3D(spin, ground))
				if not _by_cell.has(cell):
					_by_cell[cell] = []
				_by_cell[cell].append(pair)
	for layer: int in models.size():
		var multi: MultiMesh = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = library.mesh_of(models[layer])
		var list: Array = _transforms[layer]
		multi.instance_count = list.size()
		for index: int in list.size():
			var placed: Transform3D = list[index]
			multi.set_instance_transform(index, placed)
		var holder: MultiMeshInstance3D = MultiMeshInstance3D.new()
		holder.multimesh = multi
		holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.name = models[layer].capitalize().replace(" ", "")
		add_child(holder)
		_layers.append(multi)


## Hides or shows the dressing on a set of cells.
func set_cells_free(cells: Array[Vector2i], free: bool) -> void:
	for cell: Vector2i in cells:
		if not _by_cell.has(cell):
			continue
		for pair: Array in _by_cell[cell]:
			var layer: int = pair[0]
			var index: int = pair[1]
			var shown: Transform3D = _transforms[layer][index]
			var hidden: Transform3D = Transform3D(
				Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), shown.origin
			)
			_layers[layer].set_instance_transform(index, shown if free else hidden)


static func _grassy(terrain: IslandTerrain, cell: Vector2i) -> bool:
	var field: Heightfield = terrain.heightfield
	if not field.is_land(cell) or field.cell_min(cell) < BEACH_TOP:
		return false
	if field.cell_max(cell) - field.cell_min(cell) > MAX_STEP:
		return false
	return terrain.feature_at(cell) == null

class_name TerrainMesh
extends RefCounted
## Builds the ground meshes: the island three times finer than the cells and the sea bed
## around it. Below the waterline the bed falls away from the coast (view only; the rules
## never look under water), so the sea runs from teal shallows to deep blue.
## Vertex colour carries ground hints for the terrain shader: r hollows, g fallen leaves
## under the round trees, b needles and shade under the pines.

const STEPS_PER_CELL: int = 3
const SHELF: float = -0.7
const DEEPEST: float = -7.5
const FALL_PER_UNIT: float = 0.42
const BED_SIZE: int = 180
const BED_STEP: int = 2
const LEAF_REACH: float = 1.35
const PINE_REACH: float = 1.0
## Under water the bed takes over fully at the edge of the grid, so the land mesh meets
## the sea bed mesh without a step.
const BORDER_BLEND: float = 2.0

## Triangle lists of the grids, by (columns, rows); the same for every island.
static var _indices: Dictionary[Vector2i, PackedInt32Array] = {}


## Height of the visible ground: the island down to a little under the waterline, then
## blending into a bed that falls away with the distance past the coast. Continuous at the
## edge of the grid.
## Dry land is the heightfield itself; only wet ground asks the coast for the sea bed
## (the costly part, about ten calls per vertex of the land mesh).
static func ground_height(field: Heightfield, coast: IslandRecipe, x: float, z: float) -> float:
	if x < 0.0 or z < 0.0 or x > float(field.width) or z > float(field.depth):
		return _deep(coast, x, z)
	var land: float = field.height_at(minf(x, field.width - 0.0001), minf(z, field.depth - 0.0001))
	if land >= 0.0:
		return land
	var deep: float = _deep(coast, x, z)
	var under: float = clampf((-land - 0.2) / 0.5, 0.0, 1.0)
	var edge: float = minf(minf(x, z), minf(field.width - x, field.depth - z))
	var wet: float = clampf(-land / 0.2, 0.0, 1.0)
	var border: float = clampf(1.0 - edge / BORDER_BLEND, 0.0, 1.0) * wet
	return lerpf(lerpf(land, minf(land, deep), under), deep, border)


## coast: the island's recipe, whose coast_distance shapes the sea bed. The ground is
## sampled once on a padded grid of the vertex spacing; normals and hollows read the grid.
static func land(terrain: IslandTerrain, coast: IslandRecipe) -> ArrayMesh:
	var field: Heightfield = terrain.heightfield
	var columns: int = field.width * STEPS_PER_CELL + 1
	var rows: int = field.depth * STEPS_PER_CELL + 1
	var step: float = 1.0 / float(STEPS_PER_CELL)
	var grid: HeightGrid = HeightGrid.new(field, coast, columns, rows, step)
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colours: PackedColorArray = PackedColorArray()
	vertices.resize(columns * rows)
	normals.resize(columns * rows)
	colours.resize(columns * rows)
	for row: int in rows:
		for column: int in columns:
			var index: int = row * columns + column
			vertices[index] = Vector3(column * step, grid.at(column, row), row * step)
			normals[index] = grid.normal(column, row)
			colours[index] = Color(grid.hollow(column, row), 0.0, 0.0)
	_mark_features(terrain, colours, columns, rows)
	return _grid_mesh(vertices, normals, colours, columns, rows)


## The sea bed around the island, a square of BED_SIZE units centred on it. Its vertices
## inside the island grid sink under the land mesh.
static func bed(field: Heightfield, coast: IslandRecipe) -> ArrayMesh:
	var cells: int = BED_SIZE / BED_STEP
	var origin: Vector2 = Vector2(
		snappedf(coast.centre.x - BED_SIZE * 0.5, BED_STEP),
		snappedf(coast.centre.y - BED_SIZE * 0.5, BED_STEP)
	)
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colours: PackedColorArray = PackedColorArray()
	for row: int in cells + 1:
		for column: int in cells + 1:
			var x: float = origin.x + column * BED_STEP
			var z: float = origin.y + row * BED_STEP
			var inside: bool = x > 0.0 and z > 0.0 and x < field.width and z < field.depth
			var height: float = _deep(coast, x, z) - (0.5 if inside else 0.0)
			vertices.append(Vector3(x, height, z))
			normals.append(Vector3.UP)
			colours.append(Color(0.0, 0.0, 0.0))
	return _grid_mesh(vertices, normals, colours, cells + 1, cells + 1)


static func _deep(coast: IslandRecipe, x: float, z: float) -> float:
	var past: float = coast.coast_distance(x, z) - 1.0
	return clampf(SHELF - past * FALL_PER_UNIT, DEEPEST, SHELF)


static func _grid_mesh(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	colours: PackedColorArray,
	columns: int,
	rows: int
) -> ArrayMesh:
	var uvs: PackedVector2Array = PackedVector2Array()
	var tangents: PackedFloat32Array = PackedFloat32Array()
	uvs.resize(vertices.size())
	tangents.resize(vertices.size() * 4)
	for index: int in vertices.size():
		var vertex: Vector3 = vertices[index]
		uvs[index] = Vector2(vertex.x, vertex.z)
		var normal: Vector3 = normals[index]
		var tangent: Vector3 = (Vector3.RIGHT - normal * normal.x).normalized()
		tangents[index * 4] = tangent.x
		tangents[index * 4 + 1] = tangent.y
		tangents[index * 4 + 2] = tangent.z
		tangents[index * 4 + 3] = 1.0
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = _grid_indices(columns, rows)
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Two triangles per grid square. The UVs run along x and z, so the tangent is the x axis
## laid onto the ground (what a tangent generator gives for this grid, without its cost).
static func _grid_indices(columns: int, rows: int) -> PackedInt32Array:
	var key: Vector2i = Vector2i(columns, rows)
	if _indices.has(key):
		return _indices[key]
	var indices: PackedInt32Array = PackedInt32Array()
	indices.resize((columns - 1) * (rows - 1) * 6)
	var at: int = 0
	for row: int in rows - 1:
		for column: int in columns - 1:
			var a: int = row * columns + column
			var c: int = a + columns
			indices[at] = a
			indices[at + 1] = a + 1
			indices[at + 2] = c
			indices[at + 3] = a + 1
			indices[at + 4] = c + 1
			indices[at + 5] = c
			at += 6
	_indices[key] = indices
	return indices


static func _mark_features(
	terrain: IslandTerrain, colours: PackedColorArray, columns: int, rows: int
) -> void:
	for feature: IslandFeature in terrain.features:
		if feature.kind == IslandFeature.Kind.ROCK or feature.kind == IslandFeature.Kind.LANDMARK:
			continue
		var pine: bool = feature.kind == IslandFeature.Kind.PINE
		var reach: float = (PINE_REACH if pine else LEAF_REACH) * feature.scale
		var centre: Vector2 = Vector2(feature.position.x, feature.position.z) * STEPS_PER_CELL
		var span: int = ceili(reach * STEPS_PER_CELL)
		for row: int in range(maxi(floori(centre.y) - span, 0), mini(ceili(centre.y) + span, rows)):
			for column: int in range(
				maxi(floori(centre.x) - span, 0), mini(ceili(centre.x) + span, columns)
			):
				var gap: float = Vector2(column, row).distance_to(centre) / STEPS_PER_CELL
				var amount: float = clampf(1.0 - gap / reach, 0.0, 1.0)
				var index: int = row * columns + column
				var colour: Color = colours[index]
				if pine:
					colour.b = maxf(colour.b, amount)
				else:
					colour.g = maxf(colour.g, amount)
				colours[index] = colour


## Ground heights on the vertex grid of the land mesh with a border around it, so normals
## and hollows near the edge read real ground.
class HeightGrid:
	## Grid steps around the vertices: the outer hollow ring reaches this far.
	const PAD: int = 5
	## The hollow ring: the average of two rings, 4 and 5 steps out (1.5 cells at 3 steps).
	const RINGS: Array[int] = [4, 5]

	var _heights: PackedFloat32Array = PackedFloat32Array()
	var _stride: int = 0
	var _step: float = 1.0

	func _init(
		field: Heightfield, coast: IslandRecipe, columns: int, rows: int, step: float
	) -> void:
		_step = step
		_stride = columns + PAD * 2
		_heights.resize(_stride * (rows + PAD * 2))
		for row: int in rows + PAD * 2:
			for column: int in _stride:
				var x: float = (column - PAD) * step
				var z: float = (row - PAD) * step
				_heights[row * _stride + column] = TerrainMesh.ground_height(field, coast, x, z)

	func at(column: int, row: int) -> float:
		return _heights[(row + PAD) * _stride + column + PAD]

	## Central difference over one step each way.
	func normal(column: int, row: int) -> Vector3:
		var left: float = at(column - 1, row)
		var right: float = at(column + 1, row)
		var back: float = at(column, row - 1)
		var front: float = at(column, row + 1)
		return Vector3(left - right, 2.0 * _step, back - front).normalized()

	## How much a point lies in a hollow: the ring around it is higher than it, 0 to 1.
	func hollow(column: int, row: int) -> float:
		var ring: float = 0.0
		for reach: int in RINGS:
			ring += at(column + reach, row) + at(column - reach, row)
			ring += at(column, row + reach) + at(column, row - reach)
		ring /= RINGS.size() * 4.0
		return clampf((ring - at(column, row)) * 2.2, 0.0, 1.0)

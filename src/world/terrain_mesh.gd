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


## Height of the visible ground: the island down to a little under the waterline, then
## blending into a bed that falls away with the distance past the coast. Continuous at the
## edge of the grid.
static func ground_height(field: Heightfield, coast: IslandRecipe, x: float, z: float) -> float:
	var deep: float = _deep(coast, x, z)
	if x < 0.0 or z < 0.0 or x > float(field.width) or z > float(field.depth):
		return deep
	var land: float = field.height_at(minf(x, field.width - 0.0001), minf(z, field.depth - 0.0001))
	var under: float = clampf((-land - 0.2) / 0.5, 0.0, 1.0)
	var edge: float = minf(minf(x, z), minf(field.width - x, field.depth - z))
	var wet: float = clampf(-land / 0.2, 0.0, 1.0)
	var border: float = clampf(1.0 - edge / BORDER_BLEND, 0.0, 1.0) * wet
	return lerpf(lerpf(land, minf(land, deep), under), deep, border)


## coast: the island's recipe, whose coast_distance shapes the sea bed.
static func land(terrain: IslandTerrain, coast: IslandRecipe) -> ArrayMesh:
	var field: Heightfield = terrain.heightfield
	var columns: int = field.width * STEPS_PER_CELL + 1
	var rows: int = field.depth * STEPS_PER_CELL + 1
	var step: float = 1.0 / float(STEPS_PER_CELL)
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colours: PackedColorArray = PackedColorArray()
	for row: int in rows:
		for column: int in columns:
			var x: float = column * step
			var z: float = row * step
			vertices.append(Vector3(x, ground_height(field, coast, x, z), z))
			normals.append(_normal(field, coast, x, z))
			colours.append(Color(_hollow(field, coast, x, z), 0.0, 0.0))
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
	for vertex: Vector3 in vertices:
		uvs.append(Vector2(vertex.x, vertex.z))
	var indices: PackedInt32Array = PackedInt32Array()
	for row: int in rows - 1:
		for column: int in columns - 1:
			var a: int = row * columns + column
			var b: int = a + 1
			var c: int = a + columns
			var d: int = c + 1
			indices.append_array([a, b, c, b, d, c])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.regen_normal_maps()
	return mesh


## How much a point lies in a hollow: the ring around it is higher than it, 0 to 1.
static func _hollow(field: Heightfield, coast: IslandRecipe, x: float, z: float) -> float:
	var here: float = ground_height(field, coast, x, z)
	var ring: float = 0.0
	for offset: Vector2 in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
		ring += ground_height(field, coast, x + offset.x, z + offset.y)
	return clampf((ring * 0.25 - here) * 2.2, 0.0, 1.0)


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


static func _normal(field: Heightfield, coast: IslandRecipe, x: float, z: float) -> Vector3:
	var e: float = 0.2
	var left: float = ground_height(field, coast, x - e, z)
	var right: float = ground_height(field, coast, x + e, z)
	var back: float = ground_height(field, coast, x, z - e)
	var front: float = ground_height(field, coast, x, z + e)
	return Vector3(left - right, 2.0 * e, back - front).normalized()

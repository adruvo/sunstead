class_name IceView
extends MeshInstance3D
## A frozen lake: a sheet of ice over the water inside the island, where the sea cannot
## reach. It covers every lake cell and the cells around it just above the water line;
## the land mesh rises through it at the shore. Each vertex carries how far it lies from
## the bank (vertex colour red: 0 at the bank, 1 from BANK_REACH cells out), so the shader
## can bank snow against the shore and darken the clear ice over deep water. View only:
## the rules see water as water.

const SHADER: Shader = preload("res://src/world/shaders/ice.gdshader")
const LEVEL: float = 0.035
const NOISE_PIXELS: int = 256
## Vertices per cell along each side.
const STEPS: int = 2
## Distance from the bank, in cells, at which the ice counts as open lake.
const BANK_REACH: float = 3.0
const DIAGONAL: float = 1.41421356
## Chamfer neighbours already visited by the forward and the backward pass (x, z pairs).
const FORWARD: Array[int] = [-1, 0, 0, -1, -1, -1, 1, -1]
const BACKWARD: Array[int] = [1, 0, 0, 1, 1, 1, -1, 1]


## Water cells that cannot be reached from the edge of the grid through water.
static func lake_cells(field: Heightfield) -> Array[Vector2i]:
	var reached: Dictionary[Vector2i, bool] = {}
	var open: Array[Vector2i] = []
	for z: int in field.depth:
		for x: int in field.width:
			var cell: Vector2i = Vector2i(x, z)
			var edge: bool = x == 0 or z == 0 or x == field.width - 1 or z == field.depth - 1
			if edge and not field.is_land(cell):
				reached[cell] = true
				open.append(cell)
	var steps: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	while not open.is_empty():
		var here: Vector2i = open.pop_back()
		for step: Vector2i in steps:
			var next: Vector2i = here + step
			if field.contains_cell(next) and not reached.has(next) and not field.is_land(next):
				reached[next] = true
				open.append(next)
	var result: Array[Vector2i] = []
	for z: int in field.depth:
		for x: int in field.width:
			var cell: Vector2i = Vector2i(x, z)
			if not field.is_land(cell) and not reached.has(cell):
				result.append(cell)
	return result


## Distance in cells from every vertex point of the field (STEPS per cell) to the nearest
## point that stands above the ice, by a two-pass chamfer transform. Row-major,
## width * STEPS + 1 points per row.
static func bank_distances(field: Heightfield) -> PackedFloat32Array:
	var columns: int = field.width * STEPS + 1
	var rows: int = field.depth * STEPS + 1
	var step: float = 1.0 / STEPS
	var far: float = float(columns + rows)
	var distance: PackedFloat32Array = PackedFloat32Array()
	distance.resize(columns * rows)
	for row: int in rows:
		for column: int in columns:
			var above: bool = field.height_at(column * step, row * step) > LEVEL
			distance[row * columns + column] = 0.0 if above else far
	for row: int in rows:
		for column: int in columns:
			_relax(distance, Vector2i(columns, rows), Vector2i(column, row), FORWARD, step)
	for row: int in range(rows - 1, -1, -1):
		for column: int in range(columns - 1, -1, -1):
			_relax(distance, Vector2i(columns, rows), Vector2i(column, row), BACKWARD, step)
	return distance


static func _relax(
	distance: PackedFloat32Array, grid: Vector2i, point: Vector2i, offsets: Array[int], step: float
) -> void:
	var here: int = point.y * grid.x + point.x
	var best: float = distance[here]
	for index: int in range(0, offsets.size(), 2):
		var x: int = point.x + offsets[index]
		var y: int = point.y + offsets[index + 1]
		if x < 0 or y < 0 or x >= grid.x or y >= grid.y:
			continue
		var diagonal: bool = offsets[index] != 0 and offsets[index + 1] != 0
		best = minf(best, distance[y * grid.x + x] + step * (DIAGONAL if diagonal else 1.0))
	distance[here] = best


## Lays the ice over the lake of a field. False (and nothing shown) when it has none.
func build(field: Heightfield) -> bool:
	name = "Ice"
	var lake: Array[Vector2i] = lake_cells(field)
	if lake.is_empty():
		visible = false
		return false
	var covered: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in lake:
		for dz: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var near: Vector2i = cell + Vector2i(dx, dz)
				if field.contains_cell(near):
					covered[near] = true
	var bank: PackedFloat32Array = bank_distances(field)
	var columns: int = field.width * STEPS + 1
	var quad: Array[Vector2i] = [
		Vector2i(0, 0),
		Vector2i(1, 0),
		Vector2i(1, 1),
		Vector2i(0, 0),
		Vector2i(1, 1),
		Vector2i(0, 1)
	]
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	for cell: Vector2i in covered:
		for sub_z: int in STEPS:
			for sub_x: int in STEPS:
				var origin: Vector2i = cell * STEPS + Vector2i(sub_x, sub_z)
				for corner: Vector2i in quad:
					var point: Vector2i = origin + corner
					var reach: float = bank[point.y * columns + point.x] / BANK_REACH
					surface.set_color(Color(clampf(reach, 0.0, 1.0), 0.0, 0.0))
					var at: Vector2 = Vector2(point) / STEPS
					surface.set_uv(at)
					surface.add_vertex(Vector3(at.x, LEVEL, at.y))
	mesh = surface.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("cracks", _noise(FastNoiseLite.TYPE_CELLULAR, 0.045, 5))
	material.set_shader_parameter("drifts", _noise(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.02, 9))
	material_override = material
	visible = true
	return true


static func _noise(
	type: FastNoiseLite.NoiseType, frequency: float, noise_seed: int
) -> NoiseTexture2D:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = type
	noise.frequency = frequency
	noise.seed = noise_seed
	if type == FastNoiseLite.TYPE_CELLULAR:
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	else:
		noise.fractal_octaves = 4
	var texture: NoiseTexture2D = NoiseTexture2D.new()
	texture.width = NOISE_PIXELS
	texture.height = NOISE_PIXELS
	texture.seamless = true
	texture.noise = noise
	return texture

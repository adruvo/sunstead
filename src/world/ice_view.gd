class_name IceView
extends MeshInstance3D
## A frozen lake: a sheet of ice over the water inside the island, where the sea cannot
## reach. It covers every lake cell and the cells around it just above the water line;
## the land mesh rises through it at the shore. View only: the rules see water as water.

const SHADER: Shader = preload("res://src/world/shaders/ice.gdshader")
const LEVEL: float = 0.035
const NOISE_PIXELS: int = 256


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


## Adds an ice sheet under parent when the field has a lake.
func build_into(parent: Node, field: Heightfield) -> void:
	if build(field):
		parent.add_child(self)
	else:
		queue_free()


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
				covered[cell + Vector2i(dx, dz)] = true
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	for cell: Vector2i in covered:
		var a: Vector3 = Vector3(cell.x, LEVEL, cell.y)
		var corners: Array[Vector3] = [
			a,
			a + Vector3(1, 0, 0),
			a + Vector3(1, 0, 1),
			a,
			a + Vector3(1, 0, 1),
			a + Vector3(0, 0, 1)
		]
		for corner: Vector3 in corners:
			surface.set_uv(Vector2(corner.x, corner.z))
			surface.add_vertex(corner)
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

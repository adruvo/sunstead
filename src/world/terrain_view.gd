class_name TerrainView
extends Node3D
## The island ground as a mesh three times finer than the cells, the sea floor around it
## and the cursor overlay on the ground (cell grid and footprint).

const STEPS_PER_CELL: int = 3
const SEA_FLOOR_SIZE: float = 260.0
const SHADER: Shader = preload("res://src/world/shaders/terrain.gdshader")
const TEXTURES: String = "res://assets/textures/"

var _material: ShaderMaterial
var _field: Heightfield


func build(field: Heightfield) -> void:
	_field = field
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	for ground: String in ["grass", "sand", "rock"]:
		_material.set_shader_parameter(ground + "_colour", load(TEXTURES + ground + "_colour.png"))
		_material.set_shader_parameter(ground + "_normal", load(TEXTURES + ground + "_normal.png"))
	var land: MeshInstance3D = MeshInstance3D.new()
	land.name = "Land"
	land.mesh = _land_mesh(field)
	land.material_override = _material
	add_child(land)
	var floor_mesh: PlaneMesh = PlaneMesh.new()
	floor_mesh.size = Vector2.ONE * SEA_FLOOR_SIZE
	var sea_floor: MeshInstance3D = MeshInstance3D.new()
	sea_floor.name = "SeaFloor"
	sea_floor.mesh = floor_mesh
	sea_floor.material_override = _material
	sea_floor.position = Vector3(field.width * 0.5, Heightfield.SEA_FLOOR + 0.25, field.depth * 0.5)
	sea_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea_floor)


## Shows the cell grid near a point (strength 0 hides it).
func show_grid(point: Vector3, strength: float) -> void:
	_material.set_shader_parameter("cursor", point)
	_material.set_shader_parameter("grid_strength", strength)


## Lays a fan texture over an area of the ground; null hides it.
func show_fan(texture: Texture2D, area: Rect2) -> void:
	_material.set_shader_parameter("fan_texture", texture)
	_material.set_shader_parameter(
		"fan_area", Vector4(area.position.x, area.position.y, area.size.x, 1.0 if texture else 0.0)
	)


## Tints a rectangle of cells on the ground; colour alpha 0 hides it.
func show_footprint(cells: Rect2i, colour: Color) -> void:
	var rect: Vector4 = Vector4(cells.position.x, cells.position.y, cells.end.x, cells.end.y)
	_material.set_shader_parameter("footprint", rect)
	_material.set_shader_parameter("footprint_colour", colour)


func _land_mesh(field: Heightfield) -> ArrayMesh:
	var columns: int = field.width * STEPS_PER_CELL + 1
	var rows: int = field.depth * STEPS_PER_CELL + 1
	var step: float = 1.0 / float(STEPS_PER_CELL)
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	for row: int in rows:
		for column: int in columns:
			var x: float = minf(column * step, field.width - 0.0001)
			var z: float = minf(row * step, field.depth - 0.0001)
			vertices.append(Vector3(column * step, field.height_at(x, z), row * step))
			normals.append(_normal(field, x, z))
			uvs.append(Vector2(x, z))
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
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.regen_normal_maps()
	return mesh


static func _normal(field: Heightfield, x: float, z: float) -> Vector3:
	var e: float = 0.2
	var left: float = field.height_at(maxf(x - e, 0.0), z)
	var right: float = field.height_at(minf(x + e, field.width - 0.0001), z)
	var back: float = field.height_at(x, maxf(z - e, 0.0))
	var front: float = field.height_at(x, minf(z + e, field.depth - 0.0001))
	return Vector3(left - right, 2.0 * e, back - front).normalized()

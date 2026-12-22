class_name Birds
extends MultiMeshInstance3D
## A few gulls circling over the island (art bible: birds circling the tower), one draw
## call. A wing beat is the instance flipping its wing V through flat, so the mesh never
## changes. They glide most of the time and beat now and then.

const COUNT: int = 7
const WING_COLOUR: Color = Color("efece4")
const TIP_COLOUR: Color = Color("3b3a3f")

var centre: Vector3 = Vector3.ZERO
var _time: float = 0.0
var _phases: PackedFloat32Array = PackedFloat32Array()
var _radii: PackedFloat32Array = PackedFloat32Array()
var _heights: PackedFloat32Array = PackedFloat32Array()
var _speeds: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	name = "Birds"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 91
	for index: int in COUNT:
		_phases.append(rng.randf() * TAU)
		_radii.append(rng.randf_range(3.0, 8.5))
		_heights.append(rng.randf_range(4.2, 7.0))
		_speeds.append(rng.randf_range(0.18, 0.3) * (1.0 if index % 3 else -1.0))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = wing_mesh()
	multimesh.instance_count = COUNT
	advance(0.0)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_time += delta
	for index: int in COUNT:
		var angle: float = _phases[index] + _time * _speeds[index]
		var radius: float = _radii[index] + 0.8 * sin(_time * 0.21 + _phases[index])
		var at: Vector3 = (
			centre + Vector3(cos(angle) * radius, _heights[index], sin(angle) * radius)
		)
		at.y += 0.3 * sin(_time * 0.5 + _phases[index] * 2.0)
		var heading: Vector3 = Vector3(-sin(angle), 0.0, cos(angle)) * signf(_speeds[index])
		var beat_on: float = smoothstep(0.55, 0.8, sin(_time * 0.7 + _phases[index] * 3.0))
		var flap: float = lerpf(0.55, sin(_time * 11.0 + _phases[index]), beat_on)
		var bank: float = 0.25 * signf(_speeds[index])
		var basis: Basis = Basis.looking_at(heading, Vector3.UP).rotated(heading.normalized(), bank)
		basis = basis * Basis.from_scale(Vector3(1.0, flap, 1.0))
		multimesh.set_instance_transform(index, Transform3D(basis, at))


## A gull 0.5 wide: a slim body and two wings rising to dark tips, facing -z.
static func wing_mesh() -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array(
		[
			Vector3(0.0, 0.0, -0.12),
			Vector3(0.0, 0.0, 0.1),
			Vector3(0.11, 0.05, 0.02),
			Vector3(0.26, 0.11, 0.07),
			Vector3(-0.11, 0.05, 0.02),
			Vector3(-0.26, 0.11, 0.07),
		]
	)
	var faces: PackedInt32Array = PackedInt32Array([0, 2, 1, 2, 3, 1, 0, 1, 4, 4, 1, 5])
	var both_sides: PackedInt32Array = faces.duplicate()
	both_sides.reverse()
	faces.append_array(both_sides)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var look: Vector2 = Vector2.ZERO
	for index: int in faces:
		var tip: bool = index == 3 or index == 5
		var colour: Color = (TIP_COLOUR if tip else WING_COLOUR).srgb_to_linear()
		tool.set_color(Color(colour.r, colour.g, colour.b, 0.8))
		tool.set_uv(Vector2(points[index].x, points[index].z))
		tool.set_uv2(look)
		tool.add_vertex(points[index])
	tool.generate_normals()
	tool.generate_tangents()
	var mesh: ArrayMesh = tool.commit()
	mesh.surface_set_material(0, Materials.model_material())
	return mesh

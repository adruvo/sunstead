class_name ChimneySmoke
extends GPUParticles3D
## Thin smoke from every cottage chimney and from landmarks that burn (the beacon), one
## particle system for the whole island (one draw call). Drifts with a light wind and
## fades. Hidden with reduced effects.

const CHIMNEY_TOPS: Dictionary[StringName, Vector3] = {&"cottage": Vector3(0.73, 1.33, 0.43)}
## Landmarks with a fire on top: the height of the fire above their ground. A beacon's
## smoke is thicker than a chimney's (its point is fed several times).
const LANDMARK_FIRES: Dictionary[StringName, float] = {Landmarks.BEACON_CAIRN: 2.08}
const FIRE_WEIGHT: int = 3
const PER_CHIMNEY: int = 9
const PUFF_SIZE: float = 0.26


func _ready() -> void:
	name = "ChimneySmoke"
	lifetime = 5.0
	preprocess = 5.0
	local_coords = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINTS
	process.direction = Vector3(0.0, 1.0, 0.0)
	process.spread = 12.0
	process.initial_velocity_min = 0.1
	process.initial_velocity_max = 0.16
	process.gravity = Vector3(0.035, 0.015, 0.02)
	process.damping_min = 0.02
	process.damping_max = 0.04
	process.scale_min = 0.8
	process.scale_max = 1.1
	process.scale_curve = _curve_texture([Vector2(0.0, 0.3), Vector2(1.0, 1.0)])
	process.color_ramp = _fade()
	process_material = process
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * PUFF_SIZE
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	look.albedo_color = Color("ece6dc")
	look.albedo_texture = _puff()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	look.disable_receive_shadows = true
	quad.material = look
	draw_pass_1 = quad
	emitting = false


## Puts the emitters on the chimneys of the placed buildings and on burning landmarks.
func rebuild(state: IslandState) -> void:
	var points: PackedVector3Array = PackedVector3Array()
	for feature: IslandFeature in state.terrain.features:
		if feature.kind == IslandFeature.Kind.LANDMARK and LANDMARK_FIRES.has(feature.landmark):
			for weight: int in FIRE_WEIGHT:
				points.append(feature.position + Vector3.UP * LANDMARK_FIRES[feature.landmark])
	for placed: Placement in state.placements:
		if CHIMNEY_TOPS.has(placed.kind.id):
			points.append(BuildingView.model_transform(placed) * CHIMNEY_TOPS[placed.kind.id])
	emitting = not points.is_empty()
	if points.is_empty():
		return
	var image: Image = Image.create_empty(points.size(), 1, false, Image.FORMAT_RGBF)
	for index: int in points.size():
		var point: Vector3 = points[index]
		image.set_pixel(index, 0, Color(point.x, point.y, point.z))
	var process: ParticleProcessMaterial = process_material
	process.emission_point_texture = ImageTexture.create_from_image(image)
	process.emission_point_count = points.size()
	amount = points.size() * PER_CHIMNEY
	var reach: AABB = AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		reach = reach.expand(point)
	visibility_aabb = AABB(
		reach.position - Vector3(1.0, 0.0, 1.0), reach.size + Vector3(3.0, 2.0, 3.0)
	)


static func _curve_texture(points: Array[Vector2]) -> CurveTexture:
	var curve: Curve = Curve.new()
	for point: Vector2 in points:
		curve.add_point(point)
	var texture: CurveTexture = CurveTexture.new()
	texture.curve = curve
	return texture


static func _fade() -> GradientTexture1D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(0.15, Color(1.0, 1.0, 1.0, 0.38))
	gradient.add_point(0.6, Color(0.92, 0.92, 0.95, 0.2))
	var texture: GradientTexture1D = GradientTexture1D.new()
	texture.gradient = gradient
	return texture


static func _puff() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(0.45, Color(1.0, 1.0, 1.0, 0.6))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture

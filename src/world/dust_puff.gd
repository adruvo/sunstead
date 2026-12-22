class_name DustPuff
extends GPUParticles3D
## A one-shot ring of dust at the foot of a new building. Frees itself when done.


static func create(at: Vector3, footprint: Vector2) -> DustPuff:
	var puff: DustPuff = DustPuff.new()
	puff.position = at
	puff.amount = 28
	puff.lifetime = 0.9
	puff.one_shot = true
	puff.explosiveness = 0.92
	puff.local_coords = false
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(footprint.x * 0.5, 0.02, footprint.y * 0.5)
	process.direction = Vector3.UP
	process.spread = 70.0
	process.initial_velocity_min = 0.4
	process.initial_velocity_max = 0.9
	process.gravity = Vector3(0.0, -0.6, 0.0)
	process.damping_min = 1.5
	process.damping_max = 2.5
	process.scale_min = 0.6
	process.scale_max = 1.3
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(0.86, 0.78, 0.62, 0.7))
	fade.set_color(1, Color(0.86, 0.78, 0.62, 0.0))
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	puff.process_material = process
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.06
	sphere.height = 0.12
	sphere.radial_segments = 8
	sphere.rings = 4
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	sphere.material = look
	puff.draw_pass_1 = sphere
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.finished.connect(puff.queue_free)
	puff.emitting = true
	return puff

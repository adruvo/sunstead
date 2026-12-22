class_name Snowfall
extends GPUParticles3D
## Light snow drifting down over a winter island: one particle system (one draw call) in
## a box above the land, flakes that sway in the wind and fade out near the ground. Part
## of the island's life, so it goes with reduced effects and the Low preset.

const FLAKES: int = 700
const FALL_SECONDS: float = 9.0
const FLAKE_SIZE: float = 0.06


## centre and radius (x, z, r) of the area to snow on.
func setup(area: Vector3) -> void:
	name = "Snowfall"
	amount = FLAKES
	lifetime = FALL_SECONDS
	preprocess = FALL_SECONDS
	local_coords = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = Vector3(area.x, 7.0, area.y)
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(area.z, 0.5, area.z)
	process.direction = Vector3(0.15, -1.0, 0.05)
	process.spread = 8.0
	process.initial_velocity_min = 0.55
	process.initial_velocity_max = 0.8
	process.gravity = Vector3(0.05, -0.08, 0.02)
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.6
	process.turbulence_noise_scale = 4.0
	process.turbulence_influence_min = 0.04
	process.turbulence_influence_max = 0.09
	process.scale_min = 0.6
	process.scale_max = 1.3
	process.color_ramp = _fade()
	process_material = process
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * FLAKE_SIZE
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	look.albedo_texture = _flake()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = look
	draw_pass_1 = quad
	visibility_aabb = AABB(
		Vector3(-area.z, -9.0, -area.z), Vector3(area.z * 2.0, 10.0, area.z * 2.0)
	)
	emitting = true


static func _fade() -> GradientTexture1D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(0.1, Color(1.0, 1.0, 1.0, 0.85))
	gradient.add_point(0.85, Color(0.95, 0.97, 1.0, 0.75))
	var texture: GradientTexture1D = GradientTexture1D.new()
	texture.gradient = gradient
	return texture


static func _flake() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 32
	texture.height = 32
	return texture

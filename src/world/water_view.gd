class_name WaterView
extends MeshInstance3D
## The sea: one large plane at height 0 with the water shader and noise waves made here.

const SIZE: float = 260.0
const SHADER: Shader = preload("res://src/world/shaders/water.gdshader")

var _material: ShaderMaterial


func build(centre: Vector2) -> void:
	name = "Water"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * SIZE
	mesh = plane
	position = Vector3(centre.x, 0.0, centre.y)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("wave_a", _waves(11, 0.035))
	_material.set_shader_parameter("wave_b", _waves(23, 0.06))
	_material.set_shader_parameter("foam_noise", _foam())
	material_override = _material


## 0 stops the waves (reduced motion), 1 is normal.
func set_motion(amount: float) -> void:
	_material.set_shader_parameter("motion", amount)


static func _waves(noise_seed: int, frequency: float) -> NoiseTexture2D:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	noise.fractal_octaves = 3
	var texture: NoiseTexture2D = NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.as_normal_map = true
	texture.bump_strength = 3.0
	texture.noise = noise
	return texture


static func _foam() -> NoiseTexture2D:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.08
	var texture: NoiseTexture2D = NoiseTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.seamless = true
	texture.noise = noise
	return texture

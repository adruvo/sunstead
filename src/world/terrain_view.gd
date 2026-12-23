class_name TerrainView
extends Node3D
## The island ground and the sea bed around it (TerrainMesh), one terrain material for
## both, and the overlays the ground shader draws: the village (paths, yards, contact
## shade), the preview fan, the cell grid and the footprint of the building in hand.

const SHADER: Shader = preload("res://src/world/shaders/terrain.gdshader")
const TEXTURES: String = "res://assets/textures/"
const GROUNDS: Array[String] = ["grass", "sand", "rock", "soil"]
const MACRO_PIXELS: int = 128

static var _macro: ImageTexture

var _material: ShaderMaterial


## coast: the island's recipe (its coast shapes the sea bed).
func build(terrain: IslandTerrain, coast: IslandRecipe) -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	for ground: String in GROUNDS:
		_material.set_shader_parameter(ground + "_colour", load(TEXTURES + ground + "_colour.png"))
		_material.set_shader_parameter(ground + "_normal", load(TEXTURES + ground + "_normal.png"))
	_material.set_shader_parameter("macro", _macro_noise())
	var land: MeshInstance3D = MeshInstance3D.new()
	land.name = "Land"
	land.mesh = TerrainMesh.land(terrain, coast)
	land.material_override = _material
	add_child(land)
	var bed: MeshInstance3D = MeshInstance3D.new()
	bed.name = "SeaBed"
	bed.mesh = TerrainMesh.bed(terrain.heightfield, coast)
	bed.material_override = _material
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bed)


## Colours the meadow for a season (src/data/seasons.gd look).
func set_season(look: Dictionary) -> void:
	for key: String in ["moss", "straw", "lush"]:
		_material.set_shader_parameter(key, look[key])
	_material.set_shader_parameter("leaf_gold", look["litter_a"])
	_material.set_shader_parameter("leaf_red", look["litter_b"])
	_material.set_shader_parameter("dry_amount", look["dry"])
	_material.set_shader_parameter("russet_amount", look["russet"])
	_material.set_shader_parameter("flower_amount", look["flowers"])
	_material.set_shader_parameter("snow_amount", look["snow"])


## Shows the cell grid near a point (strength 0 hides it).
func show_grid(point: Vector3, strength: float) -> void:
	_material.set_shader_parameter("cursor", point)
	_material.set_shader_parameter("grid_strength", strength)


## Lays the preview fan over an area of the ground: fill (hours of shade in red) and
## lines (colour with straight alpha). A null fill hides it.
func show_fan(fill: Texture2D, lines: Texture2D, area: Rect2) -> void:
	_material.set_shader_parameter("fan_fill", fill)
	_material.set_shader_parameter("fan_lines", lines)
	_material.set_shader_parameter(
		"fan_area", Vector4(area.position.x, area.position.y, area.size.x, 1.0 if fill else 0.0)
	)


## The village texture (VillageGround) covering x, z from 0 to size.
func show_village(texture: Texture2D, size: float) -> void:
	_material.set_shader_parameter("village", texture)
	_material.set_shader_parameter("village_size", size)


## Tints a rectangle of cells on the ground; colour alpha 0 hides it.
func show_footprint(cells: Rect2i, colour: Color) -> void:
	var rect: Vector4 = Vector4(cells.position.x, cells.position.y, cells.end.x, cells.end.y)
	_material.set_shader_parameter("footprint", rect)
	_material.set_shader_parameter("footprint_colour", colour)


## Slow, large noise for meadow patches, beach width and leaf scatter. Three channels from
## three seeds so they do not line up.
## Made once per process (the same for every island).
static func _macro_noise() -> ImageTexture:
	if _macro != null:
		return _macro
	var layers: Array[Image] = []
	for noise_seed: int in [3, 17, 41]:
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.seed = noise_seed
		noise.frequency = 0.03
		noise.fractal_octaves = 4
		layers.append(noise.get_seamless_image(MACRO_PIXELS, MACRO_PIXELS))
	var image: Image = Image.create_empty(MACRO_PIXELS, MACRO_PIXELS, false, Image.FORMAT_RGB8)
	for y: int in MACRO_PIXELS:
		for x: int in MACRO_PIXELS:
			var red: float = layers[0].get_pixel(x, y).r
			var green: float = layers[1].get_pixel(x, y).r
			var blue: float = layers[2].get_pixel(x, y).r
			image.set_pixel(x, y, Color(red, green, blue))
	image.generate_mipmaps()
	_macro = ImageTexture.create_from_image(image)
	return _macro

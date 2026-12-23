class_name Materials
extends RefCounted
## Every surface material of the models, by the name the Blender scripts give it
## (art/blender/*.py). Colours follow docs/art-bible.md; the grey detail maps from
## art/textures add plaster, grain and courses without changing the colour.
## Models are drawn with one shared shader (shaders/model.gdshader): ModelBaker writes each
## name's colour, roughness, detail layer and flags into the vertices.

enum Detail { NONE, PLASTER, WOOD, STONE, ROOF, LEAVES, CLOTH }

## name: [albedo, detail, roughness]
const TABLE: Dictionary[StringName, Array] = {
	&"wall_lime": [Color("f3e9d6"), Detail.PLASTER, 0.92],
	&"wall_ochre": [Color("e6c58f"), Detail.PLASTER, 0.92],
	&"wall_white": [Color("f7f1e6"), Detail.PLASTER, 0.9],
	&"stone": [Color("b3a796"), Detail.STONE, 0.95],
	&"stone_warm": [Color("c2a98a"), Detail.STONE, 0.95],
	&"stone_dark": [Color("857a6c"), Detail.STONE, 0.95],
	&"timber": [Color("8a5a36"), Detail.WOOD, 0.85],
	&"timber_dark": [Color("5e3d28"), Detail.WOOD, 0.85],
	&"planks_dark": [Color("6a4a33"), Detail.WOOD, 0.88],
	&"door": [Color("7a4a2c"), Detail.WOOD, 0.8],
	&"door_dark": [Color("4a3226"), Detail.WOOD, 0.85],
	&"basket": [Color("b48a52"), Detail.WOOD, 0.9],
	&"roof_terracotta": [Color("b9573a"), Detail.ROOF, 0.8],
	&"roof_terracotta_dark": [Color("9c4630"), Detail.ROOF, 0.8],
	&"roof_slate": [Color("4e5866"), Detail.ROOF, 0.7],
	&"roof_moss": [Color("6f7d45"), Detail.LEAVES, 0.95],
	&"roof_thatch": [Color("b99a5a"), Detail.WOOD, 0.95],
	&"glass": [Color("2c3e55"), Detail.NONE, 0.25],
	&"glass_dark": [Color("1f2733"), Detail.NONE, 0.4],
	&"glass_stained": [Color("4a5f8c"), Detail.NONE, 0.3],
	&"brass": [Color("c9a14a"), Detail.NONE, 0.4],
	&"gold": [Color("e7bb4c"), Detail.NONE, 0.35],
	&"iron": [Color("3a3a3e"), Detail.NONE, 0.6],
	&"paint_blue": [Color("41557f"), Detail.WOOD, 0.75],
	&"paint_green": [Color("4f6b45"), Detail.WOOD, 0.75],
	&"paint_red": [Color("9c3b2e"), Detail.WOOD, 0.75],
	&"paint_white_wood": [Color("e9e2d2"), Detail.WOOD, 0.8],
	&"paint_blue_cloth": [Color("4d6699"), Detail.CLOTH, 0.95],
	&"rope": [Color("b49a6a"), Detail.CLOTH, 0.95],
	&"skin": [Color("e2b48e"), Detail.NONE, 0.7],
	&"driftwood": [Color("a8a08f"), Detail.WOOD, 0.95],
	&"cloth_ochre": [Color("d99a3c"), Detail.CLOTH, 0.95],
	&"cloth_red": [Color("b8432f"), Detail.CLOTH, 0.95],
	&"sail": [Color("eadfc8"), Detail.CLOTH, 0.95],
	&"herbs": [Color("7b8f3a"), Detail.LEAVES, 0.95],
	&"peppers": [Color("c2402c"), Detail.LEAVES, 0.6],
	&"soil": [Color("8a6a48"), Detail.PLASTER, 1.0],
	&"mound": [Color("6f8b47"), Detail.LEAVES, 0.95],
	&"moss": [Color("5f7a3c"), Detail.LEAVES, 1.0],
	&"grass_tuft": [Color("7d8f45"), Detail.LEAVES, 0.95],
	&"grass_blade": [Color("8d9a4c"), Detail.NONE, 0.9],
	&"vine_leaf": [Color("7b8f3a"), Detail.LEAVES, 0.85],
	&"grape_dark": [Color("5a2e4e"), Detail.NONE, 0.45],
	&"grape_gold": [Color("c9b24a"), Detail.NONE, 0.45],
	&"leaf_green": [Color("6f8b47"), Detail.LEAVES, 0.85],
	&"leaf_orchard": [Color("8a9a3e"), Detail.LEAVES, 0.85],
	&"leaf_orchard_gold": [Color("c8a23e"), Detail.LEAVES, 0.85],
	&"leaf_autumn_gold": [Color("d39a32"), Detail.LEAVES, 0.85],
	&"leaf_autumn_red": [Color("a94a2a"), Detail.LEAVES, 0.85],
	&"leaf_autumn_orange": [Color("c8742e"), Detail.LEAVES, 0.85],
	&"pine_needles": [Color("3f5634"), Detail.LEAVES, 0.9],
	&"bark": [Color("5a4232"), Detail.WOOD, 0.95],
	&"rock": [Color("a39a8c"), Detail.STONE, 0.95],
	&"fruit_red": [Color("c23b2c"), Detail.NONE, 0.4],
	&"fruit_gold": [Color("e2b13c"), Detail.NONE, 0.4],
	&"flower_red": [Color("d0503a"), Detail.NONE, 0.7],
	&"flower_white": [Color("f4efe2"), Detail.NONE, 0.7],
	&"flower_violet": [Color("8a6aa8"), Detail.NONE, 0.7],
	&"mushroom_cap": [Color("b5532f"), Detail.NONE, 0.6],
	&"mushroom_stem": [Color("efe3c8"), Detail.NONE, 0.8],
	&"hive_straw": [Color("c9a45c"), Detail.WOOD, 0.95],
	&"brick": [Color("a8583e"), Detail.STONE, 0.9],
	&"glass_clear": [Color("9fc2c4"), Detail.NONE, 0.12],
	&"ember_coals": [Color("e0743a"), Detail.NONE, 0.6],
	&"bronze": [Color("9a6a3a"), Detail.NONE, 0.35],
	&"willow_leaf": [Color("9bb054"), Detail.LEAVES, 0.85],
	&"willow_twig": [Color("a27a3c"), Detail.WOOD, 0.9],
	&"twig_rime": [Color("dfe5ea"), Detail.NONE, 0.65],
	&"lichen": [Color("b8b06a"), Detail.LEAVES, 1.0],
	&"lantern_glass": [Color("f2c46a"), Detail.NONE, 0.15],
	&"net": [Color("7d8a74"), Detail.CLOTH, 0.95],
	&"verdigris": [Color("5f9c8a"), Detail.ROOF, 0.6],
	&"guano": [Color("ebe6da"), Detail.STONE, 0.95],
	&"wet_wood": [Color("4a3a2c"), Detail.WOOD, 0.55],
	&"lamp_lens": [Color("ffe2a0"), Detail.NONE, 0.1],
	&"ice_block": [Color("bcdbe8"), Detail.NONE, 0.06],
}
const DETAIL_FILES: Dictionary[Detail, String] = {
	Detail.PLASTER: "plaster",
	Detail.WOOD: "wood",
	Detail.STONE: "stone",
	Detail.ROOF: "roof",
	Detail.LEAVES: "leaves",
	Detail.CLOTH: "cloth",
}
const TEXTURE_FOLDER: String = "res://assets/textures/"
const GLOWING: Array[StringName] = [
	&"glass", &"glass_stained", &"glass_clear", &"ember_coals", &"lantern_glass", &"lamp_lens"
]
## Clear glass you can see through (glasshouse panes, lighthouse lanterns): drawn as a
## second surface with the glass shader. Window glass stays dark and solid.
const CLEAR: Array[StringName] = [&"glass_clear", &"lantern_glass"]
const FOLIAGE: Array[Detail] = [Detail.LEAVES]
## Crowns of the round trees and bushes: the season repaints them (model shader).
const CROWNS: Array[StringName] = [&"leaf_autumn_gold", &"leaf_autumn_red", &"leaf_autumn_orange"]
## Crowns that follow the season in one colour and never flower (the great willow; in
## winter the island shows its bare twin, IslandNature).
const PLAIN_CROWNS: Array[StringName] = [&"willow_leaf"]
## Turf on domes and roofs: snow holds on its steep sides too, so a turf ice house reads
## white in winter from every side, in the world and on its card.
const TURFS: Array[StringName] = [&"mound", &"roof_moss"]
const MODEL_SHADER: Shader = preload("res://src/world/shaders/model.gdshader")
const GLASS_SHADER: Shader = preload("res://src/world/shaders/glass.gdshader")
const LAYER_PIXELS: int = 512
## Vertex flags read by the model shader.
const FLAG_GLASS: float = 1.0
const FLAG_FOLIAGE: float = 2.0
const FLAG_CROWN: float = 3.0
const FLAG_PLAIN_CROWN: float = 4.0
const FLAG_TURF: float = 5.0

static var _model_material: ShaderMaterial
static var _glass_material: ShaderMaterial
static var _glow_scale: float = 1.0
static var _lamps: float = 0.0


## The one material every baked model uses. Built once: two texture arrays of the detail
## maps, layer index = Detail value (layer 0 is plain white and a flat normal).
static func model_material() -> ShaderMaterial:
	if _model_material:
		return _model_material
	var colour_layers: Array[Image] = []
	var normal_layers: Array[Image] = []
	for detail: int in Detail.size():
		if DETAIL_FILES.has(detail):
			var file: String = TEXTURE_FOLDER + DETAIL_FILES[detail]
			colour_layers.append(_layer(file + "_detail.png", Color.WHITE))
			normal_layers.append(_layer(file + "_normal.png", Color(0.5, 0.5, 1.0)))
		else:
			colour_layers.append(_plain(Color.WHITE))
			normal_layers.append(_plain(Color(0.5, 0.5, 1.0)))
	var colours: Texture2DArray = Texture2DArray.new()
	colours.create_from_images(colour_layers)
	var bumps: Texture2DArray = Texture2DArray.new()
	bumps.create_from_images(normal_layers)
	_model_material = ShaderMaterial.new()
	_model_material.shader = MODEL_SHADER
	_model_material.set_shader_parameter("details", colours)
	_model_material.set_shader_parameter("normals", bumps)
	return _model_material


## The see-through material of clear glass (CLEAR).
static func glass_material() -> ShaderMaterial:
	if _glass_material == null:
		_glass_material = ShaderMaterial.new()
		_glass_material.shader = GLASS_SHADER
	return _glass_material


static func is_clear(surface_name: StringName) -> bool:
	return surface_name in CLEAR


## What a named surface puts into its vertices for the model shader: linear albedo with
## roughness in alpha, and (detail layer, flags).
static func vertex_look(surface_name: StringName) -> Array:
	if not TABLE.has(surface_name):
		push_error("No material named '%s'" % surface_name)
		return [Color(Color.MAGENTA, 1.0), Vector2.ZERO]
	var row: Array = TABLE[surface_name]
	var albedo: Color = row[0]
	var detail: Detail = row[1]
	var roughness: float = row[2]
	var flags: float = 0.0
	if surface_name in GLOWING:
		flags = FLAG_GLASS
	elif surface_name in CROWNS:
		flags = FLAG_CROWN
	elif surface_name in PLAIN_CROWNS:
		flags = FLAG_PLAIN_CROWN
	elif surface_name in TURFS:
		flags = FLAG_TURF
	elif detail in FOLIAGE:
		flags = FLAG_FOLIAGE
	var linear: Color = albedo.srgb_to_linear()
	return [Color(linear.r, linear.g, linear.b, roughness), Vector2(float(detail), flags)]


static func has_material(surface_name: StringName) -> bool:
	return TABLE.has(surface_name)


## Paints the deciduous crowns for a season (src/data/seasons.gd look).
static func set_season(look: Dictionary) -> void:
	var material: ShaderMaterial = model_material()
	for key: String in ["crown_mix", "crown_a", "crown_b", "crown_c", "blossom", "snow"]:
		material.set_shader_parameter(key, look[key])
	material.set_shader_parameter("willow_colour", look["willow"])
	material.set_shader_parameter("willow_accent", look["willow_accent"])
	material.set_shader_parameter("willow_green_share", look["willow_green"])
	_glow_scale = look["window_glow"]
	_lamps = look["lamps"]


## Lamps behind the windows: 0 by day, 1 at dusk (brighter in winter, by the season's
## window_glow; on a winter afternoon they never go quite out, by its lamps).
static func set_window_glow(amount: float) -> void:
	var lit: float = maxf(clampf(amount, 0.0, 1.0), _lamps)
	for material: ShaderMaterial in [model_material(), glass_material()]:
		material.set_shader_parameter("glow", lit * _glow_scale)


static func _layer(path: String, fallback: Color) -> Image:
	var texture: Texture2D = load(path)
	if texture == null:
		push_error("Cannot load the detail map %s" % path)
		return _plain(fallback)
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	if image.get_width() != LAYER_PIXELS or image.get_height() != LAYER_PIXELS:
		image.resize(LAYER_PIXELS, LAYER_PIXELS, Image.INTERPOLATE_BILINEAR)
	image.generate_mipmaps()
	return image


static func _plain(colour: Color) -> Image:
	var image: Image = Image.create_empty(LAYER_PIXELS, LAYER_PIXELS, false, Image.FORMAT_RGBA8)
	image.fill(colour)
	image.generate_mipmaps()
	return image

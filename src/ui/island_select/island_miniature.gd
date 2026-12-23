class_name IslandMiniature
extends RefCounted
## A small painted top view of an island for the season map: its real coast and hills
## (hill-shaded from the north-west), beach, rock, trees as dots in the season's colours
## and the landmark as a gold point. Made from the island's recipe, cached per island and
## size. Painted at about one and a half times the size it is shown at, so it stays crisp
## on the season map (SMALL) and large on the endless screen (LARGE).

const SMALL: int = 256
const LARGE: int = 512
## Sizes of the dots in cells: tree crowns, pines, rocks and the landmark.
const CROWN: float = 0.42
const PINE_CROWN: float = 0.34
const STONE: float = 0.3
const MARK: float = 0.75
const INK: Color = Color("2a221e")
const SAND: Color = Color("dcc79a")
const ROCK: Color = Color("a39a8c")
const SHALLOW: Color = Color("6fb8b0")
const PINE: Color = Color("3f5634")
const LANDMARK: Color = Color("f2b33d")
const SNOW: Color = Color("eef2f7")
const ICE: Color = Color("bcd6e4")

static var _cache: Dictionary[String, ImageTexture] = {}


static func texture(island: IslandDef, pixels: int = SMALL) -> ImageTexture:
	var key: String = "%s@%d" % [island.id, pixels]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(paint(island, pixels))
	return _cache[key]


static func paint(island: IslandDef, pixels: int = SMALL) -> Image:
	var terrain: IslandTerrain = IslandShape.build(island.recipe)
	var field: Heightfield = terrain.heightfield
	var look: Dictionary = Seasons.look(island.season)
	var cell: float = float(field.width) / float(pixels)
	var heights: PackedFloat32Array = _smooth_heights(field, pixels)
	var image: Image = Image.create_empty(pixels, pixels, false, Image.FORMAT_RGBA8)
	var snow: float = look["snow"]
	var moss: Color = look["moss"]
	var straw: Color = look["straw"]
	moss = moss.lerp(SNOW, snow * 0.85)
	straw = straw.lerp(SNOW, snow * 0.8)
	var lake: Dictionary[Vector2i, bool] = {}
	if snow > 0.0:
		for water: Vector2i in IceView.lake_cells(field):
			lake[water] = true
	for y: int in pixels:
		for x: int in pixels:
			var here: float = heights[y * pixels + x]
			var colour: Color = _ground(heights, x, y, here, moss, straw, cell, pixels)
			if lake.has(Vector2i(int((x + 0.5) * cell), int((y + 0.5) * cell))):
				colour = ICE
			image.set_pixel(x, y, colour)
	for feature: IslandFeature in terrain.features:
		_dot(image, feature, look, cell, true)
	for feature: IslandFeature in terrain.features:
		_dot(image, feature, look, cell, false)
	return image


## The corner heights resized to the picture with cubic filtering, so slopes shade smoothly
## instead of in cell sized facets.
static func _smooth_heights(field: Heightfield, pixels: int) -> PackedFloat32Array:
	var corners: Image = Image.create_empty(
		field.width + 1, field.depth + 1, false, Image.FORMAT_RF
	)
	for z: int in field.depth + 1:
		for x: int in field.width + 1:
			corners.set_pixel(x, z, Color(field.corner(x, z), 0.0, 0.0))
	corners.resize(pixels, pixels, Image.INTERPOLATE_CUBIC)
	return corners.get_data().to_float32_array()


static func _ground(
	heights: PackedFloat32Array,
	x: int,
	y: int,
	here: float,
	moss: Color,
	straw: Color,
	cell: float,
	pixels: int
) -> Color:
	if here <= 0.0:
		var shallow: float = clampf(1.0 + here / 0.7, 0.0, 1.0)
		return Color(SHALLOW, 0.55 * shallow * shallow)
	var east: float = heights[y * pixels + mini(x + 1, pixels - 1)]
	var west: float = heights[y * pixels + maxi(x - 1, 0)]
	var south: float = heights[mini(y + 1, pixels - 1) * pixels + x]
	var north: float = heights[maxi(y - 1, 0) * pixels + x]
	var slope: Vector2 = Vector2(east - west, south - north) / (2.0 * cell)
	var light: float = clampf(0.78 - (slope.x + slope.y) * 0.55, 0.35, 1.15)
	var colour: Color = moss.lerp(straw, clampf((here - 0.9) * 0.6, 0.0, 0.7))
	if slope.length() > 0.75:
		colour = colour.lerp(ROCK, clampf((slope.length() - 0.75) * 2.0, 0.0, 1.0))
	if here < 0.3:
		colour = SAND
	colour = Color(colour.r * light, colour.g * light, colour.b * light, 1.0)
	var coast: bool = north <= 0.0 or south <= 0.0 or east <= 0.0 or west <= 0.0
	return colour.lerp(INK, 0.55) if coast else colour


## A feature as a round dot with a dark rim, or (shade) its soft shadow to the south-east.
static func _dot(
	image: Image, feature: IslandFeature, look: Dictionary, cell: float, shade: bool
) -> void:
	var centre: Vector2 = Vector2(feature.position.x, feature.position.z) / cell
	var radius: float = CROWN * feature.scale / cell
	var colour: Color = look["crown_a"]
	match feature.kind:
		IslandFeature.Kind.PINE:
			colour = PINE
			radius = PINE_CROWN * feature.scale / cell
		IslandFeature.Kind.ROCK:
			colour = ROCK.darkened(0.15)
			radius = STONE * feature.scale / cell
		IslandFeature.Kind.LANDMARK:
			colour = LANDMARK
			radius = MARK / cell
	radius = maxf(radius, 1.6)
	if shade:
		centre += Vector2(0.45, 0.6) * radius
	var size: Vector2i = image.get_size()
	for y: int in range(floori(centre.y - radius - 1.0), ceili(centre.y + radius + 1.0)):
		for x: int in range(floori(centre.x - radius - 1.0), ceili(centre.x + radius + 1.0)):
			if x < 0 or y < 0 or x >= size.x or y >= size.y:
				continue
			var gap: float = Vector2(x + 0.5, y + 0.5).distance_to(centre)
			var cover: float = clampf(radius + 0.5 - gap, 0.0, 1.0)
			if cover <= 0.0:
				continue
			var under: Color = image.get_pixel(x, y)
			if shade:
				if under.a > 0.9:
					image.set_pixel(x, y, under.lerp(INK, 0.35 * cover))
				continue
			var rim: float = clampf(gap - (radius - 1.4), 0.0, 1.0)
			var toward_light: float = (centre.x - float(x) + centre.y - float(y)) / (radius * 3.0)
			var lit: float = clampf(0.5 + toward_light, 0.0, 1.0)
			var tint: Color = colour.lightened(0.18 * lit).lerp(colour.darkened(0.45), rim)
			image.set_pixel(x, y, under.lerp(Color(tint, 1.0), cover))

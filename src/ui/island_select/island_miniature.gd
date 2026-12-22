class_name IslandMiniature
extends RefCounted
## A small painted top view of an island for the season map: its real coast and hills
## (hill-shaded from the north-west), beach, rock, trees as dots in the season's colours
## and the landmark as a gold point. Made from the island's recipe, cached per island.

const PIXELS: int = 128
const INK: Color = Color("2a221e")
const SAND: Color = Color("dcc79a")
const ROCK: Color = Color("a39a8c")
const SHALLOW: Color = Color("6fb8b0")
const PINE: Color = Color("3f5634")
const LANDMARK: Color = Color("f2b33d")
const SNOW: Color = Color("eef2f7")
const ICE: Color = Color("bcd6e4")

static var _cache: Dictionary[StringName, ImageTexture] = {}


static func texture(island: IslandDef) -> ImageTexture:
	if not _cache.has(island.id):
		_cache[island.id] = ImageTexture.create_from_image(paint(island))
	return _cache[island.id]


static func paint(island: IslandDef) -> Image:
	var terrain: IslandTerrain = IslandShape.build(island.recipe)
	var field: Heightfield = terrain.heightfield
	var look: Dictionary = Seasons.look(island.season)
	var cell: float = float(field.width) / float(PIXELS)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(PIXELS * PIXELS)
	for y: int in PIXELS:
		for x: int in PIXELS:
			heights[y * PIXELS + x] = field.height_at((x + 0.5) * cell, (y + 0.5) * cell)
	var image: Image = Image.create_empty(PIXELS, PIXELS, false, Image.FORMAT_RGBA8)
	var snow: float = look["snow"]
	var moss: Color = look["moss"]
	var straw: Color = look["straw"]
	moss = moss.lerp(SNOW, snow * 0.85)
	straw = straw.lerp(SNOW, snow * 0.8)
	var lake: Dictionary[Vector2i, bool] = {}
	if snow > 0.0:
		for water: Vector2i in IceView.lake_cells(field):
			lake[water] = true
	for y: int in PIXELS:
		for x: int in PIXELS:
			var here: float = heights[y * PIXELS + x]
			var colour: Color = _ground(heights, x, y, here, moss, straw, cell)
			if lake.has(Vector2i(int((x + 0.5) * cell), int((y + 0.5) * cell))):
				colour = ICE
			image.set_pixel(x, y, colour)
	for feature: IslandFeature in terrain.features:
		_dot(image, feature, look, cell)
	return image


static func _ground(
	heights: PackedFloat32Array, x: int, y: int, here: float, moss: Color, straw: Color, cell: float
) -> Color:
	if here <= 0.0:
		var shallow: float = clampf(1.0 + here / 0.7, 0.0, 1.0)
		return Color(SHALLOW, 0.55 * shallow * shallow)
	var east: float = heights[y * PIXELS + mini(x + 1, PIXELS - 1)]
	var west: float = heights[y * PIXELS + maxi(x - 1, 0)]
	var south: float = heights[mini(y + 1, PIXELS - 1) * PIXELS + x]
	var north: float = heights[maxi(y - 1, 0) * PIXELS + x]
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


static func _dot(image: Image, feature: IslandFeature, look: Dictionary, cell: float) -> void:
	var centre: Vector2 = Vector2(feature.position.x, feature.position.z) / cell
	var radius: float = 1.6
	var colour: Color = look["crown_a"]
	match feature.kind:
		IslandFeature.Kind.PINE:
			colour = PINE
		IslandFeature.Kind.ROCK:
			colour = ROCK.darkened(0.15)
			radius = 1.2
		IslandFeature.Kind.LANDMARK:
			colour = LANDMARK
			radius = 3.2
	for y: int in range(floori(centre.y - radius - 1.0), ceili(centre.y + radius + 1.0)):
		for x: int in range(floori(centre.x - radius - 1.0), ceili(centre.x + radius + 1.0)):
			if x < 0 or y < 0 or x >= PIXELS or y >= PIXELS:
				continue
			var gap: float = Vector2(x + 0.5, y + 0.5).distance_to(centre)
			if gap <= radius:
				var rim: bool = gap > radius - 0.9
				image.set_pixel(x, y, colour.darkened(0.45) if rim else colour)

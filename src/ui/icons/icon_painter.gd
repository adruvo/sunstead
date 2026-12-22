class_name IconPainter
extends RefCounted
## Small icons painted from distance functions, cached: sun, cloud, houses, hill, moon,
## padlock.
## Used by the HUD and by the badges over buildings. White on transparent with a soft dark
## edge, tinted by whoever shows them.

enum Icon { SUN, CLOUD, HOUSES, HILL, MOON, LOCK }

const SIZE: int = 96

static var _cache: Dictionary[Icon, ImageTexture] = {}


static func texture(icon: Icon) -> ImageTexture:
	if not _cache.has(icon):
		_cache[icon] = ImageTexture.create_from_image(paint(icon, SIZE))
	return _cache[icon]


## Icon for what a building wants.
static func for_rule(rule: BuildingKind.Rule) -> Icon:
	match rule:
		BuildingKind.Rule.SHADE:
			return Icon.CLOUD
		BuildingKind.Rule.NEIGHBOURS:
			return Icon.HOUSES
		BuildingKind.Rule.HIGH_GROUND:
			return Icon.HILL
	return Icon.SUN


static func paint(icon: Icon, size: int) -> Image:
	var image: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var scale: float = float(size)
	for y: int in size:
		for x: int in size:
			var p: Vector2 = Vector2(x + 0.5, y + 0.5) / scale - Vector2(0.5, 0.5)
			var d: float = distance(icon, p) * scale
			var body: float = clampf(0.5 - d, 0.0, 1.0)
			var rim: float = clampf(0.5 - (d - 0.045 * scale), 0.0, 1.0)
			var colour: Color = Color(0.165, 0.133, 0.118, rim * 0.8).lerp(Color.WHITE, body)
			colour.a = maxf(body, rim * 0.8)
			image.set_pixel(x, y, colour)
	return image


## Signed distance in units of the icon size (negative inside).
static func distance(icon: Icon, p: Vector2) -> float:
	match icon:
		Icon.SUN:
			var disc: float = p.length() - 0.2
			var angle: float = atan2(p.y, p.x)
			var ray_angle: float = roundf(angle / (TAU / 8.0)) * (TAU / 8.0)
			var along: Vector2 = Vector2.from_angle(ray_angle)
			var local: Vector2 = Vector2(p.dot(along), p.dot(along.orthogonal()))
			var taper: float = 0.055 * clampf((0.44 - local.x) / 0.17, 0.0, 1.0)
			var ray: float = maxf(maxf(0.27 - local.x, local.x - 0.44), absf(local.y) - taper)
			return minf(disc, ray)
		Icon.CLOUD:
			var a: float = (p - Vector2(-0.14, 0.06)).length() - 0.15
			var b: float = (p - Vector2(0.05, -0.05)).length() - 0.2
			var c: float = (p - Vector2(0.21, 0.08)).length() - 0.13
			var base: float = _box(p - Vector2(0.03, 0.13), Vector2(0.29, 0.09)) - 0.02
			return minf(minf(a, b), minf(c, base))
		Icon.HOUSES:
			return minf(
				_house(p - Vector2(-0.16, 0.06), 0.16), _house(p - Vector2(0.15, -0.02), 0.2)
			)
		Icon.HILL:
			var hill: float = maxf((p - Vector2(0.0, 0.62)).length() - 0.62, p.y - 0.3)
			var flag: float = _box(p - Vector2(0.06, -0.25), Vector2(0.1, 0.06))
			var pole: float = _box(p - Vector2(-0.03, -0.17), Vector2(0.018, 0.16))
			return minf(hill, minf(flag, pole))
		Icon.MOON:
			var outer: float = p.length() - 0.3
			var inner: float = (p - Vector2(0.13, -0.1)).length() - 0.25
			return maxf(outer, -inner)
		Icon.LOCK:
			var body: float = _box(p - Vector2(0.0, 0.1), Vector2(0.22, 0.17)) - 0.03
			var ring: float = absf((p - Vector2(0.0, -0.08)).length() - 0.15) - 0.045
			var shackle: float = maxf(ring, p.y + 0.02)
			var hole: float = (p - Vector2(0.0, 0.08)).length() - 0.045
			return minf(maxf(body, -hole), shackle)
	return 1.0


static func _house(p: Vector2, size: float) -> float:
	var walls: float = _box(p - Vector2(0.0, size * 0.45), Vector2(size * 0.7, size * 0.55))
	var roof_point: Vector2 = Vector2(absf(p.x), p.y + size * 0.55)
	var roof: float = maxf(
		roof_point.dot(Vector2(0.7071, 0.7071)) - size * 0.55, -(p.y + size * 0.0) - size * 0.95
	)
	roof = maxf(roof, p.y - size * 0.05)
	return minf(walls, roof)


static func _box(p: Vector2, half: Vector2) -> float:
	var q: Vector2 = p.abs() - half
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)

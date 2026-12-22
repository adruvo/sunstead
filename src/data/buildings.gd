class_name Buildings
extends RefCounted
## Every building of the game as data. The numbers are the rules of docs/gdd.md; the boxes
## hug the models built by art/blender/buildings.py (test/unit/content_test.gd checks it).

const COTTAGE: StringName = &"cottage"
const VINEYARD: StringName = &"vineyard"
const DRYING_RACKS: StringName = &"drying_racks"
const ORCHARD: StringName = &"orchard"
const CELLAR: StringName = &"cellar"
const MUSHROOM_SHED: StringName = &"mushroom_shed"
const WATCHTOWER: StringName = &"watchtower"
const WINDMILL: StringName = &"windmill"
const CHAPEL: StringName = &"chapel"
const BEEHIVES: StringName = &"beehives"
const GLASSHOUSE: StringName = &"glasshouse"
const FISHING_HUT: StringName = &"fishing_hut"
const LIGHTHOUSE: StringName = &"lighthouse"
const SUNDIAL_GARDEN: StringName = &"sundial_garden"
const ICE_HOUSE: StringName = &"ice_house"
const ORDER: Array[StringName] = [
	COTTAGE,
	VINEYARD,
	DRYING_RACKS,
	ORCHARD,
	BEEHIVES,
	GLASSHOUSE,
	CELLAR,
	MUSHROOM_SHED,
	WATCHTOWER,
	WINDMILL,
	CHAPEL,
	FISHING_HUT,
	LIGHTHOUSE,
	SUNDIAL_GARDEN,
	ICE_HOUSE,
]

static var _all: Array[BuildingKind] = []


static func all() -> Array[BuildingKind]:
	if _all.is_empty():
		_all = [
			_cottage(),
			_vineyard(),
			_drying_racks(),
			_orchard(),
			_beehives(),
			_glasshouse(),
			_cellar(),
			_mushroom_shed(),
			_watchtower(),
			_windmill(),
			_chapel(),
			_fishing_hut(),
			_lighthouse(),
			_sundial_garden(),
			_ice_house(),
		]
	return _all


static func by_id(id: StringName) -> BuildingKind:
	for kind: BuildingKind in all():
		if kind.id == id:
			return kind
	return null


static func index_of(id: StringName) -> int:
	return ORDER.find(id)


static func _cottage() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(COTTAGE, Vector2i(1, 1))
	kind.wants_light(BuildingKind.Rule.SUN, SunPath.Span.MORNING, 0.25, 0.75)
	kind.value = 6
	kind.material = &"timber"
	kind.box(Vector3(0.14, 0.0, 0.2), Vector3(0.86, 0.62, 0.8))
	kind.box(Vector3(0.1, 0.62, 0.14), Vector3(0.9, 0.84, 0.86))
	kind.box(Vector3(0.1, 0.84, 0.3), Vector3(0.9, 1.04, 0.7))
	kind.box(Vector3(0.1, 1.04, 0.42), Vector3(0.9, 1.18, 0.58))
	kind.box(Vector3(0.66, 0.84, 0.36), Vector3(0.8, 1.3, 0.5))
	return kind.probe(Vector3(0.5, 0.26, 0.9))


static func _vineyard() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(VINEYARD, Vector2i(2, 1))
	kind.wants_light(BuildingKind.Rule.SUN, SunPath.Span.ALL, 0.4, 0.9)
	kind.value = 10
	kind.self_shadow = false
	kind.material = &"earth"
	for row: float in [0.18, 0.5, 0.82]:
		kind.box(Vector3(0.1, 0.0, row - 0.07), Vector3(1.9, 0.36, row + 0.07))
	for x: float in [0.35, 0.8, 1.2, 1.65]:
		kind.probe(Vector3(x, 0.38, 0.5))
	return kind


static func _drying_racks() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(DRYING_RACKS, Vector2i(1, 1))
	kind.wants_light(BuildingKind.Rule.SUN, SunPath.Span.MIDDAY, 0.3, 0.9)
	kind.value = 5
	kind.self_shadow = false
	kind.material = &"cloth"
	kind.box(Vector3(0.12, 0.0, 0.2), Vector3(0.88, 0.56, 0.4))
	kind.box(Vector3(0.12, 0.0, 0.6), Vector3(0.88, 0.56, 0.8))
	kind.probe(Vector3(0.3, 0.58, 0.5))
	return kind.probe(Vector3(0.7, 0.58, 0.5))


static func _orchard() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(ORCHARD, Vector2i(2, 2))
	kind.wants_light(BuildingKind.Rule.SUN, SunPath.Span.AFTERNOON, 0.3, 0.8)
	kind.value = 8
	kind.self_shadow = false
	kind.material = &"leaves"
	for spot: Vector2 in [
		Vector2(0.5, 0.5), Vector2(1.5, 0.5), Vector2(0.5, 1.5), Vector2(1.5, 1.5)
	]:
		kind.box(
			Vector3(spot.x - 0.32, 0.32, spot.y - 0.32), Vector3(spot.x + 0.32, 0.95, spot.y + 0.32)
		)
		kind.probe(Vector3(spot.x, 0.97, spot.y))
	return kind


static func _cellar() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(CELLAR, Vector2i(1, 1))
	kind.wants_light(BuildingKind.Rule.SHADE, SunPath.Span.ALL, 0.2, 0.65)
	kind.value = 5
	kind.material = &"stone"
	kind.box(Vector3(0.1, 0.0, 0.1), Vector3(0.9, 0.3, 0.9))
	kind.box(Vector3(0.24, 0.3, 0.24), Vector3(0.76, 0.45, 0.76))
	return kind.probe(Vector3(0.5, 0.47, 0.5))


static func _mushroom_shed() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(MUSHROOM_SHED, Vector2i(1, 1))
	kind.wants_light(BuildingKind.Rule.SHADE, SunPath.Span.ALL, 0.1, 0.45)
	kind.value = 7
	kind.material = &"timber"
	kind.box(Vector3(0.18, 0.0, 0.2), Vector3(0.82, 0.45, 0.8))
	kind.box(Vector3(0.12, 0.45, 0.14), Vector3(0.88, 0.62, 0.86))
	kind.box(Vector3(0.12, 0.62, 0.3), Vector3(0.88, 0.76, 0.7))
	return kind.probe(Vector3(0.5, 0.77, 0.5))


static func _watchtower() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(WATCHTOWER, Vector2i(1, 1))
	kind.rule = BuildingKind.Rule.NEIGHBOURS
	kind.value = 6
	kind.bonus = 1
	kind.radius = 3.5
	kind.material = &"stone"
	kind.box(Vector3(0.22, 0.0, 0.22), Vector3(0.78, 2.9, 0.78))
	kind.box(Vector3(0.14, 2.9, 0.14), Vector3(0.86, 3.25, 0.86))
	kind.box(Vector3(0.18, 3.25, 0.18), Vector3(0.82, 3.38, 0.82))
	return kind.box(Vector3(0.32, 3.38, 0.32), Vector3(0.68, 3.6, 0.68))


static func _windmill() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(WINDMILL, Vector2i(1, 1))
	kind.rule = BuildingKind.Rule.HIGH_GROUND
	kind.value = 4
	kind.bonus = 3
	kind.material = &"timber"
	kind.box(Vector3(0.18, 0.0, 0.18), Vector3(0.82, 1.2, 0.82))
	kind.box(Vector3(0.25, 1.2, 0.25), Vector3(0.75, 2.4, 0.75))
	return kind.box(Vector3(0.28, 2.4, 0.28), Vector3(0.72, 3.0, 0.72))


static func _chapel() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(CHAPEL, Vector2i(2, 1))
	kind.rule = BuildingKind.Rule.NEIGHBOURS
	kind.value = 5
	kind.bonus = 2
	kind.radius = 4.0
	kind.counts = COTTAGE
	kind.material = &"stone"
	kind.box(Vector3(0.1, 0.0, 0.2), Vector3(1.45, 0.8, 0.8))
	kind.box(Vector3(0.06, 0.8, 0.14), Vector3(1.45, 0.98, 0.86))
	kind.box(Vector3(0.06, 0.98, 0.32), Vector3(1.45, 1.15, 0.68))
	kind.box(Vector3(1.45, 0.0, 0.25), Vector3(1.9, 1.9, 0.75))
	kind.box(Vector3(1.48, 1.9, 0.3), Vector3(1.87, 2.5, 0.7))
	return kind.box(Vector3(1.6, 2.5, 0.42), Vector3(1.75, 3.2, 0.58))


## Three hives on a low bench; the bees want the morning sun on their doors. The hives are
## a field: their own bodies do not shade the probes on their roofs.
static func _beehives() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(BEEHIVES, Vector2i(1, 1))
	kind.wants_light(BuildingKind.Rule.SUN, SunPath.Span.MORNING, 0.3, 0.8)
	kind.value = 5
	kind.self_shadow = false
	kind.material = &"hives"
	kind.box(Vector3(0.12, 0.0, 0.3), Vector3(0.88, 0.5, 0.7))
	for x: float in [0.25, 0.5, 0.75]:
		kind.probe(Vector3(x, 0.52, 0.5))
	return kind


## A long glasshouse on a low brick wall: it wants full sun the whole day.
static func _glasshouse() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(GLASSHOUSE, Vector2i(2, 1))
	kind.wants_light(BuildingKind.Rule.SUN, SunPath.Span.ALL, 0.6, 0.95)
	kind.value = 11
	kind.self_shadow = false
	kind.material = &"glass"
	kind.box(Vector3(0.08, 0.0, 0.12), Vector3(1.92, 0.3, 0.88))
	kind.box(Vector3(0.1, 0.3, 0.14), Vector3(1.9, 0.62, 0.86))
	kind.box(Vector3(0.1, 0.62, 0.3), Vector3(1.9, 0.86, 0.7))
	for x: float in [0.5, 1.0, 1.5]:
		kind.probe(Vector3(x, 0.88, 0.5))
	return kind


## A tarred hut on the shore with its nets on a rack in front: the nets want the
## afternoon sun to dry. It must touch the water.
static func _fishing_hut() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(FISHING_HUT, Vector2i(1, 1))
	kind.wants_light(BuildingKind.Rule.SUN, SunPath.Span.AFTERNOON, 0.3, 0.8)
	kind.value = 6
	kind.shore = true
	kind.material = &"timber"
	kind.box(Vector3(0.18, 0.0, 0.2), Vector3(0.82, 0.5, 0.72))
	kind.box(Vector3(0.14, 0.5, 0.16), Vector3(0.86, 0.78, 0.76))
	kind.box(Vector3(0.1, 0.0, 0.78), Vector3(0.9, 0.42, 0.9))
	return kind.probe(Vector3(0.5, 0.44, 0.84))


## A tall lighthouse on the shore: it counts the fishing huts within five cells. Its tower
## throws the longest shadow of any building.
static func _lighthouse() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(LIGHTHOUSE, Vector2i(1, 1))
	kind.rule = BuildingKind.Rule.NEIGHBOURS
	kind.value = 5
	kind.bonus = 2
	kind.radius = 5.0
	kind.counts = FISHING_HUT
	kind.shore = true
	kind.material = &"stone"
	kind.box(Vector3(0.15, 0.0, 0.15), Vector3(0.85, 0.35, 0.85))
	kind.box(Vector3(0.24, 0.35, 0.24), Vector3(0.76, 2.6, 0.76))
	kind.box(Vector3(0.18, 2.6, 0.18), Vector3(0.82, 2.75, 0.82))
	kind.box(Vector3(0.28, 2.75, 0.28), Vector3(0.72, 3.15, 0.72))
	return kind.box(Vector3(0.33, 3.15, 0.33), Vector3(0.67, 3.45, 0.67))


## A small formal garden round a sundial: it wants sun in every hour of the day, so it
## needs open ground far from tall neighbours. Low hedges do not shade the dial.
static func _sundial_garden() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(SUNDIAL_GARDEN, Vector2i(1, 1))
	kind.wants_light(BuildingKind.Rule.SUN, SunPath.Span.ALL, 0.85, 1.0)
	kind.value = 12
	kind.self_shadow = false
	kind.material = &"stone"
	kind.box(Vector3(0.08, 0.0, 0.08), Vector3(0.92, 0.12, 0.92))
	kind.box(Vector3(0.4, 0.12, 0.4), Vector3(0.6, 0.45, 0.6))
	return kind.probe(Vector3(0.5, 0.47, 0.5))


## A stone ice house sunk in a turf mound, packed with lake ice under straw: the ice keeps
## when the afternoon sun stays off the vent on its crown.
static func _ice_house() -> BuildingKind:
	var kind: BuildingKind = BuildingKind.new(ICE_HOUSE, Vector2i(1, 1))
	kind.wants_light(BuildingKind.Rule.SHADE, SunPath.Span.AFTERNOON, 0.15, 0.6)
	kind.value = 7
	kind.material = &"ice"
	kind.box(Vector3(0.1, 0.0, 0.1), Vector3(0.9, 0.38, 0.9))
	kind.box(Vector3(0.22, 0.38, 0.22), Vector3(0.78, 0.62, 0.78))
	kind.box(Vector3(0.4, 0.62, 0.4), Vector3(0.6, 0.76, 0.6))
	return kind.probe(Vector3(0.5, 0.78, 0.5))

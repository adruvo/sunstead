class_name BuildingKind
extends RefCounted
## One kind of building: footprint, scored volume, probes and its rule. Rows live in
## src/data/buildings.gd. Local coordinates: footprint from (0, 0) to (size.x, size.y) on the
## ground, y up from the plinth top, the front (door) faces +Z (south) at rotation 0.

enum Rule { SUN, SHADE, NEIGHBOURS, HIGH_GROUND }

var id: StringName
var size: Vector2i = Vector2i.ONE
var boxes: Array[AABB] = []
var probes: PackedVector3Array = PackedVector3Array()
var rule: Rule = Rule.SUN
var window: SunPath.Span = SunPath.Span.ALL
var low: float = 0.0
var high: float = 1.0
var value: int = 0
## When false the building's own boxes do not shade its own probes (fields, racks).
var self_shadow: bool = true
## NEIGHBOURS: radius in cells and the kind counted (empty = every building).
var radius: float = 0.0
var counts: StringName = &""
## Points per counted neighbour or per unit of ground height.
var bonus: int = 0
## Which placement sound and dust the view uses.
var material: StringName = &"timber"
## Must stand on the shore: one footprint cell next to the sea (docs/gdd.md, placement).
var shore: bool = false


func _init(kind_id: StringName, footprint: Vector2i) -> void:
	id = kind_id
	size = footprint


func box(from: Vector3, to: Vector3) -> BuildingKind:
	boxes.append(AABB(from, to - from))
	return self


func probe(at: Vector3) -> BuildingKind:
	probes.append(at)
	return self


func wants_light(
	light_rule: Rule, light_window: SunPath.Span, lo: float, hi: float
) -> BuildingKind:
	rule = light_rule
	window = light_window
	low = lo
	high = hi
	return self


func is_landmark() -> bool:
	return rule == Rule.NEIGHBOURS or rule == Rule.HIGH_GROUND


func height() -> float:
	var top: float = 0.0
	for part: AABB in boxes:
		top = maxf(top, part.end.y)
	return top


## Footprint size after turning by rotation quarter turns.
func turned_size(rotation: int) -> Vector2i:
	return Vector2i(size.y, size.x) if rotation % 2 == 1 else size

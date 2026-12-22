class_name Scorer
extends RefCounted
## The scoring rules of docs/gdd.md as pure functions.


## Share of lit probe-samples in the building's window, 0 to 1.
static func exposure(kind: BuildingKind, masks: PackedInt32Array) -> float:
	if masks.is_empty():
		return 0.0
	var window: int = SunPath.window_mask(kind.window)
	var lit: int = 0
	for mask: int in masks:
		lit += bit_count(mask & window)
	return float(lit) / float(masks.size() * SunPath.window_size(kind.window))


## Points of a sun or shade building from its probe masks.
static func light_points(kind: BuildingKind, masks: PackedInt32Array) -> int:
	return roundi(float(kind.value) * satisfaction(kind, exposure(kind, masks)))


## 0 to 1: how happy a building is with an exposure.
static func satisfaction(kind: BuildingKind, share: float) -> float:
	var span: float = maxf(kind.high - kind.low, 0.0001)
	if kind.rule == BuildingKind.Rule.SHADE:
		return clampf((kind.high - share) / span, 0.0, 1.0)
	return clampf((share - kind.low) / span, 0.0, 1.0)


## Points of a landmark that counts neighbours.
static func neighbour_points(kind: BuildingKind, count: int) -> int:
	return kind.value + kind.bonus * count


## Points of a landmark that wants high ground.
static func height_points(kind: BuildingKind, base_height: float) -> int:
	return kind.value + kind.bonus * maxi(floori(base_height), 0)


## Does a landmark count this neighbour?
static func counts_as_neighbour(landmark: Placement, other: Placement) -> bool:
	if landmark == other or landmark.kind.rule != BuildingKind.Rule.NEIGHBOURS:
		return false
	if landmark.kind.counts != &"" and other.kind.id != landmark.kind.counts:
		return false
	return landmark.centre().distance_to(other.centre()) <= landmark.kind.radius


static func bit_count(value: int) -> int:
	var count: int = 0
	var rest: int = value
	while rest != 0:
		rest &= rest - 1
		count += 1
	return count

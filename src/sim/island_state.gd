class_name IslandState
extends RefCounted
## The buildings on one island and their light. Answers previews and applies placements.
## A new building only re-tests other probes against its own boxes, so a preview is cheap.

const FREE: int = -1
const FEATURE: int = -2

var terrain: IslandTerrain
var sun: SunPath
var placements: Array[Placement] = []
var masks: Array[PackedInt32Array] = []
var points: PackedInt32Array = PackedInt32Array()
var _occupancy: PackedInt32Array = PackedInt32Array()
var _store: BoxStore
var _solver: ShadowSolver


func _init(island_terrain: IslandTerrain, sun_path: SunPath) -> void:
	terrain = island_terrain
	sun = sun_path
	var field: Heightfield = terrain.heightfield
	_occupancy.resize(field.width * field.depth)
	_occupancy.fill(FREE)
	_store = BoxStore.new(field.width, field.depth)
	for feature: IslandFeature in terrain.features:
		for spot: Vector2i in feature.cells:
			if field.contains_cell(spot):
				_occupancy[_index(spot)] = FEATURE
		_store.add(BoxStore.FEATURE_OWNER, feature.boxes)
	_solver = ShadowSolver.new(field, sun, _store)


func total() -> int:
	var sum: int = 0
	for value: int in points:
		sum += value
	return sum


func occupant(cell: Vector2i) -> int:
	if not terrain.heightfield.contains_cell(cell):
		return FEATURE
	return _occupancy[_index(cell)]


## Why a kind cannot stand here, or OK.
func check(kind: BuildingKind, cell: Vector2i, rotation: int) -> PlacementPreview.Reason:
	var field: Heightfield = terrain.heightfield
	var low: float = INF
	var high: float = -INF
	for spot: Vector2i in Placement.footprint(kind, cell, rotation):
		if not field.contains_cell(spot):
			return PlacementPreview.Reason.OUTSIDE
		if not field.is_land(spot):
			return PlacementPreview.Reason.WATER
		var taken: int = _occupancy[_index(spot)]
		if taken == FEATURE:
			return PlacementPreview.Reason.FEATURE
		if taken != FREE:
			return PlacementPreview.Reason.OCCUPIED
		low = minf(low, field.cell_min(spot))
		high = maxf(high, field.cell_max(spot))
	if high - low > Heightfield.MAX_STEP:
		return PlacementPreview.Reason.TOO_STEEP
	if kind.shore and not _touches_sea(kind, cell, rotation):
		return PlacementPreview.Reason.NOT_SHORE
	return PlacementPreview.Reason.OK


## True when a footprint cell has the sea (or the grid's edge) as a side neighbour.
func _touches_sea(kind: BuildingKind, cell: Vector2i, rotation: int) -> bool:
	var field: Heightfield = terrain.heightfield
	for spot: Vector2i in Placement.footprint(kind, cell, rotation):
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = spot + side
			if not field.contains_cell(next) or not field.is_land(next):
				return true
	return false


## True when the kind fits anywhere on the island in any rotation.
func fits_anywhere(kind: BuildingKind) -> bool:
	var field: Heightfield = terrain.heightfield
	var turns: int = 1 if kind.size.x == kind.size.y else 2
	for z: int in field.depth:
		for x: int in field.width:
			for rotation: int in turns:
				if check(kind, Vector2i(x, z), rotation) == PlacementPreview.Reason.OK:
					return true
	return false


func plinth_height(kind: BuildingKind, cell: Vector2i, rotation: int) -> float:
	var high: float = -INF
	for spot: Vector2i in Placement.footprint(kind, cell, rotation):
		high = maxf(high, terrain.heightfield.cell_max(spot))
	return high


func preview(kind: BuildingKind, cell: Vector2i, rotation: int) -> PlacementPreview:
	var reason: PlacementPreview.Reason = check(kind, cell, rotation)
	if reason != PlacementPreview.Reason.OK:
		return PlacementPreview.invalid(reason)
	var result: PlacementPreview = PlacementPreview.new()
	result.valid = true
	result.reason = reason
	var placed: Placement = Placement.new(kind, cell, rotation, plinth_height(kind, cell, rotation))
	result.placement = placed
	var own_boxes: Array[AABB] = placed.boxes if kind.self_shadow else ([] as Array[AABB])
	for probe: Vector3 in placed.probes:
		result.masks.append(_solver.lit_mask(probe, BoxStore.NOBODY, own_boxes))
	result.points = _points_of(placed, result.masks, placed)
	result.delta = result.points
	var bounds: AABB = placed.bounds()
	for index: int in placements.size():
		var other: Placement = placements[index]
		var old_masks: PackedInt32Array = masks[index]
		var new_masks: PackedInt32Array = old_masks.duplicate()
		var shaded: bool = false
		for probe_index: int in other.probes.size():
			var before: int = old_masks[probe_index]
			var after: int = ShadowSolver.shade_by(
				before, other.probes[probe_index], sun, placed.boxes, bounds
			)
			if after != before:
				new_masks[probe_index] = after
				shaded = true
		var counted: bool = Scorer.counts_as_neighbour(other, placed)
		if not shaded and not counted:
			continue
		var new_points: int = _points_of(other, new_masks, placed)
		if shaded:
			result.changed_masks[index] = new_masks
		if new_points != points[index]:
			result.changed_points[index] = new_points
			result.changes[index] = new_points - points[index]
			result.delta += new_points - points[index]
	return result


func commit(result: PlacementPreview) -> void:
	assert(result.valid, "commit needs a valid preview")
	var index: int = placements.size()
	for changed: int in result.changed_masks:
		masks[changed] = result.changed_masks[changed]
	for changed: int in result.changed_points:
		points[changed] = result.changed_points[changed]
	placements.append(result.placement)
	masks.append(result.masks)
	points.append(result.points)
	for spot: Vector2i in result.placement.cells:
		_occupancy[_index(spot)] = index
	_store.add(index, result.placement.boxes)


## Puts the island under another sun (a new week) and re-evaluates every building.
func relight(sun_path: SunPath) -> void:
	sun = sun_path
	_solver = ShadowSolver.new(terrain.heightfield, sun, _store)
	for index: int in placements.size():
		var placed: Placement = placements[index]
		var skip: int = index if not placed.kind.self_shadow else BoxStore.NOBODY
		var fresh: PackedInt32Array = PackedInt32Array()
		for probe: Vector3 in placed.probes:
			fresh.append(_solver.lit_mask(probe, skip, [] as Array[AABB]))
		masks[index] = fresh
	for index: int in placements.size():
		points[index] = _points_of(placements[index], masks[index], null)


func snapshot() -> IslandSnapshot:
	var saved: IslandSnapshot = IslandSnapshot.new()
	saved.sun = sun
	saved.placements = placements.duplicate()
	for value: PackedInt32Array in masks:
		saved.masks.append(value.duplicate())
	saved.points = points.duplicate()
	saved.occupancy = _occupancy.duplicate()
	saved.store = _store.duplicate_store()
	return saved


func restore(saved: IslandSnapshot) -> void:
	sun = saved.sun
	placements = saved.placements.duplicate()
	masks = []
	for value: PackedInt32Array in saved.masks:
		masks.append(value.duplicate())
	points = saved.points.duplicate()
	_occupancy = saved.occupancy.duplicate()
	_store = saved.store.duplicate_store()
	_solver = ShadowSolver.new(terrain.heightfield, sun, _store)


## Points of a placement given its masks; extra is a building that is about to stand (it
## counts for landmarks), or null.
func _points_of(placed: Placement, probe_masks: PackedInt32Array, extra: Placement) -> int:
	match placed.kind.rule:
		BuildingKind.Rule.NEIGHBOURS:
			var count: int = 0
			for other: Placement in placements:
				if Scorer.counts_as_neighbour(placed, other):
					count += 1
			if extra != null and extra != placed and Scorer.counts_as_neighbour(placed, extra):
				count += 1
			return Scorer.neighbour_points(placed.kind, count)
		BuildingKind.Rule.HIGH_GROUND:
			return Scorer.height_points(placed.kind, placed.base)
	return Scorer.light_points(placed.kind, probe_masks)


func _index(cell: Vector2i) -> int:
	return cell.y * terrain.heightfield.width + cell.x

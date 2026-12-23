class_name IslandSurvey
extends RefCounted
## Reads a shaped island for the generator: where a landmark would stand best, and whether
## the island is good to play (room to build for a long endless run, a shore for the huts,
## a few real pieces of land instead of scattered rocks, every building fits somewhere).

enum Fault { NONE, SMALL, LARGE, EDGE, SCATTERED, CRAMPED, SHORE, NO_LANDMARK, MISFIT }
## How a landmark likes to stand: on the heights, on flat ground, in a low meadow, or on
## the shore.
enum Ground { HIGH, FLAT, MEADOW, SHORE }

const MIN_LAND: int = 300
const MAX_LAND: int = 560
## Free land a cottage fits on.
const MIN_FREE: int = 230
## Shore cells a fishing hut fits on.
const MIN_SHORE: int = 14
## Pieces of land smaller than this are scraps: together they stay under SCRAP_SHARE of
## all land. Bigger pieces (the main island, a twin, islets) count up to MAX_PIECES.
const SCRAP_CELLS: int = 8
const SCRAP_SHARE: float = 0.04
const MAX_PIECES: int = 4
## The largest piece holds at least this share: twins are two real halves, islets small.
const MAIN_SHARE: float = 0.45
## Cells along the edge of the grid that stay sea.
const BORDER: int = 2
## Landmarks stand at least this far from the edge of the grid.
const LANDMARK_MARGIN: int = 3
const FLAT_SPREAD: float = 0.5
const BEACH: float = 0.3
## Where each landmark of the generator likes to stand.
const GROUNDS: Dictionary[StringName, Ground] = {
	Landmarks.BEACON_CAIRN: Ground.HIGH,
	Landmarks.BELL_ROCK: Ground.HIGH,
	Landmarks.STONE_RING: Ground.FLAT,
	Landmarks.CIDER_MILL: Ground.FLAT,
	Landmarks.GREAT_WILLOW: Ground.MEADOW,
	Landmarks.TIDE_STONE: Ground.SHORE,
	Landmarks.WRECK: Ground.SHORE,
	Landmarks.LANTERN_ARCH: Ground.SHORE,
}


## What is wrong with an island for play, or Fault.NONE.
static func fault(terrain: IslandTerrain) -> Fault:
	var field: Heightfield = terrain.heightfield
	var land: int = 0
	for z: int in field.depth:
		for x: int in field.width:
			var cell: Vector2i = Vector2i(x, z)
			if not field.is_land(cell):
				continue
			land += 1
			var edge: bool = (
				x < BORDER or z < BORDER or x >= field.width - BORDER or z >= field.depth - BORDER
			)
			if edge:
				return Fault.EDGE
	if land < MIN_LAND:
		return Fault.SMALL
	if land > MAX_LAND:
		return Fault.LARGE
	if scattered(field, land):
		return Fault.SCATTERED
	if terrain.landmark() == null:
		return Fault.NO_LANDMARK
	var state: IslandState = IslandState.new(terrain, SunPath.new(48.0, 0.0))
	if count_fits(state, Buildings.by_id(Buildings.COTTAGE)) < MIN_FREE:
		return Fault.CRAMPED
	if count_fits(state, Buildings.by_id(Buildings.FISHING_HUT)) < MIN_SHORE:
		return Fault.SHORE
	for kind: BuildingKind in Buildings.all():
		if not state.fits_anywhere(kind):
			return Fault.MISFIT
	return Fault.NONE


## Cells (top-left, turn 0) where a kind stands.
static func count_fits(state: IslandState, kind: BuildingKind) -> int:
	var field: Heightfield = state.terrain.heightfield
	var count: int = 0
	for z: int in field.depth:
		for x: int in field.width:
			if state.check(kind, Vector2i(x, z), 0) == PlacementPreview.Reason.OK:
				count += 1
	return count


## True when the land falls apart into too many pieces or too much scrap.
static func scattered(field: Heightfield, land: int) -> bool:
	var pieces: Array[int] = land_pieces(field)
	var scrap: int = 0
	var real: int = 0
	var biggest: int = 0
	for piece: int in pieces:
		biggest = maxi(biggest, piece)
		if piece < SCRAP_CELLS:
			scrap += piece
		else:
			real += 1
	return (
		real > MAX_PIECES
		or float(scrap) > float(land) * SCRAP_SHARE
		or float(biggest) < float(land) * MAIN_SHARE
	)


## Sizes of the four-connected pieces of land.
static func land_pieces(field: Heightfield) -> Array[int]:
	var seen: Dictionary[Vector2i, bool] = {}
	var pieces: Array[int] = []
	var sides: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for z: int in field.depth:
		for x: int in field.width:
			var start: Vector2i = Vector2i(x, z)
			if seen.has(start) or not field.is_land(start):
				continue
			seen[start] = true
			var open: Array[Vector2i] = [start]
			var size: int = 0
			while not open.is_empty():
				var here: Vector2i = open.pop_back()
				size += 1
				for side: Vector2i in sides:
					var next: Vector2i = here + side
					if not seen.has(next) and field.is_land(next):
						seen[next] = true
						open.append(next)
			pieces.append(size)
	return pieces


## The best spot for a landmark: (x, z, quarter turns) of its top-left cell, or z = -1
## when it fits nowhere or only inside the taken areas. Spots towards the south (the
## camera's usual side) and a little chance keep the choice from looking machine-made.
static func landmark_spot(
	field: Heightfield, id: StringName, rng: SimRng, taken: Array[Rect2i] = []
) -> Vector3i:
	var size: Vector2i = Landmarks.footprint(id)
	var ground: Ground = GROUNDS.get(id, Ground.FLAT)
	var best: Vector3i = Vector3i(0, -1, 0)
	var best_score: float = -INF
	var middle: Vector2 = Vector2(field.width, field.depth) * 0.5
	for turn: int in 1 if size.x == size.y else 2:
		var turned: Vector2i = Vector2i(size.y, size.x) if turn == 1 else size
		for z: int in range(LANDMARK_MARGIN, field.depth - LANDMARK_MARGIN - turned.y + 1):
			for x: int in range(LANDMARK_MARGIN, field.width - LANDMARK_MARGIN - turned.x + 1):
				var area: Rect2i = Rect2i(Vector2i(x, z), turned)
				if taken.any(func(other: Rect2i) -> bool: return other.intersects(area)):
					continue
				var score: float = spot_score(field, area, ground)
				if score == -INF:
					continue
				score += 0.25 * (float(z) - middle.y) / middle.y + rng.range_float(0.0, 0.3)
				if score > best_score:
					best_score = score
					best = Vector3i(x, z, turn + 2 * rng.range_int(0, 1))
	return best


## How well a footprint suits a kind of ground; -INF when the landmark cannot stand there.
static func spot_score(field: Heightfield, area: Rect2i, ground: Ground) -> float:
	var low: float = INF
	var high: float = -INF
	var total: float = 0.0
	var shore: int = 0
	for dz: int in area.size.y:
		for dx: int in area.size.x:
			var cell: Vector2i = area.position + Vector2i(dx, dz)
			if not field.is_land(cell):
				return -INF
			low = minf(low, field.cell_min(cell))
			high = maxf(high, field.cell_max(cell))
			total += field.cell_mean(cell)
			shore += 1 if field.is_shore(cell) else 0
	var spread: float = high - low
	var mean: float = total / float(area.size.x * area.size.y)
	match ground:
		Ground.HIGH:
			return mean * 2.0 - spread if low > BEACH else -INF
		Ground.FLAT:
			return -spread * 3.0 + mean * 0.3 if spread <= FLAT_SPREAD and low > BEACH else -INF
		Ground.MEADOW:
			if spread > FLAT_SPREAD or low <= BEACH:
				return -INF
			return -absf(mean - 0.75) - spread
		Ground.SHORE:
			return float(shore) - spread * 2.0 if shore > 0 and high < 0.9 else -INF
	return -INF

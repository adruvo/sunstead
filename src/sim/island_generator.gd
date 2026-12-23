class_name IslandGenerator
extends RefCounted
## Shapes a new island from a seed with the recipe system of the campaign islands, so a
## generated island is made of the same parts a designer uses: a coast with headlands,
## coves and bays, ridges, hills, lakes and rivers, groves, pines, rocks and landmarks.
## Each seed picks one of fourteen families of silhouettes (IslandFamilies), a shore
## (wide beaches to steep banks), a dressing (bare, open or wooded) and one or two
## landmarks that suit the ground. IslandSurvey rejects shapes that play badly; the next
## attempt reshapes. Deterministic: the same seed always gives the same island.

enum Family {
	RISE, SPINE, TWIN, TOMBOLO, BAY, SPIT, HEADLANDS, ATOLL, LAKE, RIVER, CLIFF, BOWL, FELL, ISLETS
}
## How thickly an island is wooded.
enum Dressing { BARE, OPEN, WOODED }

## Generated islands get a wider sea around them than the campaign's 30 cells, so their
## silhouettes have room for bays, spits and straits.
const SIZE: Vector2i = Vector2i(36, 36)
const ATTEMPTS: int = 24
## The eight directions an island's main axis can take (directions, not angles: no trig).
const AXES: Array[Vector2] = [
	Vector2(1.0, 0.0),
	Vector2(1.0, 1.0),
	Vector2(0.0, 1.0),
	Vector2(-1.0, 1.0),
	Vector2(1.0, 0.45),
	Vector2(0.45, 1.0),
	Vector2(-1.0, 0.45),
	Vector2(-0.45, 1.0),
]
## Landmarks each family shows best, in order of preference.
const LANDMARKS: Dictionary[Family, Array] = {
	Family.RISE: [Landmarks.GREAT_WILLOW, Landmarks.BEACON_CAIRN, Landmarks.CIDER_MILL],
	Family.SPINE: [Landmarks.BELL_ROCK, Landmarks.BEACON_CAIRN],
	Family.TWIN: [Landmarks.TIDE_STONE, Landmarks.LANTERN_ARCH, Landmarks.GREAT_WILLOW],
	Family.TOMBOLO: [Landmarks.TIDE_STONE, Landmarks.WRECK, Landmarks.BEACON_CAIRN],
	Family.BAY: [Landmarks.LANTERN_ARCH, Landmarks.WRECK, Landmarks.CIDER_MILL],
	Family.SPIT: [Landmarks.WRECK, Landmarks.TIDE_STONE, Landmarks.CIDER_MILL],
	Family.HEADLANDS: [Landmarks.BEACON_CAIRN, Landmarks.BELL_ROCK, Landmarks.STONE_RING],
	Family.ATOLL: [Landmarks.LANTERN_ARCH, Landmarks.TIDE_STONE, Landmarks.WRECK],
	Family.LAKE: [Landmarks.GREAT_WILLOW, Landmarks.STONE_RING, Landmarks.CIDER_MILL],
	Family.RIVER: [Landmarks.CIDER_MILL, Landmarks.GREAT_WILLOW, Landmarks.BEACON_CAIRN],
	Family.CLIFF: [Landmarks.BELL_ROCK, Landmarks.BEACON_CAIRN, Landmarks.STONE_RING],
	Family.BOWL: [Landmarks.STONE_RING, Landmarks.CIDER_MILL, Landmarks.BEACON_CAIRN],
	Family.FELL: [Landmarks.STONE_RING, Landmarks.BEACON_CAIRN, Landmarks.BELL_ROCK],
	Family.ISLETS: [Landmarks.WRECK, Landmarks.GREAT_WILLOW, Landmarks.TIDE_STONE],
}
## How much each family is grown from the size IslandFamilies draws it at (smallest,
## largest): islands differ in size too, and every one still fits inside the sea border.
const SCALES: Dictionary[Family, Vector2] = {
	Family.RISE: Vector2(1.2, 1.32),
	Family.SPINE: Vector2(1.12, 1.18),
	Family.TWIN: Vector2(1.04, 1.1),
	Family.TOMBOLO: Vector2(1.04, 1.1),
	Family.BAY: Vector2(1.08, 1.2),
	Family.SPIT: Vector2(1.05, 1.15),
	Family.HEADLANDS: Vector2(1.12, 1.22),
	Family.ATOLL: Vector2(1.08, 1.15),
	Family.LAKE: Vector2(1.08, 1.2),
	Family.RIVER: Vector2(1.08, 1.2),
	Family.CLIFF: Vector2(1.1, 1.22),
	Family.BOWL: Vector2(1.05, 1.18),
	Family.FELL: Vector2(1.12, 1.25),
	Family.ISLETS: Vector2(1.0, 1.08),
}
## A second landmark some islands carry, picked from these when it suits the ground.
const SECOND_LANDMARKS: Array[StringName] = [
	Landmarks.WRECK, Landmarks.BEACON_CAIRN, Landmarks.STONE_RING, Landmarks.TIDE_STONE
]
## Groves, pine stands and rock groups by dressing: (fewest, most) of each, and the trees
## per grove.
const GROVES: Dictionary[Dressing, Vector2i] = {
	Dressing.BARE: Vector2i(1, 2), Dressing.OPEN: Vector2i(2, 4), Dressing.WOODED: Vector2i(5, 7)
}
const PINES: Dictionary[Dressing, Vector2i] = {
	Dressing.BARE: Vector2i(0, 1), Dressing.OPEN: Vector2i(1, 3), Dressing.WOODED: Vector2i(3, 5)
}
const TREES: Dictionary[Dressing, Vector2i] = {
	Dressing.BARE: Vector2i(2, 5), Dressing.OPEN: Vector2i(3, 8), Dressing.WOODED: Vector2i(6, 11)
}


## The recipe of the island of a seed. Attempts that the survey rejects are reshaped with
## the next attempt's numbers; the last attempt is a plain wooded rise, which always plays.
static func recipe(seed_value: int) -> IslandRecipe:
	for attempt: int in ATTEMPTS:
		var made: IslandRecipe = _attempt(seed_value, attempt, attempt == ATTEMPTS - 1)
		if made != null:
			return made
	push_error("Island generator: no playable shape for seed %d" % seed_value)
	return _attempt(seed_value, 0, true)


## The family of shapes the seed's island belongs to (of its first attempt).
static func family_of(seed_value: int) -> Family:
	var rng: SimRng = _rng(seed_value, 0)
	return rng.pick_index(Family.size()) as Family


static func _rng(seed_value: int, attempt: int) -> SimRng:
	return SimRng.new(SimRng.seed_from_string("island-%d-%d" % [seed_value, attempt]))


static func _attempt(seed_value: int, attempt: int, plain: bool) -> IslandRecipe:
	var recipe: IslandRecipe = draft(seed_value, attempt, plain)
	if recipe == null or IslandSurvey.fault(IslandShape.build(recipe)) != IslandSurvey.Fault.NONE:
		return null
	return recipe


## One attempt's island before the survey; null when no landmark found a spot. The bot
## and the tests read drafts to see why shapes are rejected.
static func draft(seed_value: int, attempt: int, plain: bool) -> IslandRecipe:
	var rng: SimRng = _rng(seed_value, attempt)
	var family: Family = rng.pick_index(Family.size()) as Family
	if plain:
		family = Family.RISE
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.size = SIZE
	recipe.seed_value = posmod(rng.next_int(), 99991) + 1
	var jitter: Vector2 = Vector2(rng.range_float(-0.6, 0.6), rng.range_float(-0.6, 0.6))
	recipe.centre = Vector2(SIZE) * 0.5 + jitter
	recipe.wobble = rng.range_float(0.22, 0.36)
	recipe.base_height = rng.range_float(0.5, 0.7)
	recipe.noise_height = rng.range_float(0.16, 0.3)
	recipe.shore = rng.range_float(0.12, 0.3)
	var axis: Vector2 = AXES[rng.pick_index(AXES.size())].normalized()
	if rng.chance(0.5):
		axis = -axis
	var middle: Vector2 = recipe.centre
	IslandFamilies.shape(recipe, family, axis, rng)
	recipe.scale_about(middle, rng.range_float(SCALES[family].x, SCALES[family].y))
	if not plain:
		_coves(recipe, rng)
		if rng.chance(0.45):
			_headland(recipe, rng)
	var bare: IslandTerrain = IslandShape.build(recipe)
	if not _add_landmark(recipe, bare.heightfield, LANDMARKS[family], rng):
		return null
	if not plain and rng.chance(0.45):
		_add_landmark(recipe, bare.heightfield, SECOND_LANDMARKS, rng)
	var dressing: Dressing = rng.pick_index(Dressing.size()) as Dressing
	_dress(recipe, bare.heightfield, dressing, rng)
	return recipe


## One to three small coves bitten out of the coast, so no two outlines match.
static func _coves(recipe: IslandRecipe, rng: SimRng) -> void:
	for index: int in rng.range_int(0, 3):
		var out: Vector2 = AXES[rng.pick_index(AXES.size())].normalized()
		if rng.chance(0.5):
			out = -out
		var reach: float = maxf(recipe.radius, 6.0) * rng.range_float(1.0, 1.15)
		recipe.add_bite(recipe.centre + out * reach, rng.range_float(1.6, 2.8))


## A small headland pushed out of the coast somewhere, so no two outlines match.
static func _headland(recipe: IslandRecipe, rng: SimRng) -> void:
	var out: Vector2 = AXES[rng.pick_index(AXES.size())].normalized()
	if rng.chance(0.5):
		out = -out
	var at: Vector2 = recipe.centre + out * maxf(recipe.radius, 6.0) * rng.range_float(0.75, 0.95)
	var radii: Vector2 = Vector2(rng.range_float(3.0, 4.6), rng.range_float(2.0, 3.0))
	recipe.add_land(at, radii, out, rng.range_float(0.6, 1.0))


## Groves, pines and rocks on the land the shape made: groves on the gentle middle ground,
## pines on the heights, rocks on the steep and on the shore.
static func _dress(
	recipe: IslandRecipe, field: Heightfield, dressing: Dressing, rng: SimRng
) -> void:
	var meadow: Array[Vector2i] = []
	var heights: Array[Vector2i] = []
	var rough: Array[Vector2i] = []
	for z: int in range(3, field.depth - 3):
		for x: int in range(3, field.width - 3):
			var cell: Vector2i = Vector2i(x, z)
			if not field.is_land(cell):
				continue
			var low: float = field.cell_min(cell)
			var step: float = field.cell_max(cell) - low
			if step > 0.45 or (low < 0.32 and field.is_shore(cell)):
				rough.append(cell)
			elif low > 1.05:
				heights.append(cell)
			elif low > 0.35:
				meadow.append(cell)
	if heights.is_empty():
		heights = meadow
	var trees: Vector2i = TREES[dressing]
	for index: int in rng.range_int(GROVES[dressing].x, GROVES[dressing].y):
		var at: Vector2 = _pick(meadow, rng)
		if at.x >= 0.0:
			recipe.add_grove(at, rng.range_float(1.6, 2.8), rng.range_int(trees.x, trees.y))
	for index: int in rng.range_int(PINES[dressing].x, PINES[dressing].y):
		var at: Vector2 = _pick(heights, rng)
		if at.x >= 0.0:
			recipe.add_pines(at, rng.range_float(1.6, 2.6), rng.range_int(trees.x, trees.y))
	for index: int in rng.range_int(1, 4):
		var at: Vector2 = _pick(rough, rng)
		if at.x >= 0.0:
			recipe.add_rocks(at, rng.range_float(1.2, 1.8), rng.range_int(2, 3))


## The middle of a random cell of the list, (-1, -1) when it is empty.
static func _pick(cells: Array[Vector2i], rng: SimRng) -> Vector2:
	if cells.is_empty():
		return Vector2(-1.0, -1.0)
	var cell: Vector2i = cells[rng.pick_index(cells.size())]
	return Vector2(cell) + Vector2(0.5, 0.5)


## Puts the first landmark of the list that finds a spot clear of the landmarks already
## placed. False when none does.
static func _add_landmark(
	recipe: IslandRecipe, field: Heightfield, choices: Array, rng: SimRng
) -> bool:
	var order: Array = choices.duplicate()
	if rng.chance(0.35):
		order.push_back(order.pop_front())
	var taken: Array[Rect2i] = []
	for index: int in recipe.landmark_ids.size():
		var size: Vector2i = Landmarks.footprint(recipe.landmark_ids[index])
		if recipe.landmark_turns[index] % 2 == 1:
			size = Vector2i(size.y, size.x)
		taken.append(Rect2i(recipe.landmark_cells[index], size).grow(3))
	for choice: Variant in order:
		var id: StringName = choice
		if id in recipe.landmark_ids:
			continue
		var spot: Vector3i = IslandSurvey.landmark_spot(field, id, rng, taken)
		if spot.y >= 0:
			recipe.add_landmark(id, Vector2i(spot.x, spot.y), spot.z)
			return true
	return false


## The camera heading (0 to 3) that faces a recipe's landmark, from the island's middle.
static func heading_for(recipe: IslandRecipe) -> int:
	if recipe.landmark_cells.is_empty():
		return 0
	var toward: Vector2 = Vector2(recipe.landmark_cells[0]) + Vector2.ONE - recipe.centre
	var best: int = 0
	var best_dot: float = -INF
	# Camera offsets of the four headings (CameraRig: yaw 28 degrees + a quarter turn each).
	var sides: Array[Vector2] = [
		Vector2(0.47, 0.88), Vector2(0.88, -0.47), Vector2(-0.47, -0.88), Vector2(-0.88, 0.47)
	]
	for heading: int in sides.size():
		var facing: float = toward.dot(sides[heading])
		# The north side looks into the sun: it must be clearly better to be chosen.
		if heading == 2:
			facing -= 2.5
		if facing > best_dot:
			best_dot = facing
			best = heading
	return best

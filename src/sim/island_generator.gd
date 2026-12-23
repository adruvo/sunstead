class_name IslandGenerator
extends RefCounted
## Shapes a new island from a seed with the recipe system of the campaign islands, so a
## generated island is made of the same parts a designer uses: a coast with headlands,
## ridges, hills and hollows, groves, pines, rocks and one landmark. Each seed picks a
## family of shapes the campaign taught (a wooded rise, a spine, twin isles, a bay, a
## peninsula, a bowl under a ridge, a lake island, a tall fell) and varies it.
## IslandSurvey rejects shapes that play badly; the next attempt reshapes. Deterministic:
## the same seed always gives the same island.

enum Family { RISE, SPINE, TWIN, BAY, PENINSULA, BOWL, LAKE, FELL }

const SIZE: Vector2i = Vector2i(30, 30)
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
	Family.BAY: [Landmarks.LANTERN_ARCH, Landmarks.TIDE_STONE, Landmarks.CIDER_MILL],
	Family.PENINSULA: [Landmarks.CIDER_MILL, Landmarks.TIDE_STONE, Landmarks.BEACON_CAIRN],
	Family.BOWL: [Landmarks.STONE_RING, Landmarks.CIDER_MILL, Landmarks.BEACON_CAIRN],
	Family.LAKE: [Landmarks.GREAT_WILLOW, Landmarks.STONE_RING, Landmarks.LANTERN_ARCH],
	Family.FELL: [Landmarks.STONE_RING, Landmarks.BEACON_CAIRN, Landmarks.BELL_ROCK],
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
	var rng: SimRng = _rng(seed_value, attempt)
	var family: Family = rng.pick_index(Family.size()) as Family
	if plain:
		family = Family.RISE
	var recipe: IslandRecipe = IslandRecipe.new()
	recipe.size = SIZE
	recipe.seed_value = posmod(rng.next_int(), 99991) + 1
	recipe.centre = (
		Vector2(15.0, 15.0) + Vector2(rng.range_float(-0.8, 0.8), rng.range_float(-0.8, 0.8))
	)
	recipe.wobble = rng.range_float(0.26, 0.42)
	recipe.base_height = rng.range_float(0.5, 0.68)
	recipe.noise_height = rng.range_float(0.16, 0.28)
	var axis: Vector2 = AXES[rng.pick_index(AXES.size())].normalized()
	if rng.chance(0.5):
		axis = -axis
	IslandFamilies.shape(recipe, family, axis, rng)
	if not plain and rng.chance(0.6):
		_headland(recipe, rng)
	var bare: IslandTerrain = IslandShape.build(recipe)
	_dress(recipe, bare.heightfield, rng)
	if not _add_landmark(recipe, bare.heightfield, family, rng):
		return null
	var terrain: IslandTerrain = IslandShape.build(recipe)
	if IslandSurvey.fault(terrain) != IslandSurvey.Fault.NONE:
		return null
	return recipe


## A small headland pushed out of the coast somewhere, so no two outlines match.
static func _headland(recipe: IslandRecipe, rng: SimRng) -> void:
	var out: Vector2 = AXES[rng.pick_index(AXES.size())].normalized()
	if rng.chance(0.5):
		out = -out
	var at: Vector2 = recipe.centre + out * recipe.radius * rng.range_float(0.75, 0.95)
	var radii: Vector2 = Vector2(rng.range_float(3.0, 4.6), rng.range_float(2.0, 3.0))
	recipe.add_land(at, radii, out, rng.range_float(0.6, 1.0))


## Groves, pines and rocks on the land the shape made: groves on the gentle middle ground,
## pines on the heights, rocks on the steep and on the shore.
static func _dress(recipe: IslandRecipe, field: Heightfield, rng: SimRng) -> void:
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
	for index: int in rng.range_int(2, 4):
		var at: Vector2 = _pick(meadow, rng)
		if at.x >= 0.0:
			recipe.add_grove(at, rng.range_float(1.6, 2.6), rng.range_int(3, 8))
	for index: int in rng.range_int(1, 3):
		var at: Vector2 = _pick(heights, rng)
		if at.x >= 0.0:
			recipe.add_pines(at, rng.range_float(1.6, 2.4), rng.range_int(3, 7))
	for index: int in rng.range_int(1, 3):
		var at: Vector2 = _pick(rough, rng)
		if at.x >= 0.0:
			recipe.add_rocks(at, rng.range_float(1.2, 1.8), rng.range_int(2, 3))


## The middle of a random cell of the list, (-1, -1) when it is empty.
static func _pick(cells: Array[Vector2i], rng: SimRng) -> Vector2:
	if cells.is_empty():
		return Vector2(-1.0, -1.0)
	var cell: Vector2i = cells[rng.pick_index(cells.size())]
	return Vector2(cell) + Vector2(0.5, 0.5)


## Puts the first landmark of the family's list that finds a spot. False when none does.
static func _add_landmark(
	recipe: IslandRecipe, field: Heightfield, family: Family, rng: SimRng
) -> bool:
	var choices: Array = LANDMARKS[family].duplicate()
	if rng.chance(0.35):
		choices.push_back(choices.pop_front())
	for choice: Variant in choices:
		var id: StringName = choice
		var spot: Vector3i = IslandSurvey.landmark_spot(field, id, rng)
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

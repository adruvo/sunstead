class_name IslandNature
extends Node3D
## The island's trees and rocks (scored features, with shadows) and the boulders along the
## waterline (view only: on sea cells, low, without shadows, so nothing unscored shades
## the land). Both drawn instanced, one draw call per model.

const BOULDER_CHANCE: float = 0.5
const COAST_LOW: float = -0.5

## A landmark model with a twin named <model>_winter wears the twin in winter (the bare
## great willow).
const WINTER_SUFFIX: String = "_winter"

var _features: InstancedSet
var _boulders: InstancedSet
var _terrain: IslandTerrain
var _library: ModelLibrary
var _winter: bool = false


func build(terrain: IslandTerrain, library: ModelLibrary, nature_seed: int) -> void:
	_terrain = terrain
	_library = library
	_features = InstancedSet.new()
	_features.name = "Features"
	_features.setup(library, true)
	add_child(_features)
	_place_features()
	_boulders = InstancedSet.new()
	_boulders.name = "Boulders"
	_boulders.setup(library, false)
	add_child(_boulders)
	_place_boulders(terrain.heightfield, nature_seed)
	_boulders.commit()


## Swaps the landmarks that have a winter twin when the year turns into or out of winter.
func set_season(season: Seasons.Season) -> void:
	var winter: bool = season == Seasons.Season.WINTER
	if winter == _winter:
		return
	_winter = winter
	_place_features()


## The model a landmark wears now.
func landmark_model(id: StringName) -> String:
	var model_name: String = Landmarks.model_name(id)
	if _winter and _library.has_model(model_name + WINTER_SUFFIX):
		return model_name + WINTER_SUFFIX
	return model_name


func _place_features() -> void:
	_features.clear()
	for feature: IslandFeature in _terrain.features:
		var model_name: String = ModelLibrary.feature_name(
			feature.kind, feature.cell.x * 3 + feature.cell.y
		)
		if feature.kind == IslandFeature.Kind.LANDMARK:
			model_name = landmark_model(feature.landmark)
		var basis: Basis = Basis(Vector3.UP, feature.turn * TAU).scaled(Vector3.ONE * feature.scale)
		_features.add(model_name, Transform3D(basis, feature.position))
	_features.commit()


func boulder_count() -> int:
	return _boulders.count()


func _place_boulders(field: Heightfield, nature_seed: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = nature_seed * 31 + 5
	var clumps: FastNoiseLite = FastNoiseLite.new()
	clumps.seed = nature_seed
	clumps.frequency = 0.16
	for z: int in field.depth:
		for x: int in field.width:
			var cell: Vector2i = Vector2i(x, z)
			if (
				field.is_land(cell)
				or field.cell_mean(cell) < COAST_LOW
				or not _by_land(field, cell)
			):
				continue
			var chance: float = BOULDER_CHANCE * smoothstep(0.05, 0.45, clumps.get_noise_2d(x, z))
			if rng.randf() >= chance:
				continue
			var spot: Vector2 = Vector2(
				x + rng.randf_range(0.2, 0.8), z + rng.randf_range(0.2, 0.8)
			)
			var size: float = rng.randf_range(0.4, 0.95)
			var ground: float = field.height_at(spot.x, spot.y) - 0.1 * size
			var basis: Basis = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
			var model_name: String = "boulder_%d" % rng.randi_range(0, ModelLibrary.VARIANTS - 1)
			_boulders.add(model_name, Transform3D(basis, Vector3(spot.x, ground, spot.y)))


static func _by_land(field: Heightfield, cell: Vector2i) -> bool:
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if field.is_land(cell + step):
			return true
	return false

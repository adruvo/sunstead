class_name IslandWorld
extends Node3D
## Everything you see of an island: sky and sun, sea, ground, trees, dressing, the placed
## buildings and the life around them (yards, paths, smoke, walkers, birds, a boat). Reads
## a RunState, never changes it.

signal building_risen(view: BuildingView)

## How far past the last land cell the framing reaches (beach foam and surf).
const COAST_FOAM: float = 0.8
## Land higher than this adds its peak to the framing, with room above it for a landmark.
const PEAK_SHOWN: float = 1.5
const PEAK_HEADROOM: float = 1.6
## Room kept around a landmark when the island is framed, world units.
const LANDMARK_ROOM: float = 0.6

var library: ModelLibrary
var sky: SkyRig
var terrain_view: TerrainView
var water: WaterView
var run: RunState
var hour: float = 15.0
var village: VillageGround
var nature: IslandNature
var _buildings: Node3D
var _views: Array[BuildingView] = []
var _dressing: GroundDressing
var _yards: YardProps
var _life: Node3D
var _smoke: ChimneySmoke
var _birds: Birds
var _walkers: Walkers
var _boat: SailingBoat
var _path: SunPath
var _season: int = -1
var _ice: IceView
var _snowfall: Snowfall


func setup(island_run: RunState) -> void:
	run = island_run
	library = ModelLibrary.new()
	sky = SkyRig.new()
	sky.name = "Sky"
	add_child(sky)
	var terrain: IslandTerrain = run.state.terrain
	var field: Heightfield = terrain.heightfield
	var coast: Vector3 = coast_circle()
	terrain_view = TerrainView.new()
	terrain_view.name = "Terrain"
	add_child(terrain_view)
	terrain_view.build(terrain, run.island.recipe)
	water = WaterView.new()
	add_child(water)
	water.build(Vector2(field.width, field.depth) * 0.5)
	nature = IslandNature.new()
	nature.name = "Nature"
	add_child(nature)
	nature.build(terrain, library, run.island.recipe.seed_value)
	_dressing = GroundDressing.new()
	_dressing.name = "Dressing"
	add_child(_dressing)
	village = VillageGround.new()
	add_child(village.make_viewport(Vector2i(field.width, field.depth)))
	terrain_view.show_village(village.viewport.get_texture(), village.area_size())
	_yards = YardProps.new()
	_yards.name = "Yards"
	_yards.setup(library, true)
	add_child(_yards)
	_buildings = Node3D.new()
	_buildings.name = "Buildings"
	add_child(_buildings)
	_add_life(coast)
	set_season(run.season())
	sync_buildings(false)
	set_sun_path(run.state.sun)
	Events.setting_changed.connect(_on_setting_changed)
	_on_setting_changed(&"")


## Dresses the island for a season: meadow, crowns and snow, light, grass and flowers, the
## frozen lake and the falling snow. Endless runs call it again when the season turns.
func set_season(season: Seasons.Season) -> void:
	if season == _season:
		return
	_season = season
	var look: Dictionary = Seasons.look(season)
	terrain_view.set_season(look)
	nature.set_season(season)
	sky.set_season(look)
	Materials.set_season(look)
	set_hour(hour)
	var grass: float = look["grass"]
	var flowers: float = look["flowers"]
	_dressing.dress(
		run.state.terrain, library, run.island.recipe.seed_value, grass, minf(flowers, 1.0)
	)
	var snow: float = look["snow"]
	var field: Heightfield = run.state.terrain.heightfield
	if snow > 0.0 and _ice == null:
		_ice = IceView.new()
		if _ice.build(field):
			add_child(_ice)
		else:
			_ice.free()
			_ice = null
	elif snow <= 0.0 and _ice != null:
		_ice.queue_free()
		_ice = null
	if snow > 0.0 and _snowfall == null:
		_snowfall = Snowfall.new()
		_snowfall.setup(coast_circle())
		_life.add_child(_snowfall)
	elif snow <= 0.0 and _snowfall != null:
		_snowfall.queue_free()
		_snowfall = null


func season() -> Seasons.Season:
	return _season as Seasons.Season


func _exit_tree() -> void:
	if library:
		library.release()


func _process(delta: float) -> void:
	if Juice.reduced_motion:
		return
	for view: BuildingView in _views:
		view.turn_sails(delta)


func centre() -> Vector3:
	var field: Heightfield = run.state.terrain.heightfield
	return Vector3(field.width * 0.5, 0.6, field.depth * 0.5)


## (centre x, centre z, radius) of a circle around the coast, from the island's recipe.
func coast_circle() -> Vector3:
	return run.island.recipe.bounding_circle()


## The points the camera keeps in view: the coast outline, every corner of the landmarks
## (sea stacks stand off the coast; their foot in the sea must show as well as their top)
## and, above the highest land, room for what stands there (a fell with a stone ring must
## not leave the screen).
func frame_points() -> PackedVector3Array:
	var field: Heightfield = run.state.terrain.heightfield
	var points: PackedVector3Array = outline_of(field)
	points.append_array(landmark_points())
	var peak: Vector3 = Vector3(0.0, -INF, 0.0)
	for z: int in field.depth:
		for x: int in field.width:
			var cell: Vector2i = Vector2i(x, z)
			if field.is_land(cell) and field.cell_max(cell) > peak.y:
				peak = Vector3(x + 0.5, field.cell_max(cell), z + 0.5)
	if peak.y > PEAK_SHOWN:
		points.append(peak + Vector3.UP * PEAK_HEADROOM)
	return points


## Every corner of the landmarks' boxes with some room around them, at least at sea level.
func landmark_points() -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	for feature: IslandFeature in run.state.terrain.features:
		if feature.kind == IslandFeature.Kind.LANDMARK:
			for part: AABB in feature.boxes:
				var padded: AABB = part.grow(LANDMARK_ROOM)
				for corner: int in 8:
					points.append(padded.get_endpoint(corner).max(Vector3.ZERO))
	return points


## Convex hull of the land cells, pushed out past the foam, at sea level.
static func outline_of(field: Heightfield) -> PackedVector3Array:
	var corners: PackedVector2Array = PackedVector2Array()
	for z: int in field.depth:
		for x: int in field.width:
			if field.is_land(Vector2i(x, z)):
				(
					corners
					. append_array(
						[
							Vector2(x, z),
							Vector2(x + 1, z),
							Vector2(x, z + 1),
							Vector2(x + 1, z + 1),
						]
					)
				)
	var hull: PackedVector2Array = Geometry2D.convex_hull(corners)
	var middle: Vector2 = Vector2.ZERO
	for point: Vector2 in hull:
		middle += point
	middle /= maxf(float(hull.size()), 1.0)
	var result: PackedVector3Array = PackedVector3Array()
	for point: Vector2 in hull:
		var pushed: Vector2 = point + (point - middle).normalized() * COAST_FOAM
		result.append(Vector3(pushed.x, 0.0, pushed.y))
	return result


func set_sun_path(path: SunPath) -> void:
	_path = path
	set_hour(hour)


func sun_path() -> SunPath:
	return _path


func set_hour(value: float) -> void:
	hour = value
	if _path == null:
		return
	sky.set_sun(_path, hour)
	var elevation: float = rad_to_deg(asin(clampf(_path.direction_at_hour(hour).y, -1.0, 1.0)))
	Materials.set_window_glow(clampf(remap(elevation, 9.0, 1.0, 0.0, 1.0), 0.0, 1.0))


func view_at(index: int) -> BuildingView:
	return _views[index] if index >= 0 and index < _views.size() else null


func view_count() -> int:
	return _views.size()


## Makes the building views match the placements: new ones rise (when animate), removed
## ones sink. The village around them (paths, yards, props, smoke) follows. Returns the
## views that were added.
func sync_buildings(animate: bool) -> Array[BuildingView]:
	var placements: Array[Placement] = run.state.placements
	while _views.size() > placements.size():
		var gone: BuildingView = _views.pop_back()
		if animate:
			gone.sink()
		else:
			gone.queue_free()
	for index: int in _views.size():
		if _views[index].placement != placements[index]:
			_views[index].queue_free()
			_views[index] = _make_view(placements[index])
	var added: Array[BuildingView] = []
	for index: int in range(_views.size(), placements.size()):
		var view: BuildingView = _make_view(placements[index])
		_views.append(view)
		added.append(view)
		if animate:
			view.rise(Juice.reduced_motion)
			_puff(view.placement)
			building_risen.emit(view)
	_refresh_village()
	return added


func _refresh_village() -> void:
	var state: IslandState = run.state
	village.paint(state)
	_dressing.refresh(state, village.paths)
	_yards.rebuild(state)
	_smoke.rebuild(state)
	_walkers.set_paths(village.paths)
	_birds.centre = _bird_centre(state)


func _make_view(placed: Placement) -> BuildingView:
	var view: BuildingView = BuildingView.new()
	view.setup(placed, library, run.state.terrain.heightfield)
	_buildings.add_child(view)
	return view


func _puff(placed: Placement) -> void:
	if Juice.reduced_motion:
		return
	var centre_2d: Vector2 = placed.centre()
	var at: Vector3 = Vector3(centre_2d.x, placed.base + 0.03, centre_2d.y)
	add_child(DustPuff.create(at, Vector2(placed.kind.turned_size(placed.rotation))))


func _add_life(coast: Vector3) -> void:
	_life = Node3D.new()
	_life.name = "Life"
	add_child(_life)
	_smoke = ChimneySmoke.new()
	_life.add_child(_smoke)
	_birds = Birds.new()
	_life.add_child(_birds)
	_walkers = Walkers.new()
	_walkers.setup(library, run.state.terrain.heightfield)
	_life.add_child(_walkers)
	_boat = SailingBoat.new()
	_boat.setup(library, coast)
	add_child(_boat)


## Birds circle the tallest landmark, or the island's middle when there is none.
func _bird_centre(state: IslandState) -> Vector3:
	var highest: float = -1.0
	var result: Vector3 = Vector3(coast_circle().x, 0.0, coast_circle().y)
	for placed: Placement in state.placements:
		var top: float = placed.bounds().end.y
		if top > highest and top - placed.base > 2.5:
			highest = top
			var middle: Vector2 = placed.centre()
			result = Vector3(middle.x, 0.0, middle.y)
	return result


func _on_setting_changed(_key: StringName) -> void:
	sky.apply_settings(Settings.data)
	water.set_motion(0.0 if Juice.reduced_motion else 1.0)
	var lively: bool = (
		not Juice.reduced_motion and Settings.data.quality != SettingsData.Quality.LOW
	)
	_life.visible = lively
	_life.process_mode = Node.PROCESS_MODE_INHERIT if lively else Node.PROCESS_MODE_DISABLED
	_boat.process_mode = (
		Node.PROCESS_MODE_DISABLED if Juice.reduced_motion else Node.PROCESS_MODE_INHERIT
	)

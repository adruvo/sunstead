class_name IslandWorld
extends Node3D
## Everything you see of an island: sky and sun, sea, ground, trees, dressing and the
## placed buildings. Reads a RunState, never changes it.

signal building_risen(view: BuildingView)

var library: ModelLibrary
var sky: SkyRig
var terrain_view: TerrainView
var water: WaterView
var run: RunState
var hour: float = 15.0
var _buildings: Node3D
var _views: Array[BuildingView] = []
var _dressing: GroundDressing
var _path: SunPath


func setup(island_run: RunState) -> void:
	run = island_run
	library = ModelLibrary.new()
	sky = SkyRig.new()
	sky.name = "Sky"
	add_child(sky)
	var field: Heightfield = run.state.terrain.heightfield
	terrain_view = TerrainView.new()
	terrain_view.name = "Terrain"
	add_child(terrain_view)
	terrain_view.build(field)
	water = WaterView.new()
	add_child(water)
	water.build(Vector2(field.width, field.depth) * 0.5)
	_add_features(run.state.terrain)
	_dressing = GroundDressing.new()
	_dressing.name = "Dressing"
	add_child(_dressing)
	_dressing.build(run.state.terrain, library, run.island.recipe.seed_value)
	_buildings = Node3D.new()
	_buildings.name = "Buildings"
	add_child(_buildings)
	sync_buildings(false)
	set_sun_path(run.state.sun)
	Events.setting_changed.connect(_on_setting_changed)
	_on_setting_changed(&"")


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


func set_sun_path(path: SunPath) -> void:
	_path = path
	set_hour(hour)


func sun_path() -> SunPath:
	return _path


func set_hour(value: float) -> void:
	hour = value
	sky.set_sun(_path, hour)
	var elevation: float = rad_to_deg(asin(clampf(_path.direction_at_hour(hour).y, -1.0, 1.0)))
	library.materials.set_window_glow(clampf(remap(elevation, 9.0, 1.0, 0.0, 1.0), 0.0, 1.0))


func view_at(index: int) -> BuildingView:
	return _views[index] if index >= 0 and index < _views.size() else null


func view_count() -> int:
	return _views.size()


## Makes the building views match the placements: new ones rise (when animate), removed
## ones sink. Returns the views that were added.
func sync_buildings(animate: bool) -> Array[BuildingView]:
	var placements: Array[Placement] = run.state.placements
	while _views.size() > placements.size():
		var gone: BuildingView = _views.pop_back()
		_dressing.set_cells_free(gone.placement.cells, true)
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
	return added


func _make_view(placed: Placement) -> BuildingView:
	var view: BuildingView = BuildingView.new()
	view.setup(placed, library, run.state.terrain.heightfield)
	_buildings.add_child(view)
	_dressing.set_cells_free(placed.cells, false)
	return view


func _puff(placed: Placement) -> void:
	if Juice.reduced_motion:
		return
	var centre_2d: Vector2 = placed.centre()
	var at: Vector3 = Vector3(centre_2d.x, placed.base + 0.03, centre_2d.y)
	add_child(DustPuff.create(at, Vector2(placed.kind.turned_size(placed.rotation))))


func _add_features(terrain: IslandTerrain) -> void:
	var holder: Node3D = Node3D.new()
	holder.name = "Features"
	add_child(holder)
	for feature: IslandFeature in terrain.features:
		var model: Node3D = library.feature(feature.kind, feature.cell.x * 3 + feature.cell.y)
		model.position = feature.position
		model.rotation.y = feature.turn * TAU
		model.scale = Vector3.ONE * feature.scale
		holder.add_child(model)


func _on_setting_changed(_key: StringName) -> void:
	sky.apply_settings(Settings.data)
	water.set_motion(0.0 if Juice.reduced_motion else 1.0)

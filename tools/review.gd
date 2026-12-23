extends Node
## Look review of the busiest island: the menu's showcase village opened as a run, shot
## from fixed views at fixed hours (overview, evening, a preview on grass and on sand, a
## close-up), then every campaign landmark on its own island at play zoom and close up, and
## the great willow in all four seasons. The same moments every time, so before and after
## a visual change can be laid side by side.
## Run: tools\review.cmd [label] [WxH]   Shots in out/review/<label>/.

const SAVE_PATH: String = "user://review_save.json"
const SETTINGS_PATH: String = "user://review_settings.cfg"
const VILLAGE: Vector2 = Vector2(13.0, 22.0)
const GRASS_SPOT: Vector2 = Vector2(15.0, 18.0)
const SAND_SPOT: Vector2 = Vector2(25.0, 15.0)
const EAST_COAST: Vector2 = Vector2(23.0, 13.0)
const PREFERRED: Array[StringName] = [&"watchtower", &"windmill", &"chapel", &"cottage"]
## Camera zoom of the landmark shots: as seen while playing, and close.
const PLAY_ZOOM: float = 0.3
const CLOSE_ZOOM: float = 0.1

## Folder name under out/review, from --review=NAME.
var argument: String = "current"

var _folder: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_folder = "res://out/review/%s" % argument
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_folder))
	for path: String in [SAVE_PATH, SETTINGS_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_language("en")
	Save.use_path(SAVE_PATH)
	Platform.use_storage("user://review_platform.json")
	var actions: Array[Dictionary] = []
	for entry: Dictionary in Showcase.ACTIONS:
		actions.append(entry)
	Progress.set_run(Save.data, Islands.EMBERHOLLOW, Showcase.SEED, actions)
	IslandScene.resume_requested = true
	SceneRouter.go_to_game()
	var island: IslandScene = await _island()
	if island == null:
		get_tree().quit(1)
		return
	if island.mode == IslandScene.Mode.PICK:
		island.hud.packs.card(0).pressed.emit()
	await _wait(1.5)
	await _shot("overview")
	island.clock.set_hour(island.clock.path.sunset_hour() - 0.6)
	await _wait(0.4)
	await _shot("overview_evening")
	island.clock.set_hour(15.0)
	_pick_building(island)
	var field: Heightfield = island.run().state.terrain.heightfield
	await _point_at(island, _best_cell(island, field, false))
	await _shot("preview_grass")
	await _point_at(island, _best_cell(island, field, true))
	await _shot("preview_sand")
	island.presenter.clear()
	island.camera.set_focus(Vector3(VILLAGE.x, 0.6, VILLAGE.y), true)
	island.camera.zoom = 0.12
	island.camera.snap()
	await _mouse_away()
	await _wait(0.6)
	await _shot("close")
	island.camera.set_focus(Vector3(EAST_COAST.x, 0.6, EAST_COAST.y), true)
	island.camera.snap()
	await _wait(0.4)
	await _shot("close_east")
	for id: StringName in Islands.CAMPAIGN:
		if not await _landmark_shots(id):
			get_tree().quit(1)
			return
	print("REVIEW OK: %s" % ProjectSettings.globalize_path(_folder))
	get_tree().quit(0)


## Opens a fresh run of a campaign island and shoots its landmark; the great willow also
## in every season. False when the island did not open.
func _landmark_shots(id: StringName) -> bool:
	var recipe: IslandRecipe = Islands.by_id(id).recipe
	if recipe.landmark_ids.is_empty():
		return true
	var previous: int = get_tree().current_scene.get_instance_id()
	Progress.set_run(Save.data, String(id), 11, [])
	IslandScene.resume_requested = true
	SceneRouter.go_to_game()
	var island: IslandScene = await _island(previous)
	if island == null:
		return false
	island.hud.visible = false
	var cell: Vector2i = recipe.landmark_cells[0]
	var field: Heightfield = island.run().state.terrain.heightfield
	var focus: Vector3 = Vector3(
		cell.x + 1.0, field.height_at(cell.x + 1.0, cell.y + 1.0), cell.y + 1.0
	)
	var seasons: Array[Seasons.Season] = [island.run().season()]
	if recipe.landmark_ids[0] == Landmarks.GREAT_WILLOW:
		seasons = [
			Seasons.Season.SPRING,
			Seasons.Season.SUMMER,
			Seasons.Season.AUTUMN,
			Seasons.Season.WINTER
		]
	for season: Seasons.Season in seasons:
		island.world.set_season(season)
		island.clock.set_season(Seasons.look(season))
		island.clock.set_hour(15.0)
		var season_name: String = Seasons.Season.keys()[season]
		var label: String = "landmark_%s_%s" % [recipe.landmark_ids[0], season_name.to_lower()]
		for zoom: float in [PLAY_ZOOM, CLOSE_ZOOM]:
			island.camera.set_focus(focus, true)
			island.camera.zoom = zoom
			island.camera.snap()
			await _wait(0.5)
			await _shot("%s_%s" % [label, "play" if zoom == PLAY_ZOOM else "close"])
	return true


func _pick_building(island: IslandScene) -> void:
	for id: StringName in PREFERRED:
		if island.run().count_in_hand(id) > 0:
			island.hud.card_chosen.emit(id)
			return


## A valid spot on sand or on grass: on grass the one that changes the most neighbours
## (so the rings show), on sand the one nearest SAND_SPOT.
func _best_cell(island: IslandScene, field: Heightfield, sand: bool) -> Vector2i:
	var best: Vector2i = Vector2i(15, 15)
	var best_score: float = -INF
	for z: int in field.depth:
		for x: int in field.width:
			var cell: Vector2i = Vector2i(x, z)
			if not field.is_land(cell) or (field.cell_max(cell) < 0.3) != sand:
				continue
			var target: Vector2 = SAND_SPOT if sand else GRASS_SPOT
			var score: float = -Vector2(cell).distance_to(target)
			if score < -6.0:
				continue
			island.cursor.cell = cell
			island.cursor.refresh(island.run())
			var preview: PlacementPreview = island.cursor.preview
			if preview == null or not preview.valid:
				continue
			if not sand:
				score += 4.0 * preview.changes.size()
			if score > best_score:
				best = cell
				best_score = score
	return best


func _point_at(island: IslandScene, cell: Vector2i) -> void:
	var field: Heightfield = island.run().state.terrain.heightfield
	var centre: Vector3 = Vector3(
		cell.x + 0.5, field.height_at(cell.x + 0.5, cell.y + 0.5), cell.y + 0.5
	)
	island.cursor.cell = Vector2i(-1, -1)
	island.controls.pointer_moved.emit(island.camera.camera.unproject_position(centre))
	await _wait(0.5)


func _mouse_away() -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = Vector2(2.0, 2.0)
	event.global_position = event.position
	Input.parse_input_event(event)
	await _wait(0.1)


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_tree().root.get_viewport().get_texture().get_image()
	var size: Vector2i = image.get_size()
	var file: String = "%s/%dx%d_%s.png" % [_folder, size.x, size.y, label]
	var error: Error = image.save_png(ProjectSettings.globalize_path(file))
	if error != OK:
		printerr("REVIEW: cannot save %s (%s)" % [file, error_string(error)])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


## The island scene once it has opened and replaced the scene with the id previous.
func _island(previous: int = 0) -> IslandScene:
	for attempt: int in 80:
		await _wait(0.1)
		var scene: IslandScene = get_tree().current_scene as IslandScene
		if (
			scene != null
			and scene.get_instance_id() != previous
			and scene.mode != IslandScene.Mode.LOADING
		):
			return scene
	printerr("REVIEW: the island did not open")
	return null

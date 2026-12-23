extends Node
## Plays the trailer's shots in the real game for Godot's Movie Maker (docs/trailer.md):
## the shadows sweeping over a village in one day, placements read from the shadow fan,
## a week turning, the four seasons, an evening, an endless island, a finished village
## through a whole day and the closing view.
## Writes out/trailer/shots.json with the first and last movie frame of every shot;
## tools/trailer.py cuts the film from it. The music bus is muted (the cut lays the music
## under the whole film), the sound effects and the ambience stay in the recording.
## Run: tools\trailer.cmd (Movie Maker at 1920x1080, 30 fps, about five minutes).

const OUT: String = "res://out/trailer"
const SAVE_PATH: String = "user://trailer_save.json"
const SETTINGS_PATH: String = "user://trailer_settings.cfg"
const PLATFORM_PATH: String = "user://trailer_platform.json"
## Placements shown live in the placement shot, after the village of PLACE_VILLAGE.
const LIVE_PLACEMENTS: int = 3
const PLACE_ISLAND: Array = [&"willow_holm", 7, 9]
## The season montage: island id, seed, placements, start hour, end hour.
const SEASONS: Array[Array] = [
	[&"bellrock", 3, 22, 8.5, 12.5],
	[&"saltmeadow", 3, 24, 10.0, 14.5],
	[&"cider_point", 5, 22, 12.0, 16.5],
	[&"longnight", 5, 26, 11.0, 14.5],
]
const SEASON_SECONDS: float = 4.6
const WEEK_ISLAND: Array = [&"lark_fell", 4]
## The week whose end the week shot shows (a fuller village than the first weeks).
const WEEK_TURNED: int = 5
const EVENING_ISLAND: Array = [&"lantern_key", 5, 26]
const ENDLESS_SEED: int = 5
const FINAL_ISLAND: Array = [&"willow_holm", 7, 26]
## The time-lapse: a finished village, one whole day from sunrise to sunset.
const TIMELAPSE_ISLAND: Array = [&"hightide_isle", 3, 40]
const TIMELAPSE_SECONDS: float = 7.6
## The closing view is short: the end card lies over its last four seconds.
const FINAL_SECONDS: float = 7.6

## Unused label from the command line (--trailer).
var argument: String = ""

var _island: IslandScene
var _driver: AutoplayDriver
var _shots: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for path: String in [SAVE_PATH, SETTINGS_PATH, PLATFORM_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_language("en")
	Settings.set_quality(SettingsData.Quality.ULTRA)
	Save.use_path(SAVE_PATH)
	Platform.use_storage(PLATFORM_PATH)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), true)
	_driver = AutoplayDriver.new(get_tree(), "trailer")
	var steps: Array[Callable] = [
		_hook_day, _placements, _week_turn, _seasons, _evening, _endless, _timelapse, _final_view
	]
	for step: Callable in steps:
		var done: bool = await step.call()
		if not done:
			printerr("TRAILER FAIL: %s" % step.get_method())
			get_tree().quit(1)
			return
	_write_shots()
	print("TRAILER OK: %d shots in %s" % [_shots.size(), ProjectSettings.globalize_path(OUT)])
	get_tree().quit(0)


## The hook: the menu's showcase village on Emberhollow with a cottage in hand, then the
## whole day plays and the shadows sweep across the houses.
func _hook_day() -> bool:
	var actions: Array[Dictionary] = []
	for entry: Dictionary in Showcase.ACTIONS:
		actions.append(entry)
	if not await _open(Islands.EMBERHOLLOW, Showcase.SEED, actions):
		return false
	_island.camera.frame_island(_island.world.frame_points(), true)
	_island.camera.zoom = maxf(_island.camera.zoom - 0.12, 0.0)
	_island.clock.set_hour(9.0)
	_hold_card()
	await _driver.wait(1.0)
	var start: int = _frame()
	await _driver.wait(1.4)
	_island.play_day()
	await _driver.wait(DayClock.DAY_SECONDS + DayClock.RETURN_SECONDS + 0.3)
	_mark("hook_day", start)
	return true


## Placements read from the shadow fan: the pointer glides to the greedy player's spot,
## the fan follows it, the building lands and the score counts.
func _placements() -> bool:
	var id: StringName = PLACE_ISLAND[0]
	var seed_value: int = PLACE_ISLAND[1]
	var count: int = PLACE_ISLAND[2]
	if not await _open(id, seed_value, ToolIsland.greedy_actions(id, seed_value, count)):
		return false
	_island.camera.zoom = 0.3
	_island.camera.snap()
	_island.clock.set_hour(10.5)
	await _driver.wait(0.6)
	var start: int = _frame()
	for placement: int in LIVE_PLACEMENTS:
		if not await _place_best():
			return false
		await _driver.wait(1.1)
	_mark("placements", start)
	return true


## A placement that finishes a week: the bell, the banner and the short day of the new
## week with the sun higher.
func _week_turn() -> bool:
	var id: StringName = WEEK_ISLAND[0]
	var seed_value: int = WEEK_ISLAND[1]
	var before: Array[Dictionary] = _until_week_turn(id, seed_value, WEEK_TURNED)
	if before.is_empty():
		printerr("TRAILER: no week turn found on %s" % id)
		return false
	if not await _open(id, seed_value, before):
		return false
	_island.camera.zoom = 0.38
	_island.camera.snap()
	_island.clock.set_hour(13.0)
	await _driver.wait(0.6)
	var start: int = _frame()
	if not await _place_best():
		return false
	await _driver.wait(6.8)
	_mark("week_turn", start)
	return true


## One village in each season, the camera turning slowly while the hours pass.
func _seasons() -> bool:
	for entry: Array in SEASONS:
		var id: StringName = entry[0]
		var seed_value: int = entry[1]
		var count: int = entry[2]
		var from_hour: float = entry[3]
		var to_hour: float = entry[4]
		if not await _open(id, seed_value, ToolIsland.greedy_actions(id, seed_value, count)):
			return false
		_island.hud.visible = false
		_island.camera.frame_island(_island.world.frame_points(), true)
		_island.camera.zoom = maxf(_island.camera.zoom - 0.1, 0.0)
		_island.camera.snap()
		_island.camera.drift = 5.0
		_island.clock.set_hour(from_hour)
		await _driver.wait(0.4)
		var start: int = _frame()
		var tween: Tween = create_tween()
		tween.tween_method(_island.clock.set_hour, from_hour, to_hour, SEASON_SECONDS)
		await _driver.wait(SEASON_SECONDS)
		_mark("season_%s" % id, start)
	return true


## Dusk on a winter village: the lamps come on behind the windows.
func _evening() -> bool:
	var id: StringName = EVENING_ISLAND[0]
	var seed_value: int = EVENING_ISLAND[1]
	var count: int = EVENING_ISLAND[2]
	if not await _open(id, seed_value, ToolIsland.greedy_actions(id, seed_value, count)):
		return false
	_island.hud.visible = false
	_island.camera.zoom = 0.28
	_island.camera.snap()
	_island.camera.drift = -4.0
	var sunset: float = _island.clock.path.sunset_hour()
	_island.clock.set_hour(sunset - 1.2)
	await _driver.wait(0.4)
	var start: int = _frame()
	var tween: Tween = create_tween()
	tween.tween_method(_island.clock.set_hour, sunset - 1.2, sunset + 0.2, 5.0)
	await _driver.wait(5.0)
	_mark("evening", start)
	return true


## A generated endless island in summer with its village and the HUD.
func _endless() -> bool:
	var id: StringName = EndlessIslands.endless_id(Seasons.Season.SUMMER, ENDLESS_SEED)
	if not await _open(id, 7, ToolIsland.greedy_actions(id, 7, 20)):
		return false
	# Looking away from the sun: on a wide sea view toward it the glitter blooms white.
	_island.camera.heading = 0
	_island.camera.frame_island(_island.world.frame_points(), true)
	_island.camera.zoom = maxf(_island.camera.zoom - 0.12, 0.0)
	_island.camera.snap()
	_island.camera.drift = 3.0
	_island.clock.set_hour(15.0)
	_hold_card()
	await _driver.wait(0.6)
	var start: int = _frame()
	var tween: Tween = create_tween()
	tween.tween_method(_island.clock.set_hour, 15.0, 17.0, 4.5)
	await _driver.wait(4.5)
	_mark("endless", start)
	return true


## A finished village seen whole from above while one day runs from sunrise to sunset:
## every shadow on the island swings round once.
func _timelapse() -> bool:
	var id: StringName = TIMELAPSE_ISLAND[0]
	var seed_value: int = TIMELAPSE_ISLAND[1]
	var count: int = TIMELAPSE_ISLAND[2]
	if not await _open(id, seed_value, ToolIsland.greedy_actions(id, seed_value, count)):
		return false
	_island.hud.visible = false
	# Facing away from the noon sun with a slow drift, so the sea never throws the sun's
	# glitter into the lens while the sun crosses the sky.
	_island.camera.heading = 0
	_island.camera.frame_island(_island.world.frame_points(), true)
	_island.camera.snap()
	_island.camera.drift = 1.5
	var sunrise: float = _island.clock.path.sunrise_hour() + 0.3
	var sunset: float = _island.clock.path.sunset_hour() - 0.3
	_island.clock.set_hour(sunrise)
	await _driver.wait(0.5)
	var start: int = _frame()
	var tween: Tween = create_tween()
	tween.tween_method(_island.clock.set_hour, sunrise, sunset, TIMELAPSE_SECONDS)
	await _driver.wait(TIMELAPSE_SECONDS)
	_mark("timelapse", start)
	return true


## The closing view: the store village in autumn gold under the great willow, the camera
## easing back to the whole island in the late afternoon. The end card lies over it.
func _final_view() -> bool:
	var id: StringName = FINAL_ISLAND[0]
	var seed_value: int = FINAL_ISLAND[1]
	var count: int = FINAL_ISLAND[2]
	if not await _open(id, seed_value, ToolIsland.greedy_actions(id, seed_value, count)):
		return false
	_island.hud.visible = false
	_island.world.set_season(Seasons.Season.AUTUMN)
	_island.clock.set_season(Seasons.look(Seasons.Season.AUTUMN))
	var willow: Vector2i = _island.run().island.recipe.landmark_cells[0]
	var field: Heightfield = _island.run().state.terrain.heightfield
	_island.camera.set_focus(
		Vector3(willow.x + 1.0, field.height_at(willow.x + 1.0, willow.y + 1.0), willow.y + 1.0),
		true
	)
	_island.camera.heading = 3
	_island.camera.zoom = 0.15
	_island.camera.snap()
	var sunset: float = _island.clock.path.sunset_hour()
	_island.clock.set_hour(sunset - 2.4)
	await _driver.wait(0.5)
	var start: int = _frame()
	_island.camera.frame_island(_island.world.frame_points())
	_island.camera.drift = 2.0
	var tween: Tween = create_tween()
	tween.tween_method(_island.clock.set_hour, sunset - 2.4, sunset - 1.4, FINAL_SECONDS)
	await _driver.wait(FINAL_SECONDS)
	_mark("final", start)
	return true


## The greedy player's best placement made by hand: the pointer glides to the spot over a
## second and a half, the building turns with the rotate key, a click places it.
func _place_best() -> bool:
	var run: RunState = _island.run()
	var best: RunAction = GreedyPlayer.new(run.actions.size() + 31).best_move(run)
	if best == null:
		printerr("TRAILER: no placement found")
		return false
	_island.hud.card_chosen.emit(best.building)
	for turn: int in 4:
		if _island.cursor.rotation == best.rotation:
			break
		await _driver.key(KEY_R)
	var kind: BuildingKind = run.island.kind(best.building)
	var centre: Vector2i = best.cell + (kind.turned_size(best.rotation) - Vector2i.ONE) / 2
	var target: Vector2 = _cell_on_screen(centre)
	var from: Vector2 = _cell_on_screen(_island.cursor.cell)
	var steps: int = 24
	for step: int in steps + 1:
		var share: float = smoothstep(0.0, 1.0, float(step) / steps)
		await _driver.mouse_to(from.lerp(target, share))
	await _driver.wait(0.9)
	var placed_before: int = run.place_count()
	await _driver.click(target)
	return _island.run().place_count() > placed_before


func _cell_on_screen(cell: Vector2i) -> Vector2:
	var field: Heightfield = _island.run().state.terrain.heightfield
	var point: Vector3 = Vector3(
		cell.x + 0.5, maxf(field.height_at(cell.x + 0.5, cell.y + 0.5), 0.0), cell.y + 0.5
	)
	return _island.camera.camera.unproject_position(point)


## The greedy run's actions up to (not including) the placement that ends a week, from
## the given week on; empty when the run never turns that week.
static func _until_week_turn(id: StringName, seed_value: int, week: int) -> Array[Dictionary]:
	var run: RunState = RunState.new(Islands.by_id(id), seed_value)
	var player: GreedyPlayer = GreedyPlayer.new(seed_value)
	var list: Array[Dictionary] = []
	while run.phase != RunState.Phase.ENDED:
		if run.phase == RunState.Phase.PICK_PACK:
			var pick: RunAction = RunAction.pick(0)
			run.apply(pick)
			list.append(pick.to_dict())
			continue
		var action: RunAction = player.best_move(run)
		if action == null:
			break
		var trial: RunState = RunState.replay(run.island, seed_value, run.actions)
		trial.apply(action)
		if run.week + 1 >= week and trial.week > run.week:
			return list
		run.apply(action)
		list.append(action.to_dict())
	return []


func _hold_card() -> void:
	for id: StringName in [&"cottage", &"chapel", &"watchtower", &"windmill"]:
		if _island.run().count_in_hand(id) > 0:
			_island.hud.card_chosen.emit(id)
			return


func _open(id: StringName, seed_value: int, actions: Array[Dictionary]) -> bool:
	var previous: int = _island.get_instance_id() if is_instance_valid(_island) else 0
	_island = await ToolIsland.open(get_tree(), id, seed_value, actions, previous)
	if _island == null:
		return false
	await _driver.wait(1.0)
	return true


func _frame() -> int:
	return Engine.get_frames_drawn()


func _mark(name: String, start: int) -> void:
	_shots.append({"name": name, "start": start, "end": _frame()})
	print("TRAILER shot %s frames %d to %d" % [name, start, _frame()])


func _write_shots() -> void:
	var file: FileAccess = FileAccess.open(OUT + "/shots.json", FileAccess.WRITE)
	if file == null:
		printerr(
			"TRAILER: cannot write shots.json (%s)" % error_string(FileAccess.get_open_error())
		)
		return
	file.store_string(JSON.stringify({"shots": _shots}, "\t"))

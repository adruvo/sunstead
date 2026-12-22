extends Node
## Scripted playtest through real input: menu, settings, a whole run on Emberhollow
## (packs, placing with the mouse and the pad, turning, the day time-lapse, pause, saving,
## back to the menu, continuing, playing to the end) with screenshots of every screen in
## out/autoplay/ and a frame sequence of the time-lapse. Needs a real window.
## A GreedyPlayer chooses the spots; the moves themselves are mouse and key events.
##
## Run: tools\autoplay.cmd [WxH]      Exit code 0 when every step saw what it expected.
## "--quality=deck" (or low, high, ultra) plays on that graphics preset; CI plays the
## Steam Deck size on the Steam Deck preset, as a Deck owner starts the game.

const SETTINGS_PATH: String = "user://autoplay_settings.cfg"
const SAVE_PATH: String = "user://autoplay_save.json"

## Scenario from --autoplay=NAME: "play" (everything) or "menu" (menu and settings only).
var argument: String = "play"

var _do: AutoplayDriver
var _player: GreedyPlayer = GreedyPlayer.new(77)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var size: Vector2i = DisplayServer.window_get_size()
	_do = AutoplayDriver.new(get_tree(), "%dx%d" % [size.x, size.y])
	for path: String in [SETTINGS_PATH, SAVE_PATH, SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_language("en")
	_apply_quality(DevTools.argument(DevTools.user_arguments(), "--quality"))
	Save.use_path(SAVE_PATH)
	await _menu_and_settings()
	if argument == "play" and not _do.failed:
		await _play()
	print("AUTOPLAY %s: %d screenshots" % ["FAILED" if _do.failed else "OK", _do.shots])
	get_tree().quit(1 if _do.failed else 0)


func _apply_quality(name: String) -> void:
	if name.is_empty():
		return
	var presets: Dictionary[String, SettingsData.Quality] = {
		"low": SettingsData.Quality.LOW,
		"deck": SettingsData.Quality.DECK,
		"high": SettingsData.Quality.HIGH,
		"ultra": SettingsData.Quality.ULTRA,
	}
	if not presets.has(name):
		_do.fail("unknown quality preset %s" % name)
		return
	Settings.set_quality(presets[name])
	print("AUTOPLAY quality preset: %s" % name)


func _menu_and_settings() -> void:
	await _do.wait(2.5)
	_do.scene_named("MainMenu")
	await _do.shot("menu")
	await _do.key(KEY_DOWN)
	await _do.key(KEY_ENTER)
	await _do.wait(0.6)
	var screen: Node = get_tree().current_scene.find_child("SettingsScreen", true, false)
	_do.expect(screen != null, "settings did not open")
	await _do.shot("settings")
	await _do.pad(JOY_BUTTON_DPAD_RIGHT)
	await _do.wait(0.3)
	await _do.shot("settings_page_2")
	await _do.key(KEY_ESCAPE)
	await _do.wait(0.5)


func _play() -> void:
	await _do.key(KEY_UP)
	await _do.key(KEY_ENTER)
	var island: IslandScene = await _island()
	if island == null:
		return
	await _do.wait(1.0)
	await _do.shot("pack_choice")
	await _do.key(KEY_ENTER)
	await _do.wait(0.4)
	_do.expect(island.mode == IslandScene.Mode.PLACE, "a pack choice did not start placing")
	for count: int in 3:
		await _place_next(island, count == 1)
	await _do.shot("placing")
	await _point_at_best(island, false)
	await _do.wait(0.3)
	await _do.shot("preview")
	await _do.key(KEY_R)
	await _do.shot("rotated")
	for step: int in 4:
		await _do.key(KEY_PERIOD)
	await _do.shot("evening_light")
	await _settle(island)
	await _do.key(KEY_SPACE)
	_do.expect(island.mode == IslandScene.Mode.DAY, "the time-lapse did not start")
	await _do.frames("timelapse", 18, 0.45)
	await _settle(island)
	_do.expect(island.mode != IslandScene.Mode.DAY, "the time-lapse did not end")
	if island.mode == IslandScene.Mode.PICK:
		await _do.key(KEY_ENTER)
	await _place_next(island, false)
	var count: int = island.run().state.placements.size()
	await _do.key(KEY_Z, false, true)
	_do.expect(island.run().state.placements.size() == count - 1, "undo did not remove a building")
	await _do.shot("undo")
	await _place_next(island, false)
	await _do.key(KEY_ESCAPE)
	await _do.wait(0.4)
	await _do.shot("pause")
	var placed: int = island.run().state.placements.size()
	await _to_menu_and_back(placed)
	island = get_tree().current_scene as IslandScene
	if island == null:
		_do.fail("continue did not open the island")
		return
	await _play_to_end(island)


func _to_menu_and_back(placed: int) -> void:
	for step: int in 2:
		await _do.key(KEY_DOWN)
	await _do.key(KEY_ENTER)
	await _do.wait(0.3)
	await _do.key(KEY_RIGHT)
	await _do.key(KEY_ENTER)
	await _do.wait(2.5)
	_do.scene_named("MainMenu")
	await _do.shot("menu_continue")
	await _do.key(KEY_ENTER)
	var island: IslandScene = await _island()
	if island:
		_do.expect(island.run().state.placements.size() == placed, "continue lost buildings")
		await _do.shot("continued")


func _play_to_end(island: IslandScene) -> void:
	var busiest: bool = false
	var guard: int = 0
	while island.run().phase != RunState.Phase.ENDED and guard < 120 and not _do.failed:
		guard += 1
		await _settle(island)
		if island.mode == IslandScene.Mode.PICK:
			await _do.key(KEY_RIGHT if guard % 3 == 0 else KEY_LEFT)
			await _do.key(KEY_ENTER)
			continue
		if island.mode == IslandScene.Mode.ENDED:
			break
		await _place_next(island, guard % 4 == 0)
		if not busiest and island.run().state.placements.size() >= 18:
			busiest = true
			await _do.mouse_to(get_viewport().get_visible_rect().size * Vector2(0.5, 0.45))
			await _do.wait(0.3)
			await _do.shot("busiest")
	await _do.wait(2.0)
	_do.expect(island.run().phase == RunState.Phase.ENDED, "the run never ended")
	await _do.shot("results")
	print(
		(
			"AUTOPLAY RUN: score %d, suns %d, weeks %d, buildings %d"
			% [
				island.run().score,
				island.run().suns(),
				island.run().week + 1,
				island.run().state.placements.size()
			]
		)
	)
	await _do.key(KEY_RIGHT)
	await _do.key(KEY_ENTER)
	await _do.wait(2.0)
	_do.scene_named("MainMenu")


## Places the move the greedy player likes, pointing at its cell with the mouse (or the
## pad, which steps the cursor there) and turning with R.
func _place_next(island: IslandScene, with_pad: bool) -> void:
	var target: Vector2i = await _point_at_best(island, with_pad)
	if target == Vector2i(-1, -1):
		return
	var before: int = island.run().state.placements.size()
	if with_pad:
		await _do.pad(JOY_BUTTON_A)
	else:
		await _do.click(await _bring_into_view(island, target))
	await _do.wait(0.15)
	if (
		island.run().state.placements.size() == before
		and island.run().phase == RunState.Phase.PLACE
	):
		_do.fail("placing at %s did not work" % str(target))


## Chooses the card, turn and spot of the best move it finds and points at it. Returns the
## cell under the pointer, (-1, -1) when there is nothing to place.
func _point_at_best(island: IslandScene, with_pad: bool) -> Vector2i:
	await _settle(island)
	if island.mode == IslandScene.Mode.PICK:
		await _do.key(KEY_ENTER)
		await _settle(island)
	if island.mode != IslandScene.Mode.PLACE:
		return Vector2i(-1, -1)
	var move: RunAction = _player.best_move(island.run())
	if move == null:
		_do.fail("no move found")
		return Vector2i(-1, -1)
	var shown: Array[StringName] = island.hud.hand.shown()
	var steps: int = posmod(
		shown.find(move.building) - shown.find(island.cursor.building), shown.size()
	)
	for step: int in steps:
		await _do.key(KEY_TAB)
	while island.cursor.rotation != move.rotation:
		await _do.key(KEY_R)
	var kind: BuildingKind = island.run().island.kind(move.building)
	var turned: Vector2i = kind.turned_size(move.rotation)
	var target: Vector2i = move.cell + (turned - Vector2i.ONE) / 2
	if with_pad:
		await _pad_to(island, target)
	else:
		await _do.mouse_to(await _bring_into_view(island, target))
	return target


## Pans the view with the WASD keys until a cell is well inside the screen, away from the
## HUD, and returns where it is on screen.
func _bring_into_view(island: IslandScene, target: Vector2i) -> Vector2:
	var field: Heightfield = island.run().state.terrain.heightfield
	var point: Vector3 = Vector3(target.x + 0.5, 0.0, target.y + 0.5)
	point.y = field.height_at(point.x, point.z)
	var area: Rect2 = get_viewport().get_visible_rect()
	var safe: Rect2 = area.grow_individual(
		-area.size.x * 0.22, -area.size.y * 0.2, -area.size.x * 0.22, -area.size.y * 0.3
	)
	for attempt: int in 30:
		await _do.wait(0.12)
		var screen: Vector2 = island.camera.camera.unproject_position(point)
		if safe.has_point(screen):
			return screen
		var keys: Array[Key] = []
		if screen.x < safe.position.x:
			keys.append(KEY_A)
		elif screen.x > safe.end.x:
			keys.append(KEY_D)
		if screen.y < safe.position.y:
			keys.append(KEY_W)
		elif screen.y > safe.end.y:
			keys.append(KEY_S)
		await _do.hold(keys, 0.15)
	return island.camera.camera.unproject_position(point)


func _pad_to(island: IslandScene, target: Vector2i) -> void:
	var buttons: Dictionary[JoyButton, Vector2i] = {
		JOY_BUTTON_DPAD_UP: Vector2i(0, -1),
		JOY_BUTTON_DPAD_DOWN: Vector2i(0, 1),
		JOY_BUTTON_DPAD_LEFT: Vector2i(-1, 0),
		JOY_BUTTON_DPAD_RIGHT: Vector2i(1, 0),
	}
	for attempt: int in 60:
		var gap: Vector2i = target - island.cursor.cell
		if gap == Vector2i.ZERO:
			return
		for button: JoyButton in buttons:
			var step: Vector2i = island.camera.grid_step(buttons[button])
			if (
				(step.x != 0 and signi(step.x) == signi(gap.x))
				or (step.y != 0 and signi(step.y) == signi(gap.y))
			):
				await _do.pad(button)
				break
	_do.fail("the pad cursor did not reach %s" % str(target))


func _settle(island: IslandScene) -> void:
	for attempt: int in 60:
		if island.mode != IslandScene.Mode.DAY and island.mode != IslandScene.Mode.LOADING:
			return
		await _do.wait(0.25)


func _island() -> IslandScene:
	for attempt: int in 40:
		await _do.wait(0.25)
		var scene: IslandScene = get_tree().current_scene as IslandScene
		if scene != null and scene.mode != IslandScene.Mode.LOADING:
			return scene
	_do.fail("the island did not open")
	return null

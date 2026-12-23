class_name Autoplay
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

## Scenario from --autoplay=NAME: "play" (everything on the first island), "menu" (menu
## and settings only), "tour" (every campaign island opened from the season map and
## played to its end, shots named after the island), "endless" (an endless run and a
## daily try from the endless screen) or "islands" (16 generated islands, whole, for a
## contact sheet; AutoplayEndless).
var argument: String = "play"

var _do: AutoplayDriver
var _pointer: AutoplayPointer
var _player: GreedyPlayer = GreedyPlayer.new(77)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var size: Vector2i = DisplayServer.window_get_size()
	_do = AutoplayDriver.new(get_tree(), "%dx%d" % [size.x, size.y])
	_pointer = AutoplayPointer.new(_do, get_viewport())
	for path: String in [SETTINGS_PATH, SAVE_PATH, SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_language("en")
	_apply_quality(DevTools.argument(DevTools.user_arguments(), "--quality"))
	Save.use_path(SAVE_PATH)
	Platform.use_storage("user://autoplay_platform.json")
	# The menu was built from the real save before the paths changed (a run in progress
	# there adds Continue and moves every button); build it again from the fresh profile.
	get_tree().reload_current_scene()
	await _menu_and_settings()
	if argument == "play" and not _do.failed:
		await _play()
	if argument == "tour" and not _do.failed:
		await _tour()
	if argument == "endless" and not _do.failed:
		await AutoplayEndless.new(self, _do).play()
	if argument == "islands" and not _do.failed:
		await AutoplayEndless.new(self, _do).islands()
	print("AUTOPLAY %s: %d screenshots" % ["FAILED" if _do.failed else "OK", _do.shots])
	get_tree().quit(1 if _do.failed else 0)


func _apply_quality(name: String) -> void:
	if name.is_empty():
		return
	if not DevTools.QUALITY.has(name):
		_do.fail("unknown quality preset %s" % name)
		return
	Settings.set_quality(DevTools.QUALITY[name])
	print("AUTOPLAY quality preset: %s" % name)


func _menu_and_settings() -> void:
	await _do.wait(2.5)
	_do.scene_named("MainMenu")
	await _do.shot("menu")
	for step: int in 2:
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
	for step: int in 3:
		if _focus_name() != "Play":
			await _do.key(KEY_UP)
	await _do.key(KEY_ENTER)
	await _do.wait(0.8)
	var select: Node = get_tree().current_scene.find_child("IslandSelect", true, false)
	_do.expect(select != null, "play did not open the island map")
	await _do.shot("island_select")
	# The pack is chosen with a key pressed while the island still fades in and loads, as
	# an impatient player does: the press must reach the pack choice, not get lost.
	await _do.key(KEY_ENTER)
	await _do.key(KEY_ENTER)
	var island: IslandScene = await _island()
	if island == null:
		return
	_do.expect(island.run().island.tutorial, "a new profile did not start on the tutorial island")
	await _do.until(func() -> bool: return island.mode == IslandScene.Mode.PLACE)
	_do.expect(island.mode == IslandScene.Mode.PLACE, "a key pressed while loading was lost")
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
	var week: int = island.run().week
	await _place_next(island, false)
	for retry: int in 3:
		if island.run().week == week:
			break
		week = island.run().week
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
	await _do.until(func() -> bool: return _scene_name() == "MainMenu")
	_do.scene_named("MainMenu")


## Leaves to the menu from the pause menu and presses Continue at once, while the menu
## still fades in: the kept press must open the island again.
func _to_menu_and_back(placed: int) -> void:
	for step: int in 2:
		await _do.key(KEY_DOWN)
	await _do.key(KEY_ENTER)
	await _do.wait(0.3)
	await _do.key(KEY_RIGHT)
	await _do.key(KEY_ENTER)
	await _do.key(KEY_ENTER)
	var island: IslandScene = await _island()
	if island:
		_do.expect(island.run().state.placements.size() == placed, "continue lost buildings")
		await _do.shot("continued")


func _play_to_end(island: IslandScene, prefix: String = "") -> void:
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
		if not busiest and island.run().state.placements.size() >= 14:
			busiest = true
			await _do.mouse_to(get_viewport().get_visible_rect().size * Vector2(0.5, 0.45))
			await _do.wait(0.3)
			await _do.shot(prefix + "busiest")
	await _do.wait(2.0)
	_do.expect(island.run().phase == RunState.Phase.ENDED, "the run never ended")
	await _do.shot(prefix + "results")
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
	if Islands.is_last(island.run().island.id) and island.run().suns() >= 1:
		await _finale()
		return
	for step: int in 3:
		if _focus_name() != "Menu":
			await _do.key(KEY_RIGHT)
	_do.expect(_focus_name() == "Menu", "the results have no main menu button")
	await _do.key(KEY_ENTER)


## The end of the campaign: the results lead on, the night plays with shots at dusk, in
## the night and at sunrise, a press skips to the title and the next one returns home.
func _finale() -> void:
	for step: int in 3:
		if _focus_name() != "Next":
			await _do.key(KEY_LEFT)
	_do.expect(_focus_name() == "Next", "the last island's results do not lead on")
	await _do.key(KEY_ENTER)
	await _do.until(func() -> bool: return _scene_name() == "Finale")
	_do.expect(_scene_name() == "Finale", "the finale did not open")
	for row: Array in [[9.0, "finale_dusk"], [22.0, "finale_night"], [34.0, "finale_sunrise"]]:
		var moment: float = row[0]
		var shot_name: String = row[1]
		var finale: Finale = get_tree().current_scene as Finale
		if finale == null:
			return
		await _do.wait(maxf(moment - finale.time, 0.0))
		await _do.shot(shot_name)
	await _do.key(KEY_ENTER)
	await _do.wait(3.5)
	await _do.shot("finale_title")
	await _do.key(KEY_ENTER)
	await _do.until(func() -> bool: return _scene_name() == "MainMenu")
	_do.expect(_scene_name() == "MainMenu", "the finale did not return to the menu")


func _scene_name() -> String:
	var scene: Node = get_tree().current_scene
	return String(scene.name) if scene != null else ""


func _focus_name() -> String:
	var focused: Control = get_viewport().gui_get_focus_owner()
	return String(focused.name) if focused != null else ""


## Opens every campaign island from the season map and plays it to its end.
func _tour() -> void:
	for id: StringName in Islands.CAMPAIGN:
		Progress.unlock(Save.data, String(id))
	var only: String = DevTools.argument(DevTools.user_arguments(), "--island")
	for step: int in 2:
		if _focus_name() != "Play":
			await _do.key(KEY_UP)
	for id: StringName in Islands.CAMPAIGN:
		if _do.failed:
			return
		if not only.is_empty() and only != String(id):
			continue
		# Play is pressed at once, while the menu may still fade in from the last island.
		await _do.key(KEY_ENTER)
		await _do.until(
			func() -> bool:
				return get_tree().current_scene.find_child("IslandSelect", true, false) != null
		)
		for step: int in Islands.CAMPAIGN.size():
			await _do.key(KEY_LEFT)
		for step: int in Islands.CAMPAIGN.size():
			if _focus_name() == "Marker_%s" % id:
				break
			await _do.key(KEY_RIGHT)
		_do.expect(_focus_name() == "Marker_%s" % id, "the map did not reach %s" % id)
		await _do.shot("%s_map" % id)
		await _do.key(KEY_ENTER)
		var island: IslandScene = await _island()
		if island == null:
			return
		await _do.wait(0.4)
		await _do.shot("%s_pack" % id)
		await _do.key(KEY_ENTER)
		for count: int in 3:
			await _place_next(island, false)
		await _point_at_best(island, false)
		await _do.wait(0.3)
		await _do.shot("%s_preview" % id)
		await _play_to_end(island, "%s_" % id)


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
		await _do.click(await _pointer.into_view(island, target))
	await _do.wait(0.15)
	if (
		island.run().state.placements.size() == before
		and island.run().phase == RunState.Phase.PLACE
	):
		var shown: PlacementPreview = island.cursor.preview
		(
			_do
			. fail(
				(
					"placing %s at %s did not work: cursor at %s, preview %s"
					% [
						island.cursor.building,
						str(target),
						str(island.cursor.cell),
						"none" if shown == null else PlacementPreview.Reason.keys()[shown.reason],
					]
				)
			)
		)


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
		await _pointer.pad_to(island, target)
	else:
		await _do.mouse_to(await _pointer.into_view(island, target))
	return target


func _settle(island: IslandScene) -> void:
	for attempt: int in 60:
		if island.mode != IslandScene.Mode.DAY and island.mode != IslandScene.Mode.LOADING:
			return
		await _do.wait(0.25)


func _island() -> IslandScene:
	for attempt: int in 80:
		await _do.wait(0.25)
		var scene: IslandScene = get_tree().current_scene as IslandScene
		if scene != null and scene.mode != IslandScene.Mode.LOADING:
			return scene
	var current: Node = get_tree().current_scene
	_do.fail("the island did not open, the scene is %s" % (current.name if current else "none"))
	await _do.shot("island_not_open")
	return null

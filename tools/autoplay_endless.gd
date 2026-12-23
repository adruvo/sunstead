class_name AutoplayEndless
extends RefCounted
## Autoplay scenarios of the endless screen (tools/autoplay.gd): "endless" opens the screen
## from the menu, looks at the board views, rolls another island, plays an endless run
## into its second season and to its end, then plays today's daily try and reads its
## place on the board. "islands" opens 16 generated islands, one by one, and takes each
## whole without the HUD for a contact sheet (python tools/contact_sheet.py).

const SHEET_ISLANDS: int = 16
const RIVALS: Array[Array] = [
	["rival_1", "Marta", 412],
	["rival_2", "Jonas", 305],
	["rival_3", "Ilse", 288],
	["rival_4", "Tobiah", 190],
	["rival_5", "Wren", 96],
]

var _run: Autoplay
var _do: AutoplayDriver


func _init(autoplay: Autoplay, driver: AutoplayDriver) -> void:
	_run = autoplay
	_do = driver


## Plays on a board kept in memory: the rivals and the tries never reach the player's own
## local boards.
func play() -> void:
	var backend: NullBackend = NullBackend.new("")
	backend.initialize()
	Platform.backend = backend
	for rival: Array in RIVALS:
		var id: String = rival[0]
		var shown_name: String = rival[1]
		var score: int = rival[2]
		backend.add_local_score(String(DailyBoard.today()), id, shown_name, score)
	var screen: EndlessScreen = await _open_screen()
	if screen == null:
		return
	await _do.shot("endless_screen")
	await _do.click(_centre(screen.daily.tabs[DailyBoard.View.AROUND]))
	await _do.wait(0.3)
	await _do.shot("endless_board_around")
	var before: StringName = screen.endless.island_id()
	await _do.click(_centre(screen.endless.another_button))
	await _do.wait(0.4)
	_do.expect(screen.endless.island_id() != before, "another island kept the same island")
	await _do.click(_centre(screen.endless.season_buttons[Seasons.Season.AUTUMN]))
	await _do.wait(0.3)
	await _do.shot("endless_autumn_chosen")
	await _do.click(_centre(screen.endless.play_button))
	var island: IslandScene = await _run._island()
	if island == null:
		return
	_do.expect(island.run().island.mode == IslandDef.Mode.ENDLESS, "endless did not start")
	await _play_seasons(island, "endless_")
	await _do.until(func() -> bool: return _run._scene_name() == "MainMenu")
	screen = await _open_screen()
	if screen == null:
		return
	_do.expect(_run._focus_name() == "PlayDaily", "the daily try is not focused first")
	await _do.key(KEY_ENTER)
	island = await _run._island()
	if island == null:
		return
	_do.expect(island.run().island.mode == IslandDef.Mode.DAILY, "the daily try did not start")
	await _play_seasons(island, "daily_")
	await _do.until(func() -> bool: return _run._scene_name() == "MainMenu")
	screen = await _open_screen()
	if screen != null:
		_do.expect(screen.daily.play_button.disabled, "the daily try can be played twice")
		await _do.wait(0.5)
		await _do.shot("endless_daily_done")
		await _do.key(KEY_ESCAPE)


## Opens 16 generated islands, one per season in turn, and shoots each whole.
func islands() -> void:
	for index: int in SHEET_ISLANDS:
		var season: Seasons.Season = EndlessIslands.ALL[index % EndlessIslands.ALL.size()]
		IslandScene.island_requested = EndlessIslands.endless_id(season, index + 1)
		IslandScene.resume_requested = false
		SceneRouter.go_to_game()
		var island: IslandScene = await _run._island()
		if island == null:
			return
		island.hud.visible = false
		island.camera.frame_island(island.world.frame_points(), true)
		await _do.wait(1.2)
		await _do.shot("island_%02d" % index)
		SceneRouter.go_to_menu()
		await _do.until(func() -> bool: return _run._scene_name() == "MainMenu")


func _open_screen() -> EndlessScreen:
	# Up from Settings or Quit, down from Play: whichever reaches the button first.
	for key: Key in [KEY_UP, KEY_DOWN]:
		for step: int in 4:
			if _run._focus_name() == "Endless":
				break
			await _do.key(key)
	_do.expect(_run._focus_name() == "Endless", "the menu has no endless button")
	await _do.key(KEY_ENTER)
	await _do.wait(0.8)
	var screen: EndlessScreen = (
		_run.get_tree().current_scene.find_child("EndlessScreen", true, false) as EndlessScreen
	)
	_do.expect(screen != null, "the endless screen did not open")
	return screen


## Plays a generated island to its end with a shot when the season first turns, then
## reads the results and goes back to the menu.
func _play_seasons(island: IslandScene, prefix: String) -> void:
	var first: Seasons.Season = island.run().season()
	var turned: bool = false
	var guard: int = 0
	while island.run().phase != RunState.Phase.ENDED and guard < 300 and not _do.failed:
		guard += 1
		await _run._settle(island)
		if not turned and island.run().season() != first:
			turned = true
			await _do.wait(0.6)
			await _do.shot(prefix + "season_turned")
		if island.mode == IslandScene.Mode.PICK:
			await _do.key(KEY_ENTER)
			continue
		if island.mode == IslandScene.Mode.ENDED:
			break
		await _run._place_next(island, false)
	await _do.wait(2.5)
	_do.expect(island.run().phase == RunState.Phase.ENDED, "the run never ended")
	await _do.shot(prefix + "results")
	print(
		(
			"AUTOPLAY %sRUN: score %d, weeks %d, season %s, buildings %d"
			% [
				prefix.to_upper(),
				island.run().score,
				island.run().week + 1,
				EndlessIslands.SEASON_WORDS[island.run().season()],
				island.run().state.placements.size(),
			]
		)
	)
	for step: int in 3:
		if _run._focus_name() != "Menu":
			await _do.key(KEY_RIGHT)
	_do.expect(_run._focus_name() == "Menu", "the results have no main menu button")
	await _do.key(KEY_ENTER)


static func _centre(control: Control) -> Vector2:
	return control.get_global_rect().get_center()

extends IsolatedSuite
## The end of the campaign: the last island's results lead to the finale, the finale
## plays the longest night over the player's own village and returns to the menu.

const ISLAND: String = "res://src/game/island.tscn"
const FINALE: String = "res://src/ui/finale/finale.tscn"

var _dir: String


func before() -> void:
	_dir = create_temp_dir("finale")


func before_test() -> void:
	super()
	Settings.use_path(_dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(_dir.path_join("save.json"))
	Save.data = SaveMigrations.defaults()
	IslandScene.resume_requested = false
	IslandScene.island_requested = &""


func after() -> void:
	Settings.set_reduced_motion(false)
	IslandScene.island_requested = &""


func test_the_night_runs_forward_from_afternoon_to_the_next_morning() -> void:
	var path: SunPath = Islands.by_id(Islands.LONGNIGHT).sun_for_week(0)
	var sunset: float = path.sunset_hour()
	var sunrise: float = path.sunrise_hour()
	var last: float = -1.0
	var moment: float = 0.0
	while moment <= Finale.TITLE_AT + 4.0:
		var hour: float = Finale.hour_at(moment, sunset, sunrise)
		assert_float(hour).is_greater_equal(last)
		last = hour
		moment += 0.5
	assert_float(Finale.hour_at(0.0, sunset, sunrise)).is_equal_approx(Finale.START_HOUR, 0.01)
	assert_float(Finale.hour_at(Finale.DUSK_END, sunset, sunrise)).is_greater(sunset)
	var morning: float = fposmod(Finale.hour_at(Finale.DAWN_END, sunset, sunrise), 24.0)
	assert_float(morning).is_greater(sunrise)
	assert_float(morning).is_less(12.0)


func test_winning_the_last_island_offers_the_finale() -> void:
	Progress.unlock(Save.data, Islands.LONGNIGHT)
	IslandScene.island_requested = Islands.LONGNIGHT
	var runner: GdUnitSceneRunner = scene_runner(ISLAND)
	await runner.simulate_frames(6)
	var island: IslandScene = runner.scene()
	var run: RunState = island.run()
	run.score = run.island.suns[0]
	island.hud.results.show_result(run, run.score, true)
	assert_bool(island.hud.results.next_button.visible).is_true()
	assert_str(island.hud.results.next_button.text).is_equal("RESULT_FINALE")
	run.score = 0
	island.hud.results.show_result(run, 0, false)
	assert_bool(island.hud.results.next_button.visible).is_false()


func test_the_finale_plays_to_the_title_and_skips_on_a_press() -> void:
	var run: RunState = RunState.new(Islands.by_id(Islands.LONGNIGHT), 3)
	GreedyPlayer.new(3).play_out(run, 40)
	Progress.add_stat(Save.data, "placements", 12)
	Finale.run_shown = run
	var runner: GdUnitSceneRunner = scene_runner(FINALE)
	await runner.simulate_frames(4)
	var finale: Finale = runner.scene()
	assert_object(Finale.run_shown).is_null()
	assert_int(finale.world.view_count()).is_equal(run.state.placements.size())
	assert_float(finale.time).is_less(Finale.TITLE_AT)
	runner.simulate_action_pressed(&"ui_accept")
	await runner.simulate_frames(2)
	assert_float(finale.time).is_greater_equal(Finale.TITLE_AT)


func test_the_landmark_stays_clear_of_the_score_card() -> void:
	Progress.unlock(Save.data, Islands.LONGNIGHT)
	IslandScene.island_requested = Islands.LONGNIGHT
	var runner: GdUnitSceneRunner = scene_runner(ISLAND)
	await runner.simulate_frames(6)
	var island: IslandScene = runner.scene()
	var camera: CameraRig = island.camera
	assert_int(camera.keep_clear.size()).is_greater(0)
	var size: Vector2 = camera.camera.get_viewport().get_visible_rect().size
	var card: Rect2 = Rect2(CameraRig.CARD_AREA.position * size, CameraRig.CARD_AREA.size * size)
	for point: Vector3 in camera.keep_clear:
		assert_bool(card.has_point(camera.camera.unproject_position(point))).is_false()

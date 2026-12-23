extends IsolatedSuite
## The island scene end to end without a window: pick a pack, place, undo, save, open the
## saved run again, play to the end and read the results.

const ISLAND: String = "res://src/game/island.tscn"

var _dir: String


func before() -> void:
	_dir = create_temp_dir("island_flow")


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
	IslandScene.resume_requested = false


func _open() -> Array:
	var runner: GdUnitSceneRunner = scene_runner(ISLAND)
	await runner.simulate_frames(6)
	var island: IslandScene = runner.scene()
	return [runner, island]


func _place_best(island: IslandScene, player: GreedyPlayer) -> bool:
	if island.mode == IslandScene.Mode.PICK:
		island.hud.packs.card(0).pressed.emit()
		return true
	var move: RunAction = player.best_move(island.run())
	if move == null:
		return false
	island.hud.hand.card(move.building).pressed.emit()
	island.cursor.rotation = move.rotation
	var turned: Vector2i = island.run().island.kind(move.building).turned_size(move.rotation)
	island.cursor.cell = move.cell + (turned - Vector2i.ONE) / 2
	island.place()
	return true


func test_pick_place_undo_and_save() -> void:
	var opened: Array = await _open()
	var runner: GdUnitSceneRunner = opened[0]
	var island: IslandScene = opened[1]
	assert_int(island.mode).is_equal(IslandScene.Mode.PICK)
	assert_bool(island.hud.packs.visible).is_true()
	island.hud.packs.card(0).pressed.emit()
	await runner.simulate_frames(2)
	assert_int(island.mode).is_equal(IslandScene.Mode.PLACE)
	assert_bool(island.hud.hand.shown().is_empty()).is_false()
	var player: GreedyPlayer = GreedyPlayer.new(3)
	assert_bool(_place_best(island, player)).is_true()
	await runner.simulate_frames(2)
	assert_int(island.world.view_count()).is_equal(1)
	assert_int(island.run().score).is_greater(0)
	var saved: Dictionary = Progress.saved_run(Save.data)
	var actions: Array = saved["actions"]
	assert_int(actions.size()).is_equal(2)
	island.undo()
	await runner.simulate_frames(2)
	assert_int(island.run().state.placements.size()).is_equal(0)
	assert_int(island.run().score).is_equal(0)


## Steam Deck suspend and the Steam overlay take the focus away: the run is saved and the
## pause menu opens.
func test_losing_the_focus_saves_and_pauses() -> void:
	var opened: Array = await _open()
	var runner: GdUnitSceneRunner = opened[0]
	var island: IslandScene = opened[1]
	island.hud.packs.card(0).pressed.emit()
	await runner.simulate_frames(2)
	Save.store.delete_all()
	island.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await runner.simulate_frames(2)
	assert_bool(island.get_tree().paused).is_true()
	assert_bool(FileAccess.file_exists(Save.store.path)).is_true()
	island.get_tree().paused = false
	Events.pause_changed.emit(false)


func test_a_saved_run_opens_where_it_was_left() -> void:
	var opened: Array = await _open()
	var runner: GdUnitSceneRunner = opened[0]
	var island: IslandScene = opened[1]
	var player: GreedyPlayer = GreedyPlayer.new(8)
	for step: int in 5:
		_place_best(island, player)
		await runner.simulate_frames(1)
	var placed: int = island.run().state.placements.size()
	var score: int = island.run().score
	Save.save_game()
	Save.load_game()
	IslandScene.resume_requested = true
	var reopened: Array = await _open()
	var again: IslandScene = reopened[1]
	assert_int(again.run().state.placements.size()).is_equal(placed)
	assert_int(again.run().score).is_equal(score)
	assert_int(again.world.view_count()).is_equal(placed)


func test_a_whole_run_ends_on_the_results() -> void:
	var opened: Array = await _open()
	var runner: GdUnitSceneRunner = opened[0]
	var island: IslandScene = opened[1]
	var player: GreedyPlayer = GreedyPlayer.new(21)
	var guard: int = 0
	while island.mode != IslandScene.Mode.ENDED and guard < 200:
		guard += 1
		if not _place_best(island, player):
			break
		await runner.simulate_frames(1)
	assert_int(island.mode).is_equal(IslandScene.Mode.ENDED)
	assert_bool(island.hud.results.visible).is_true()
	assert_bool(Progress.has_run(Save.data)).is_false()
	assert_str(String(island.run().island.id)).is_equal(String(Islands.FIRSTLIGHT_SKERRY))
	assert_int(Progress.best(Save.data, Islands.FIRSTLIGHT_SKERRY)).is_equal(island.run().score)
	var opened_next: bool = Progress.is_unlocked(Save.data, Islands.WILLOW_HOLM)
	assert_bool(opened_next).is_equal(island.run().suns() >= 1)
	assert_bool(island.hud.results.next_button.visible).is_equal(opened_next)


## A chosen island opens; off the tutorial island no hint ever shows.
func test_a_chosen_island_opens_without_hints() -> void:
	Progress.unlock(Save.data, Islands.BELLROCK)
	IslandScene.island_requested = Islands.BELLROCK
	var opened: Array = await _open()
	var runner: GdUnitSceneRunner = opened[0]
	var island: IslandScene = opened[1]
	assert_str(String(island.run().island.id)).is_equal(String(Islands.BELLROCK))
	assert_bool(island.onboarding.active).is_false()
	assert_str(island.hud.hint_text()).is_empty()
	island.hud.packs.card(0).pressed.emit()
	await runner.simulate_frames(2)
	assert_str(island.hud.hint_text()).is_empty()
	assert_str(Progress.last_island(Save.data)).is_equal(String(Islands.BELLROCK))


func test_scrubbing_and_the_day_move_the_sun() -> void:
	var opened: Array = await _open()
	var runner: GdUnitSceneRunner = opened[0]
	var island: IslandScene = opened[1]
	island.hud.packs.card(0).pressed.emit()
	await runner.simulate_frames(1)
	var start_hour: float = island.clock.hour
	island.controls.hour_requested.emit(1)
	assert_float(island.clock.hour).is_greater(start_hour)
	assert_object(island.world.sky.light.rotation).is_not_equal(Vector3.ZERO)
	island.play_day()
	assert_int(island.mode).is_equal(IslandScene.Mode.DAY)
	island.clock.stop()
	island.clock.day_finished.emit()
	assert_int(island.mode).is_equal(IslandScene.Mode.PLACE)
	assert_int(Progress.stat(Save.data, "days_watched")).is_equal(1)

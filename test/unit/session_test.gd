extends IsolatedSuite
## IslandSession (saving, replay, achievements), Onboarding and PlacementCursor.

var _saved: int = 0


func _persist() -> void:
	_saved += 1


func _fresh_save() -> Dictionary:
	return SaveMigrations.defaults()


func _play(session: IslandSession, places: int) -> void:
	var player: GreedyPlayer = GreedyPlayer.new(5)
	var done: int = 0
	while done < places and session.run.phase != RunState.Phase.ENDED:
		var action: RunAction = (
			RunAction.pick(0)
			if session.run.phase == RunState.Phase.PICK_PACK
			else player.best_move(session.run)
		)
		assert_bool(session.apply(action)).is_true()
		if action.type == RunAction.Type.PLACE:
			done += 1


func test_every_action_is_saved_and_a_resumed_run_is_the_same() -> void:
	var save: Dictionary = _fresh_save()
	var backend: NullBackend = NullBackend.new("")
	var session: IslandSession = IslandSession.start(
		Islands.EMBERHOLLOW, 31, save, backend, _persist
	)
	_play(session, 6)
	assert_int(_saved).is_greater(6)
	assert_bool(Progress.has_run(save)).is_true()
	var copy: Dictionary = JSON.parse_string(JSON.stringify(save))
	var resumed: IslandSession = IslandSession.resume(copy, backend, _persist)
	assert_object(resumed).is_not_null()
	assert_int(resumed.run.score).is_equal(session.run.score)
	assert_int(resumed.run.state.placements.size()).is_equal(6)
	assert_int(resumed.run.week).is_equal(session.run.week)
	assert_that(resumed.run.hand).is_equal(session.run.hand)


func test_resume_without_a_run_or_with_a_broken_one() -> void:
	var save: Dictionary = _fresh_save()
	var backend: NullBackend = NullBackend.new("")
	assert_object(IslandSession.resume(save, backend, _persist)).is_null()
	save["run"] = {"island": "atlantis", "seed": 1, "actions": []}
	assert_object(IslandSession.resume(save, backend, _persist)).is_null()
	assert_bool(Progress.has_run(save)).is_false()


func test_placements_unlock_achievements_and_count_stats() -> void:
	var save: Dictionary = _fresh_save()
	var backend: NullBackend = NullBackend.new("")
	var session: IslandSession = IslandSession.start(
		Islands.EMBERHOLLOW, 3, save, backend, _persist
	)
	_play(session, 2)
	assert_bool(backend.is_achievement_unlocked(Achievements.FIRST_LIGHT)).is_true()
	assert_int(Progress.stat(save, "placements")).is_equal(2)
	session.watched_day()
	assert_int(Progress.stat(save, "days_watched")).is_equal(1)


func test_a_finished_run_records_progress_and_clears_the_saved_run() -> void:
	var save: Dictionary = _fresh_save()
	var backend: NullBackend = NullBackend.new("")
	var session: IslandSession = IslandSession.start(
		Islands.EMBERHOLLOW, 9, save, backend, _persist
	)
	_play(session, 400)
	assert_int(session.run.phase).is_equal(RunState.Phase.ENDED)
	assert_bool(Progress.has_run(save)).is_false()
	assert_int(session.best()).is_equal(session.run.score)
	assert_bool(session.new_best).is_true()
	assert_bool(backend.is_achievement_unlocked(Achievements.FIRST_WEEK)).is_true()


## An endless run keeps its best by first season and opens nothing in the campaign; a
## daily try counts once and waits to be sent to its board.
func test_endless_and_daily_runs_record_their_own_bests() -> void:
	var save: Dictionary = _fresh_save()
	var backend: NullBackend = NullBackend.new("")
	var endless_id: StringName = EndlessIslands.endless_id(Seasons.Season.SUMMER, 8)
	var endless: IslandSession = IslandSession.start(endless_id, 2, save, backend, _persist)
	assert_dict(backend.rich_presence()).is_equal(
		{"steam_display": RichPresence.ENDLESS, "season": "summer", "week": "1"}
	)
	_play(endless, 400)
	assert_int(endless.run.phase).is_equal(RunState.Phase.ENDED)
	assert_bool(endless.new_best).is_true()
	assert_int(endless.best()).is_equal(endless.run.score)
	assert_int(Progress.endless_best(save, Seasons.Season.SUMMER)).is_equal(endless.run.score)
	assert_array(Progress.unlocked(save)).is_equal(["firstlight_skerry"])
	assert_str(Progress.last_island(save)).is_not_equal(String(endless_id))
	var day: StringName = EndlessIslands.daily_id(2027, 3, 1)
	var daily: IslandSession = IslandSession.start(day, 2, save, backend, _persist)
	_play(daily, 3)
	var stored_seed: int = Progress.saved_run(save)["seed"]
	assert_int(stored_seed).is_equal(2)
	_play(daily, 400)
	assert_dict(Progress.daily(save)).is_equal(
		{"day": String(day), "score": daily.run.score, "sent": false}
	)
	assert_bool(Progress.has_run(save)).is_false()


func test_onboarding_shows_each_hint_once_and_one_at_a_time() -> void:
	var save: Dictionary = _fresh_save()
	var onboarding: Onboarding = Onboarding.new(save)
	assert_bool(onboarding.offer(Onboarding.PACK)).is_true()
	assert_bool(onboarding.offer(Onboarding.MOVE)).is_false()
	assert_bool(onboarding.done(Onboarding.MOVE)).is_false()
	assert_bool(onboarding.done(Onboarding.PACK)).is_true()
	assert_bool(onboarding.offer(Onboarding.PACK)).is_false()
	assert_bool(onboarding.offer(Onboarding.ROTATE)).is_true()
	assert_bool(onboarding.placed()).is_true()
	assert_str(onboarding.current).is_empty()
	Progress.reset_hints(save)
	assert_bool(Onboarding.new(save).offer(Onboarding.PACK)).is_true()


func test_cursor_centres_the_footprint_and_caches_the_preview() -> void:
	var run: RunState = RunState.new(AutumnIslands.emberhollow(), 2)
	run.apply(RunAction.pick(0))
	var cursor: PlacementCursor = PlacementCursor.new()
	cursor.building = Buildings.ORCHARD
	cursor.cell = Vector2i(15, 15)
	assert_object(cursor.origin(run)).is_equal(Vector2i(15, 15))
	cursor.building = Buildings.VINEYARD
	assert_object(cursor.origin(run)).is_equal(Vector2i(15, 15))
	cursor.building = Buildings.COTTAGE
	assert_bool(cursor.refresh(run)).is_true()
	assert_bool(cursor.refresh(run)).is_false()
	cursor.turn(1)
	assert_bool(cursor.refresh(run)).is_true()
	assert_int(cursor.rotation).is_equal(1)
	cursor.turn(-2)
	assert_int(cursor.rotation).is_equal(3)
	cursor.cell = Vector2i(0, 0)
	cursor.refresh(run)
	assert_bool(cursor.preview.valid).is_false()
	assert_object(cursor.ghost_placement(run)).is_not_null()


## Only the tutorial island gives hints.
func test_onboarding_is_quiet_off_the_tutorial_island() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	var quiet: Onboarding = Onboarding.new(data, false)
	assert_bool(quiet.offer(Onboarding.PACK)).is_false()
	assert_bool(Progress.hint_seen(data, Onboarding.PACK)).is_false()
	var teaching: Onboarding = Onboarding.new(data, true)
	assert_bool(teaching.offer(Onboarding.PACK)).is_true()

extends IsolatedSuite
## Achievements, AchievementRules, RichPresence, the demo's islands (Islands.DEMO with
## Progress) and the Steamworks files made by tools/steam_files.py.


func after_test() -> void:
	super()
	Islands.demo_only = false


func test_progress_earns_the_season_and_campaign_achievements() -> void:
	var save: Dictionary = SaveMigrations.defaults()
	assert_array(AchievementRules.progress(save)).is_empty()
	for id: StringName in [Islands.FIRSTLIGHT_SKERRY, Islands.WILLOW_HOLM, Islands.BELLROCK]:
		Progress.record_run(save, String(id), 200, 1)
	var earned: Array[String] = AchievementRules.progress(save)
	assert_array(earned).contains_exactly_in_any_order([Achievements.ONE_SUN, Achievements.SPRING])
	for id: StringName in Islands.CAMPAIGN:
		Progress.record_run(save, String(id), 400, 3)
	Progress.add_stat(save, "placements", Achievements.HUNDRED)
	earned = AchievementRules.progress(save)
	for id: String in [
		Achievements.THREE_SUNS,
		Achievements.SUMMER,
		Achievements.AUTUMN,
		Achievements.WINTER,
		Achievements.YEAR_TURNED,
		Achievements.EVERY_SUN,
		Achievements.HUNDRED_ROOFS,
	]:
		assert_array(earned).contains([id])


func test_actions_earn_first_light_first_week_and_a_bright_idea() -> void:
	var save: Dictionary = SaveMigrations.defaults()
	var run: RunState = RunState.new(Islands.by_id(Islands.EMBERHOLLOW), 4)
	run.apply(RunAction.pick(0))
	var player: GreedyPlayer = GreedyPlayer.new(5)
	var seen: Dictionary[String, bool] = {}
	while run.phase != RunState.Phase.ENDED:
		var week: int = run.week
		var action: RunAction = (
			RunAction.pick(0) if run.phase == RunState.Phase.PICK_PACK else player.best_move(run)
		)
		run.apply(action)
		for id: String in AchievementRules.after_action(run, action, week, save):
			seen[id] = true
		if action.type == RunAction.Type.PLACE:
			var big: bool = run.last_preview.delta >= Achievements.BRIGHT_IDEA_POINTS
			(
				assert_bool(
					AchievementRules.after_action(run, action, week, save).has(
						Achievements.BRIGHT_IDEA
					)
				)
				. is_equal(big)
			)
	assert_bool(seen.has(Achievements.FIRST_LIGHT)).is_true()
	assert_bool(seen.has(Achievements.FIRST_WEEK)).is_true()
	assert_bool(seen.has(Achievements.DAILY)).is_false()


## Sun goals count on campaign islands only; a long endless run sees the year turn.
func test_endless_runs_earn_no_suns_but_the_whole_year() -> void:
	var save: Dictionary = SaveMigrations.defaults()
	var run: RunState = RunState.new(
		Islands.by_id(EndlessIslands.endless_id(Seasons.Season.SPRING, 3)), 1
	)
	run.week = Achievements.YEAR_WEEKS - 1
	run.score = 5000
	var earned: Array[String] = AchievementRules.after_action(run, RunAction.undo(), 0, save)
	assert_array(earned).contains([Achievements.WHOLE_YEAR, Achievements.FIRST_WEEK])
	assert_array(earned).not_contains([Achievements.ONE_SUN, Achievements.THREE_SUNS])


func test_rich_presence_names_a_token_and_its_keys() -> void:
	assert_dict(RichPresence.menu()).is_equal({"steam_display": RichPresence.MENU})
	var campaign: Dictionary[String, String] = RichPresence.for_run(
		IslandDef.Mode.CAMPAIGN, Islands.EMBERHOLLOW, Seasons.Season.AUTUMN, 3
	)
	assert_dict(campaign).is_equal(
		{
			"steam_display": RichPresence.CAMPAIGN,
			"island": "emberhollow",
			"season": "autumn",
			"week": "3"
		}
	)
	var daily: Dictionary[String, String] = RichPresence.for_run(
		IslandDef.Mode.DAILY, &"daily_20270101", Seasons.Season.WINTER, 1
	)
	assert_str(daily["steam_display"]).is_equal(RichPresence.DAILY)
	assert_bool(daily.has("island")).is_false()


## The localization file Steam reads has every token the game names, in both languages.
func test_the_rich_presence_file_has_every_token() -> void:
	var text: String = FileAccess.get_file_as_string("res://ci/steam/rich_presence.vdf")
	assert_str(text).contains('"english"').contains('"slovak"')
	var tokens: Array[String] = RichPresence.TOKENS.duplicate()
	for id: StringName in Islands.CAMPAIGN:
		tokens.append("#Island_%s" % id)
	for word: String in EndlessIslands.SEASON_WORDS.values():
		tokens.append("#Season_%s" % word)
	for token: String in tokens:
		assert_int(text.count('"%s"' % token)).is_equal(2)


func test_the_action_manifest_names_every_pad_action() -> void:
	var text: String = FileAccess.get_file_as_string("res://ci/steam/game_actions.vdf")
	for action: String in ["place", "rotate", "undo", "timelapse", "pause", "ui_accept"]:
		assert_str(text).contains('"%s" "#Action_%s"' % [action, action])


## The demo plays its three islands one after the other; its save opens the full game's
## next island when it is carried over.
func test_the_demo_plays_its_own_islands() -> void:
	var save: Dictionary = SaveMigrations.defaults()
	Islands.demo_only = true
	assert_str(String(Islands.next_of(Islands.WILLOW_HOLM))).is_equal("emberhollow")
	assert_str(String(Islands.next_of(Islands.EMBERHOLLOW))).is_empty()
	Progress.record_run(save, String(Islands.FIRSTLIGHT_SKERRY), 120, 1)
	Progress.record_run(save, String(Islands.WILLOW_HOLM), 160, 1)
	assert_bool(Progress.is_unlocked(save, String(Islands.EMBERHOLLOW))).is_true()
	assert_bool(Progress.is_unlocked(save, String(Islands.BELLROCK))).is_false()
	Islands.demo_only = false
	assert_bool(Progress.is_unlocked(save, String(Islands.BELLROCK))).is_true()
	assert_bool(Progress.is_unlocked(save, String(Islands.EMBERHOLLOW))).is_true()

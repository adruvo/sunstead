extends IsolatedSuite
## Leaderboards through PlatformBackend: NullBackend (the player's own score only),
## FixtureBoards (a test board with other players), SteamBackend over FakeSteam,
## LeaderboardEntry, DailyBoard and the endless and daily records of Progress.

const DAY: StringName = &"daily_20270104"

var _received: Array = []
var _submitted: Array = []
var _persisted: int = 0


func before_test() -> void:
	super()
	_received.clear()
	_submitted.clear()
	_persisted = 0


func _listen(backend: PlatformBackend) -> void:
	backend.leaderboard_received.connect(
		func(board: String, entries: Array[LeaderboardEntry], ok: bool) -> void:
			_received.append([board, entries, ok])
	)
	backend.score_submitted.connect(
		func(board: String, ok: bool, rank: int) -> void: _submitted.append([board, ok, rank])
	)


func _persist() -> void:
	_persisted += 1


func _fixture_with_rivals() -> FixtureBoards:
	var backend: FixtureBoards = FixtureBoards.new()
	for index: int in 9:
		backend.add_score("board", "rival_%d" % index, "Rival %d" % index, 100 * index)
	return backend


func test_the_base_backend_answers_with_failure() -> void:
	var base: PlatformBackend = PlatformBackend.new()
	_listen(base)
	base.submit_score("board", 5)
	base.fetch_top("board")
	base.fetch_around_player("board")
	base.fetch_friends("board")
	assert_array(_submitted).is_equal([["board", false, 0]])
	assert_int(_received.size()).is_equal(3)
	for answer: Array in _received:
		assert_bool(answer[2]).is_false()


## Offline nobody else is on a board: every view is the player's own best, unnamed (the
## list calls it "You"), and the backend says its boards are not online.
func test_null_backend_boards_hold_the_player_alone() -> void:
	var backend: NullBackend = NullBackend.new("")
	backend.initialize()
	_listen(backend)
	assert_bool(backend.has_online_boards()).is_false()
	backend.fetch_top("board")
	var before: Array[LeaderboardEntry] = _received[0][1]
	assert_int(before.size()).is_equal(0)
	backend.submit_score("board", 450)
	backend.submit_score("board", 10)
	assert_array(_submitted).is_equal([["board", true, 1], ["board", true, 1]])
	backend.fetch_top("board", 3)
	backend.fetch_around_player("board", 1, 1)
	backend.fetch_friends("board")
	for answer: Array in _received.slice(1):
		var rows: Array[LeaderboardEntry] = answer[1]
		assert_int(rows.size()).is_equal(1)
		assert_int(rows[0].score).is_equal(450)
		assert_bool(rows[0].is_local_player).is_true()
		assert_str(rows[0].player_name).is_empty()


## A file from before the change kept rows of other names; only the player's row is read.
func test_null_backend_drops_foreign_rows_of_an_old_file() -> void:
	var path: String = create_temp_dir("old_boards").path_join("platform.json")
	var old: Dictionary = {
		"boards":
		{
			"daily_x":
			[
				{"id": "rival_1", "name": "Marta", "score": 412, "details": []},
				{"id": "local", "name": "Player", "score": 222, "details": []},
			]
		}
	}
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	var backend: NullBackend = NullBackend.new(path)
	backend.initialize()
	_listen(backend)
	backend.fetch_top("daily_x")
	var rows: Array[LeaderboardEntry] = _received[0][1]
	assert_int(rows.size()).is_equal(1)
	assert_int(rows[0].score).is_equal(222)
	backend.shutdown()
	assert_str(FileAccess.get_file_as_string(path)).not_contains("Marta")


func test_fixture_boards_rank_keep_best_and_answer_views() -> void:
	var backend: FixtureBoards = _fixture_with_rivals()
	_listen(backend)
	backend.submit_score("board", 450)
	assert_array(_submitted).is_equal([["board", true, 5]])
	backend.submit_score("board", 10)
	assert_int(_submitted[1][2]).is_equal(5)
	backend.fetch_top("board", 3)
	var top: Array[LeaderboardEntry] = _received[0][1]
	assert_int(top.size()).is_equal(3)
	assert_int(top[0].score).is_equal(800)
	assert_int(top[0].rank).is_equal(1)
	backend.fetch_around_player("board", 1, 1)
	var around: Array[LeaderboardEntry] = _received[1][1]
	(
		assert_array(around.map(func(entry: LeaderboardEntry) -> int: return entry.rank))
		. is_equal([4, 5, 6])
	)
	assert_bool(around[1].is_local_player).is_true()
	backend.fetch_friends("board")
	var friends: Array[LeaderboardEntry] = _received[2][1]
	assert_int(friends.size()).is_equal(1)
	assert_int(friends[0].score).is_equal(450)


func test_null_backend_boards_persist() -> void:
	var path: String = create_temp_dir("boards").path_join("platform.json")
	var backend: NullBackend = NullBackend.new(path)
	backend.initialize()
	backend.submit_score("board", 77, PackedInt32Array([3]))
	var again: NullBackend = NullBackend.new(path)
	again.initialize()
	_listen(again)
	again.fetch_top("board")
	var rows: Array[LeaderboardEntry] = _received[0][1]
	assert_int(rows[0].score).is_equal(77)
	assert_that(rows[0].details).is_equal(PackedInt32Array([3]))


func test_leaderboard_entry_create() -> void:
	var entry: LeaderboardEntry = LeaderboardEntry.create(3, "id", "Ada", 99, true)
	assert_int(entry.rank).is_equal(3)
	assert_str(entry.player_name).is_equal("Ada")
	assert_int(entry.score).is_equal(99)
	assert_bool(entry.is_local_player).is_true()


func test_steam_backend_finds_the_board_once_and_queues_requests() -> void:
	var steam: FakeSteam = FakeSteam.new()
	var backend: SteamBackend = SteamBackend.new(steam, 480)
	backend.initialize()
	_listen(backend)
	backend.submit_score("daily_x", 120)
	backend.fetch_top("daily_x", 5)
	backend.fetch_friends("daily_x")
	for step: int in 8:
		backend.tick()
	assert_array(_submitted).is_equal([["daily_x", true, 1]])
	assert_int(_received.size()).is_equal(2)
	var top: Array[LeaderboardEntry] = _received[0][1]
	assert_int(top[0].score).is_equal(120)
	assert_bool(top[0].is_local_player).is_true()
	assert_str(top[0].player_name).is_equal("Fake Player")
	var finds: int = 0
	for made: String in steam.calls:
		if made.begins_with("findOrCreate:daily_x"):
			finds += 1
	assert_int(finds).is_equal(1)
	assert_int(steam.board_sorts["daily_x"]).is_equal(SteamBackend.SORT_DESCENDING)
	assert_array(Array(steam.calls)).contains(["download:1:5:0", "download:1:100:2"])


func test_steam_backend_fails_cleanly_when_boards_are_unreachable() -> void:
	var steam: FakeSteam = FakeSteam.new()
	steam.boards_reachable = false
	var backend: SteamBackend = SteamBackend.new(steam, 480)
	backend.initialize()
	_listen(backend)
	backend.submit_score("daily_x", 120)
	backend.fetch_around_player("daily_x")
	for step: int in 6:
		backend.tick()
	assert_array(_submitted).is_equal([["daily_x", false, 0]])
	assert_bool(_received[0][2]).is_false()
	var unready: SteamBackend = SteamBackend.new(steam, 480)
	_listen(unready)
	unready.fetch_top("daily_x")
	assert_bool(_received[1][2]).is_false()


func test_daily_board_sends_once_marks_sent_and_answers_views() -> void:
	var save: Dictionary = SaveMigrations.defaults()
	var backend: FixtureBoards = _fixture_with_rivals()
	var board: DailyBoard = DailyBoard.new(backend, save, _persist, &"board")
	board.received.connect(
		func(view: DailyBoard.View, entries: Array[LeaderboardEntry], ok: bool) -> void:
			_received.append([view, entries.size(), ok])
	)
	board.submitted.connect(func(ok: bool, rank: int) -> void: _submitted.append([ok, rank]))
	assert_bool(board.send_pending()).is_false()
	Progress.record_daily(save, &"board", 350)
	assert_bool(board.send_pending()).is_true()
	assert_array(_submitted).is_equal([[true, 6]])
	assert_bool(Progress.daily(save)["sent"]).is_true()
	assert_int(_persisted).is_equal(1)
	assert_bool(board.send_pending()).is_false()
	board.fetch(DailyBoard.View.TOP)
	board.fetch(DailyBoard.View.AROUND)
	board.fetch(DailyBoard.View.FRIENDS)
	(
		assert_array(_received)
		. is_equal(
			[
				[DailyBoard.View.TOP, DailyBoard.TOP_ROWS, true],
				[DailyBoard.View.AROUND, 7, true],
				[DailyBoard.View.FRIENDS, 1, true],
			]
		)
	)
	board.close()
	backend.fetch_top("board")
	assert_int(_received.size()).is_equal(3)


func test_daily_board_keeps_an_unsent_score_pending() -> void:
	var save: Dictionary = SaveMigrations.defaults()
	var steam: FakeSteam = FakeSteam.new()
	steam.boards_reachable = false
	var backend: SteamBackend = SteamBackend.new(steam, 480)
	backend.initialize()
	Progress.record_daily(save, DAY, 200)
	var board: DailyBoard = DailyBoard.new(backend, save, _persist, DAY)
	board.submitted.connect(func(ok: bool, rank: int) -> void: _submitted.append([ok, rank]))
	assert_bool(board.send_pending()).is_true()
	for step: int in 4:
		backend.tick()
	assert_array(_submitted).is_equal([[false, 0]])
	assert_bool(Progress.daily(save)["sent"]).is_false()
	steam.boards_reachable = true
	assert_bool(board.send_pending()).is_true()
	for step: int in 6:
		backend.tick()
	assert_bool(Progress.daily(save)["sent"]).is_true()


func test_today_is_a_daily_id_and_the_next_day_is_near() -> void:
	assert_bool(EndlessIslands.is_daily(DailyBoard.today())).is_true()
	assert_object(Islands.by_id(DailyBoard.today())).is_not_null()
	assert_int(DailyBoard.seconds_to_next_day()).is_between(1, 86400)


func test_progress_keeps_endless_bests_by_first_season() -> void:
	var save: Dictionary = SaveMigrations.defaults()
	assert_bool(Progress.record_endless(save, Seasons.Season.WINTER, 120)).is_true()
	assert_bool(Progress.record_endless(save, Seasons.Season.WINTER, 90)).is_false()
	assert_int(Progress.endless_best(save, Seasons.Season.WINTER)).is_equal(120)
	assert_int(Progress.endless_best(save, Seasons.Season.SPRING)).is_equal(0)
	assert_array(Progress.unlocked(save)).not_contains(["endless_winter_1"])


## Leaving an open daily try counts it with the score it had; other runs just end.
func test_leaving_a_daily_try_counts_it() -> void:
	var save: Dictionary = SaveMigrations.defaults()
	var none: Array[Dictionary] = []
	Progress.set_run(save, String(DAY), 3, none, 140)
	Progress.leave_run(save)
	assert_bool(Progress.has_run(save)).is_false()
	assert_dict(Progress.daily(save)).is_equal({"day": String(DAY), "score": 140, "sent": false})
	Progress.mark_daily_sent(save, DAY)
	assert_bool(Progress.daily(save)["sent"]).is_true()
	Progress.set_run(save, "endless_spring_4", 3, none, 300)
	Progress.leave_run(save)
	assert_int(Progress.daily(save)["score"]).is_equal(140)
	assert_bool(Progress.has_run(save)).is_false()


## LeaderboardList shows rows, a note while loading, when empty and when offline.
func test_leaderboard_list_shows_rows_and_states() -> void:
	var list: LeaderboardList = auto_free(LeaderboardList.new())
	list.rows_shown = 2
	add_child(list)
	var entries: Array[LeaderboardEntry] = [
		LeaderboardEntry.create(1, "a", "Ada", 90, false),
		LeaderboardEntry.create(2, "b", "", 80, true),
		LeaderboardEntry.create(3, "c", "Cy", 70, false),
	]
	list.show_entries(entries)
	assert_int(list.row_count()).is_equal(2)
	assert_str(list.shown_names()[0]).is_equal("Ada")
	entries[1].is_local_player = false
	entries[2].is_local_player = true
	list.show_entries(entries)
	assert_array(list.shown_names()).is_equal(["BOARD_SOMEONE", "Cy"])
	entries[1].is_local_player = true
	entries[2].is_local_player = false
	list.show_entries(entries)
	assert_array(list.shown_names()).is_equal(["Ada", "BOARD_YOU"])
	list.show_state(LeaderboardList.State.FAILED)
	assert_int(list.row_count()).is_equal(0)
	list.show_entries([] as Array[LeaderboardEntry])
	assert_int(list.row_count()).is_equal(0)

extends IsolatedSuite

var _steam: FakeSteam


func before_test() -> void:
	super()
	_steam = FakeSteam.new()


func _backend() -> SteamBackend:
	return SteamBackend.new(_steam, 480)


func _pump(backend: SteamBackend, rounds: int = 6) -> void:
	for index: int in rounds:
		backend.tick()


func _ready_backend() -> SteamBackend:
	var backend: SteamBackend = _backend()
	backend.initialize()
	return backend


func test_initialize_gives_the_identity() -> void:
	var backend: SteamBackend = _backend()
	assert_bool(backend.initialize()).is_true()
	assert_array(_steam.init_app_ids).is_equal([480])
	assert_str(backend.backend_name()).is_equal("steam")
	assert_str(backend.player_id()).is_equal(str(FakeSteam.STEAM_ID))
	assert_str(backend.player_name()).is_equal("Fake Player")


func test_init_app_id_is_left_to_steam_when_steam_started_the_game() -> void:
	assert_int(SteamBackend.init_app_id(480, "")).is_equal(480)
	assert_int(SteamBackend.init_app_id(480, "2000000")).is_equal(0)
	assert_int(SteamBackend.init_app_id(480, "junk")).is_equal(480)
	assert_int(SteamBackend.init_app_id(480)).is_between(0, 480)


func test_initialize_fails_when_steam_is_not_running() -> void:
	_steam.init_status = 2
	var backend: SteamBackend = _backend()
	assert_bool(backend.initialize()).is_false()
	assert_bool(SteamBackend.new(null, 480).initialize()).is_false()


func test_calls_before_init_are_safe() -> void:
	var backend: SteamBackend = _backend()
	assert_bool(backend.unlock_achievement("A")).is_false()
	assert_bool(backend.is_achievement_unlocked("A")).is_false()
	assert_bool(backend.set_stat_int("s", 1)).is_false()
	assert_bool(backend.set_stat_float("s", 1.0)).is_false()
	assert_int(backend.get_stat_int("s")).is_equal(0)
	assert_float(backend.get_stat_float("s")).is_equal(0.0)
	assert_bool(backend.store_stats()).is_false()
	assert_bool(backend.owns_dlc(5)).is_false()
	assert_str(backend.player_name()).is_equal("")
	backend.tick()
	backend.shutdown()
	assert_bool(backend.clear_achievement("A")).is_false()
	assert_bool(backend.open_store_page()).is_false()
	assert_bool(backend.set_rich_presence("status", "x")).is_false()
	backend.clear_rich_presence()
	assert_int(_steam.callbacks_run).is_equal(0)


func test_achievements_and_stats() -> void:
	var backend: SteamBackend = _ready_backend()
	assert_bool(backend.unlock_achievement("ACH")).is_true()
	assert_bool(backend.is_achievement_unlocked("ACH")).is_true()
	assert_bool(backend.is_achievement_unlocked("OTHER")).is_false()
	backend.set_stat_int("runs", 3)
	assert_int(backend.add_stat_int("runs", 2)).is_equal(5)
	backend.set_stat_float("time", 0.5)
	assert_float(backend.get_stat_float("time")).is_equal(0.5)
	assert_bool(backend.store_stats()).is_true()
	assert_bool(backend.clear_achievement("ACH")).is_true()
	assert_bool(backend.is_achievement_unlocked("ACH")).is_false()
	backend.shutdown()
	backend.shutdown()
	assert_int(_steam.calls.count("storeStats")).is_equal(2)
	assert_bool(_steam.shut_down).is_true()
	assert_int(_steam.calls.count("steamShutdown")).is_equal(1)


func test_tick_runs_callbacks() -> void:
	var backend: SteamBackend = _ready_backend()
	var before: int = _steam.callbacks_run
	backend.tick()
	backend.tick()
	assert_int(_steam.callbacks_run).is_equal(before + 2)


func test_dlc_ownership() -> void:
	_steam.dlc = [777]
	var backend: SteamBackend = _ready_backend()
	assert_bool(backend.owns_dlc(777)).is_true()
	assert_bool(backend.owns_dlc(778)).is_false()
	assert_bool(backend.owns_dlc(0)).is_false()


func test_store_page_uses_overlay_or_browser() -> void:
	var opened: Array[String] = []
	var backend: SteamBackend = _ready_backend()
	backend.open_url = func(url: String) -> void: opened.append(url)
	assert_bool(backend.open_store_page()).is_true()
	assert_array(opened).is_equal(["https://store.steampowered.com/app/480"])
	_steam.overlay_enabled = true
	assert_bool(backend.open_store_page(1234)).is_true()
	assert_bool(_steam.calls.has("overlayStore:1234:0")).is_true()
	assert_int(opened.size()).is_equal(1)


func test_rich_presence() -> void:
	var backend: SteamBackend = _ready_backend()
	assert_bool(backend.set_rich_presence("status", "In a run")).is_true()
	assert_str(_steam.rich_presence["status"]).is_equal("In a run")
	backend.clear_rich_presence()
	assert_dict(_steam.rich_presence).is_empty()

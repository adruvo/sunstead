extends IsolatedSuite

var _path: String


func before_test() -> void:
	super()
	_path = create_temp_dir("null_backend").path_join("platform.json")
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _backend(path: String = "") -> NullBackend:
	var backend: NullBackend = NullBackend.new(path)
	backend.initialize()
	return backend


func test_base_interface_is_inert() -> void:
	var base: PlatformBackend = PlatformBackend.new()
	assert_bool(base.initialize()).is_false()
	assert_str(base.backend_name()).is_equal("base")
	assert_bool(base.unlock_achievement("A")).is_false()
	assert_bool(base.is_achievement_unlocked("A")).is_false()
	assert_int(base.add_stat_int("s", 3)).is_equal(3)
	assert_float(base.get_stat_float("s")).is_equal(0.0)
	assert_bool(base.set_stat_float("s", 1.0)).is_false()
	assert_bool(base.store_stats()).is_false()
	assert_bool(base.owns_dlc(1)).is_false()
	assert_str(base.player_id() + base.player_name()).is_equal("")
	assert_bool(base.open_store_page()).is_false()
	assert_bool(base.set_rich_presence("a", "b")).is_false()
	base.tick()
	base.clear_rich_presence()
	base.shutdown()


func test_identity() -> void:
	var backend: NullBackend = _backend()
	assert_str(backend.backend_name()).is_equal("null")
	assert_str(backend.player_id()).is_equal(NullBackend.LOCAL_PLAYER_ID)
	assert_str(backend.player_name()).is_equal("Player")


func test_achievements_and_stats() -> void:
	var backend: NullBackend = _backend()
	assert_bool(backend.is_achievement_unlocked("ACH")).is_false()
	assert_bool(backend.unlock_achievement("ACH")).is_true()
	assert_bool(backend.is_achievement_unlocked("ACH")).is_true()
	assert_int(backend.get_stat_int("runs")).is_equal(0)
	backend.set_stat_int("runs", 4)
	assert_int(backend.add_stat_int("runs", 2)).is_equal(6)
	backend.set_stat_float("time", 1.5)
	assert_float(backend.get_stat_float("time")).is_equal(1.5)
	assert_bool(backend.store_stats()).is_true()


func test_dlc_is_not_owned_unless_set() -> void:
	var backend: NullBackend = _backend()
	assert_bool(backend.owns_dlc(123)).is_false()
	backend.set_dlc_owned(123, true)
	assert_bool(backend.owns_dlc(123)).is_true()


func test_everything_persists_to_json() -> void:
	var backend: NullBackend = _backend(_path)
	backend.local_player_name = "Ada"
	backend.unlock_achievement("ACH")
	backend.set_stat_int("runs", 9)
	backend.set_stat_float("time", 2.5)
	backend.shutdown()
	var again: NullBackend = _backend(_path)
	assert_str(again.player_name()).is_equal("Ada")
	assert_bool(again.is_achievement_unlocked("ACH")).is_true()
	assert_int(again.get_stat_int("runs")).is_equal(9)
	assert_float(again.get_stat_float("time")).is_equal(2.5)


func test_broken_storage_file_is_ignored() -> void:
	for content: String in ["][ not json", '{"stats": 5, "achievements": []}']:
		var file: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
		file.store_string(content)
		file.close()
		assert_int(_backend(_path).get_stat_int("runs")).is_equal(0)


func test_store_page_and_rich_presence_are_local() -> void:
	var backend: NullBackend = _backend()
	assert_bool(backend.open_store_page()).is_false()
	assert_bool(backend.set_rich_presence("status", "Menu")).is_true()
	assert_str(backend.rich_presence()["status"]).is_equal("Menu")
	backend.clear_rich_presence()
	assert_dict(backend.rich_presence()).is_empty()

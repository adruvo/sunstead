extends IsolatedSuite

const FIXTURES: String = "res://test/fixtures/saves/"

var _dir: String
var _path: String


func before_test() -> void:
	super()
	_dir = create_temp_dir("save_store")
	_path = _dir.path_join("save.json")
	SaveStore.new(_path).delete_all()


func _store_with(fixture: String) -> SaveStore:
	DirAccess.copy_absolute(FIXTURES + fixture, _path)
	return SaveStore.new(_path)


func _best(data: Dictionary) -> int:
	var island: Dictionary = Progress.island(data, "emberhollow")
	return island["best"]


func _read_json(file_path: String) -> Dictionary:
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file_path))
	return parsed


func test_missing_file_gives_defaults() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.NEW)
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)


## A v1 file loads through the migration and keeps everything it held.
func test_fixture_v1_loads_migrated_and_unchanged() -> void:
	var store: SaveStore = _store_with("v1.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	assert_bool(Progress.is_unlocked(data, "emberhollow")).is_true()
	assert_dict(Progress.island(data, "emberhollow")).is_equal({"best": 182, "suns": 1, "runs": 3})
	assert_int(Progress.stat(data, "placements")).is_equal(57)
	assert_bool(Progress.hint_seen(data, "first_move")).is_true()
	var run: Dictionary = Progress.saved_run(data)
	assert_int(run["seed"]).is_equal(41)
	var actions: Array = run["actions"]
	assert_int(actions.size()).is_equal(2)


func test_every_version_has_a_fixture() -> void:
	for version: int in range(1, SaveMigrations.CURRENT_VERSION + 1):
		assert_bool(FileAccess.file_exists(FIXTURES + "v%d.json" % version)).is_true()


func test_round_trip() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = SaveMigrations.defaults()
	Progress.record_run(data, "emberhollow", 12, 0)
	assert_int(store.save_data(data)).is_equal(OK)
	var loaded: Dictionary = SaveStore.new(_path).load_data()
	assert_int(_best(loaded)).is_equal(12)
	assert_bool(FileAccess.file_exists(store.temp_path())).is_false()


func test_save_writes_current_version_even_if_data_says_otherwise() -> void:
	var store: SaveStore = SaveStore.new(_path)
	store.save_data({"version": 0, "stats": {"placements": 3}})
	assert_int(SaveMigrations.version_of(_read_json(_path))).is_equal(
		SaveMigrations.CURRENT_VERSION
	)


func test_second_save_keeps_previous_as_backup() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = SaveMigrations.defaults()
	Progress.record_run(data, "emberhollow", 1, 0)
	store.save_data(data)
	assert_bool(FileAccess.file_exists(store.backup_path())).is_false()
	Progress.record_run(data, "emberhollow", 2, 0)
	store.save_data(data)
	assert_int(_best(_read_json(store.backup_path()))).is_equal(1)
	assert_int(_best(store.load_data())).is_equal(2)


func test_corrupt_main_recovers_from_backup() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = SaveMigrations.defaults()
	Progress.record_run(data, "emberhollow", 7, 0)
	store.save_data(data)
	Progress.record_run(data, "emberhollow", 8, 0)
	store.save_data(data)
	DirAccess.copy_absolute(FIXTURES + "corrupt.json", _path)
	var loaded: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RECOVERED_FROM_BACKUP)
	assert_int(_best(loaded)).is_equal(7)
	assert_bool(FileAccess.file_exists(store.corrupt_path())).is_true()
	assert_bool(FileAccess.file_exists(_path)).is_false()


func test_corrupt_main_without_backup_resets() -> void:
	var store: SaveStore = _store_with("corrupt.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_CORRUPT)
	assert_int(_best(data)).is_equal(0)
	assert_bool(FileAccess.file_exists(store.corrupt_path())).is_true()


func test_non_object_json_counts_as_corrupt() -> void:
	var store: SaveStore = _store_with("not_object.json")
	store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_CORRUPT)


func test_empty_file_counts_as_corrupt() -> void:
	FileAccess.open(_path, FileAccess.WRITE).close()
	var store: SaveStore = SaveStore.new(_path)
	store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_CORRUPT)


func test_missing_main_uses_backup() -> void:
	DirAccess.copy_absolute(FIXTURES + "v1.json", _path + ".bak")
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RECOVERED_FROM_BACKUP)
	assert_int(_best(data)).is_equal(182)


func test_newer_version_is_set_aside_not_destroyed() -> void:
	var store: SaveStore = _store_with("newer.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_NEWER_VERSION)
	assert_int(_best(data)).is_equal(0)
	assert_int(SaveMigrations.version_of(_read_json(store.newer_path()))).is_equal(99)


func test_save_creates_missing_directory() -> void:
	var nested: SaveStore = SaveStore.new(_dir.path_join("deep/er/save.json"))
	assert_int(nested.save_data(SaveMigrations.defaults())).is_equal(OK)
	assert_bool(FileAccess.file_exists(nested.path)).is_true()
	nested.delete_all()


func test_delete_all_removes_every_file() -> void:
	var store: SaveStore = SaveStore.new(_path)
	store.save_data(SaveMigrations.defaults())
	store.save_data(SaveMigrations.defaults())
	store.delete_all()
	assert_bool(FileAccess.file_exists(_path)).is_false()
	assert_bool(FileAccess.file_exists(store.backup_path())).is_false()

extends GdUnitTestSuite


func test_defaults_are_current_version() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_bool(SaveMigrations.can_migrate(data)).is_true()
	assert_dict(Progress.island(data, "emberhollow")).is_equal({"best": 0, "suns": 0, "runs": 0})
	assert_bool(Progress.has_run(data)).is_false()


func test_defaults_are_fresh_copies() -> void:
	var first: Dictionary = SaveMigrations.defaults()
	Progress.mark_hint(first, "pack_choice")
	assert_bool(Progress.hint_seen(SaveMigrations.defaults(), "pack_choice")).is_false()


func test_version_of_handles_json_numbers_and_garbage() -> void:
	assert_int(SaveMigrations.version_of({"version": 1.0})).is_equal(1)
	assert_int(SaveMigrations.version_of({"version": 1})).is_equal(1)
	assert_int(SaveMigrations.version_of({"version": 1.5})).is_equal(0)
	assert_int(SaveMigrations.version_of({"version": "1"})).is_equal(0)
	assert_int(SaveMigrations.version_of({})).is_equal(0)


func test_current_version_is_kept_and_missing_keys_filled() -> void:
	var source: Dictionary = {"version": 1.0, "stats": {"placements": 9}, "extra": "kept"}
	var data: Dictionary = SaveMigrations.migrate(source)
	assert_int(SaveMigrations.version_of(data)).is_equal(1)
	assert_int(Progress.stat(data, "placements")).is_equal(9)
	assert_int(Progress.stat(data, "days_watched")).is_equal(0)
	assert_str(str(data["extra"])).is_equal("kept")
	assert_bool(data.has("hints_seen")).is_true()
	assert_bool(source.has("hints_seen")).is_false()


func test_values_of_the_wrong_type_are_replaced() -> void:
	var data: Dictionary = SaveMigrations.migrate(
		{"version": 1, "progress": "lost", "run": [], "hints_seen": {}, "stats": 5}
	)
	assert_bool(data["progress"] is Dictionary).is_true()
	assert_bool(data["run"] is Dictionary).is_true()
	assert_bool(data["hints_seen"] is Array).is_true()
	assert_int(Progress.stat(data, "placements")).is_equal(0)


func test_json_floats_count_as_numbers() -> void:
	var data: Dictionary = SaveMigrations.migrate(
		{"version": 1, "stats": {"placements": 4.0, "days_watched": 2.0}}
	)
	assert_int(Progress.stat(data, "placements")).is_equal(4)
	assert_int(Progress.stat(data, "days_watched")).is_equal(2)


func test_unknown_versions_are_rejected() -> void:
	assert_dict(SaveMigrations.migrate({"version": 99})).is_empty()
	assert_dict(SaveMigrations.migrate({"version": 0})).is_empty()
	assert_dict(SaveMigrations.migrate({"score": 5})).is_empty()
	assert_bool(SaveMigrations.can_migrate({"version": 99})).is_false()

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
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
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


## v1 (the slice) to v2 (the campaign): the first island opens, Emberhollow stays open
## because it was played, everything else is kept.
func test_v1_save_opens_the_campaign_and_keeps_emberhollow() -> void:
	var text: String = FileAccess.get_file_as_string("res://test/fixtures/saves/v1.json")
	var parsed: Variant = JSON.parse_string(text)
	assert_bool(parsed is Dictionary).is_true()
	var source: Dictionary = parsed
	var data: Dictionary = SaveMigrations.migrate(source)
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_array(Progress.unlocked(data)).contains_exactly(["firstlight_skerry", "emberhollow"])
	assert_str(Progress.last_island(data)).is_equal("emberhollow")
	assert_int(Progress.best(data, "emberhollow")).is_equal(182)
	assert_bool(Progress.has_run(data)).is_true()
	assert_int(Progress.stat(data, "placements")).is_equal(57)


## A v1 save that never played opens only the first island.
func test_fresh_v1_save_opens_only_the_first_island() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 1, "progress": {"islands": {}}})
	assert_array(Progress.unlocked(data)).contains_exactly(["firstlight_skerry"])


## The v2 fixture is read as it is.
func test_v2_save_reads_as_it_is() -> void:
	var text: String = FileAccess.get_file_as_string("res://test/fixtures/saves/v2.json")
	var parsed: Variant = JSON.parse_string(text)
	var source: Dictionary = parsed
	var data: Dictionary = SaveMigrations.migrate(source)
	assert_array(Progress.unlocked(data)).contains_exactly(
		["firstlight_skerry", "willow_holm", "bellrock"]
	)
	assert_str(Progress.last_island(data)).is_equal("willow_holm")
	assert_int(Progress.suns(data, "firstlight_skerry")).is_equal(2)


## v2 to v3 (endless and daily): no bests and no counted daily try, the campaign kept.
func test_v2_save_gains_endless_and_daily() -> void:
	var text: String = FileAccess.get_file_as_string("res://test/fixtures/saves/v2.json")
	var source: Dictionary = JSON.parse_string(text)
	var data: Dictionary = SaveMigrations.migrate(source)
	assert_int(SaveMigrations.version_of(data)).is_equal(3)
	for season: Seasons.Season in EndlessIslands.ALL:
		assert_int(Progress.endless_best(data, season)).is_equal(0)
	assert_dict(Progress.daily(data)).is_equal({"day": "", "score": 0, "sent": false})
	assert_int(Progress.best(data, "willow_holm")).is_equal(131)


## The v3 fixture is read as it is: endless bests, a pending daily score, an open daily try.
func test_v3_save_reads_as_it_is() -> void:
	var text: String = FileAccess.get_file_as_string("res://test/fixtures/saves/v3.json")
	var source: Dictionary = JSON.parse_string(text)
	var data: Dictionary = SaveMigrations.migrate(source)
	assert_int(Progress.endless_best(data, Seasons.Season.AUTUMN)).is_equal(342)
	assert_dict(Progress.daily(data)).is_equal(
		{"day": "daily_20270103", "score": 287, "sent": false}
	)
	assert_str(str(Progress.saved_run(data)["island"])).is_equal("daily_20270104")

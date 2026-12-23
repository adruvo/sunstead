extends IsolatedSuite

var _path: String


func before_test() -> void:
	super()
	_path = create_temp_dir("progress").path_join("save.json")
	SaveStore.new(_path).delete_all()


func test_record_run_keeps_best_and_suns_and_counts_runs() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_bool(Progress.record_run(data, "emberhollow", 120, 1)).is_true()
	assert_bool(Progress.record_run(data, "emberhollow", 90, 0)).is_false()
	assert_bool(Progress.record_run(data, "emberhollow", 120, 2)).is_false()
	assert_bool(Progress.record_run(data, "emberhollow", 240, 2)).is_true()
	var island: Dictionary = Progress.island(data, "emberhollow")
	assert_dict(island).is_equal({"best": 240, "suns": 2, "runs": 4})
	assert_dict(Progress.island(data, "other")).is_equal({"best": 0, "suns": 0, "runs": 0})


func test_run_round_trip_through_the_store() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	var actions: Array[Dictionary] = [
		{"t": "pick", "i": 1}, {"t": "place", "k": "vineyard", "x": 3, "z": 9, "r": 2}
	]
	Progress.set_run(data, "emberhollow", 77, actions)
	Progress.record_run(data, "emberhollow", 150, 1)
	Progress.mark_hint(data, "rotate")
	Progress.add_stat(data, "placements", 2)
	assert_int(SaveStore.new(_path).save_data(data)).is_equal(OK)
	var loaded: Dictionary = SaveStore.new(_path).load_data()
	var run: Dictionary = Progress.saved_run(loaded)
	assert_str(run["island"]).is_equal("emberhollow")
	assert_int(run["seed"]).is_equal(77)
	var stored: Array = run["actions"]
	var place: Dictionary = stored[1]
	assert_str(place["k"]).is_equal("vineyard")
	assert_float(place["x"]).is_equal(3.0)
	assert_int(Progress.island(loaded, "emberhollow")["best"]).is_equal(150)
	assert_bool(Progress.hint_seen(loaded, "rotate")).is_true()
	assert_int(Progress.stat(loaded, "placements")).is_equal(2)


func test_set_run_copies_the_actions() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	var actions: Array[Dictionary] = [{"t": "undo"}]
	Progress.set_run(data, "emberhollow", 1, actions)
	actions[0]["t"] = "changed"
	actions.append({"t": "undo"})
	var stored: Array = Progress.saved_run(data)["actions"]
	assert_int(stored.size()).is_equal(1)
	assert_str(stored[0]["t"]).is_equal("undo")


func test_clear_run() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	Progress.set_run(data, "emberhollow", 5, [] as Array[Dictionary])
	assert_bool(Progress.has_run(data)).is_true()
	Progress.clear_run(data)
	assert_bool(Progress.has_run(data)).is_false()
	assert_dict(Progress.saved_run(data)).is_empty()


func test_hints_mark_once_and_reset() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	Progress.mark_hint(data, "undo")
	Progress.mark_hint(data, "undo")
	var hints: Array = data["hints_seen"]
	assert_int(hints.size()).is_equal(1)
	Progress.reset_hints(data)
	assert_bool(Progress.hint_seen(data, "undo")).is_false()


func test_stats_add_up() -> void:
	var data: Dictionary = {}
	Progress.add_stat(data, "days_watched", 1)
	Progress.add_stat(data, "days_watched", 3)
	assert_int(Progress.stat(data, "days_watched")).is_equal(4)
	assert_int(Progress.stat(data, "unknown")).is_equal(0)


func test_bad_values_read_as_empty() -> void:
	var broken: Dictionary = {
		"progress": {"islands": {"emberhollow": {"best": "lots", "suns": INF, "runs": 2.0}}},
		"run": {"island": "emberhollow", "seed": "x", "actions": []},
		"hints_seen": [3, "pack_choice", null],
		"stats": {"placements": [1]},
	}
	assert_dict(Progress.island(broken, "emberhollow")).is_equal({"best": 0, "suns": 0, "runs": 2})
	assert_dict(Progress.saved_run(broken)).is_empty()
	assert_bool(Progress.hint_seen(broken, "pack_choice")).is_true()
	assert_int(Progress.stat(broken, "placements")).is_equal(0)
	assert_dict(Progress.saved_run({"run": {"island": "", "seed": 1, "actions": []}})).is_empty()
	var odd: Dictionary = {"progress": 4}
	assert_int(Progress.island(odd, "emberhollow")["best"]).is_equal(0)


func test_run_drops_actions_that_are_not_objects() -> void:
	var data: Dictionary = {
		"run": {"island": "emberhollow", "seed": 3.0, "actions": [{"t": "undo"}, 7, "x"]}
	}
	var run: Dictionary = Progress.saved_run(data)
	assert_int(run["seed"]).is_equal(3)
	var actions: Array = run["actions"]
	assert_int(actions.size()).is_equal(1)


func test_newer_save_is_set_aside_and_defaults_used() -> void:
	var file: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 7, "run": {"island": "emberhollow"}}))
	file.close()
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_NEWER_VERSION)
	assert_bool(Progress.has_run(data)).is_false()
	assert_bool(FileAccess.file_exists(store.newer_path())).is_true()


## The campaign opens in order: one sun on an island opens the next, never one further,
## and the list survives junk.
func test_one_sun_opens_the_next_island() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_array(Progress.unlocked(data)).contains_exactly([String(Islands.CAMPAIGN[0])])
	Progress.record_run(data, Islands.FIRSTLIGHT_SKERRY, 40, 0)
	assert_bool(Progress.is_unlocked(data, Islands.WILLOW_HOLM)).is_false()
	Progress.record_run(data, Islands.FIRSTLIGHT_SKERRY, 90, 1)
	assert_bool(Progress.is_unlocked(data, Islands.WILLOW_HOLM)).is_true()
	assert_bool(Progress.is_unlocked(data, Islands.BELLROCK)).is_false()
	assert_bool(Progress.unlock(data, Islands.WILLOW_HOLM)).is_false()
	assert_bool(Progress.unlock(data, "nowhere")).is_false()
	Progress.set_last_island(data, Islands.WILLOW_HOLM)
	assert_str(Progress.last_island(data)).is_equal(String(Islands.WILLOW_HOLM))
	Progress.set_last_island(data, Islands.BELLROCK)
	assert_str(Progress.last_island(data)).is_equal(String(Islands.WILLOW_HOLM))
	var junk: Dictionary = {"progress": {"unlocked": [3, "nowhere", "bellrock", "bellrock"]}}
	assert_array(Progress.unlocked(junk)).contains_exactly(
		[String(Islands.CAMPAIGN[0]), String(Islands.BELLROCK)]
	)


func test_campaign_totals_count_lit_islands_suns_and_buildings() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_object(Progress.campaign_totals(data)).is_equal(Vector3i.ZERO)
	Progress.record_run(data, "emberhollow", 240, 2)
	Progress.record_run(data, "longnight", 200, 1)
	Progress.record_run(data, "frostmere", 40, 0)
	Progress.add_stat(data, "placements", 57)
	assert_object(Progress.campaign_totals(data)).is_equal(Vector3i(2, 3, 57))

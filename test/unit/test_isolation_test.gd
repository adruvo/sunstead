extends IsolatedSuite
## Tests never write the player's real files: every suite extends IsolatedSuite (whose
## guard fails a test that touches the real user folder), overrides of its hooks call
## super() first, the autoloads point into the sandbox, and the guard notices changes.

## Hook definitions at the start of a line.
const HOOKS: Array[String] = ["\nfunc before_test() -> void:", "\nfunc after_test() -> void:"]


func test_every_suite_is_isolated() -> void:
	var offenders: Array[String] = []
	for path: String in _suites("res://test"):
		var text: String = FileAccess.get_file_as_string(path).replace("\r", "")
		if (
			not text.contains("\nextends IsolatedSuite\n")
			and not text.begins_with("extends IsolatedSuite\n")
		):
			offenders.append(path + " does not extend IsolatedSuite")
		for hook: String in HOOKS:
			var at: int = text.find(hook)
			if at >= 0 and not text.substr(at + hook.length(), 10).begins_with("\n\tsuper()"):
				offenders.append(path + ": " + hook.strip_edges() + " does not call super() first")
	assert_array(offenders).is_empty()


func test_the_autoloads_write_into_the_sandbox() -> void:
	assert_str(Save.store.path).starts_with("user://tmp/")
	var backend: Variant = Platform.backend
	assert_bool(backend is NullBackend).is_true()


func test_the_guard_notices_new_changed_and_removed_files() -> void:
	var root: String = create_temp_dir("guard_root")
	var kept: String = root.path_join("kept.json")
	_write(kept, "a")
	var guard: UserFolderGuard = UserFolderGuard.new(root)
	assert_array(guard.changes()).is_empty()
	var fresh: String = root.path_join("fresh.json")
	_write(fresh, "b")
	assert_array(guard.changes()).is_equal([fresh])
	guard.reset()
	_write(kept, "longer")
	assert_array(guard.changes()).is_equal([kept])
	guard.reset()
	DirAccess.remove_absolute(fresh)
	assert_array(guard.changes()).is_equal([fresh])


func test_the_guard_skips_engine_and_temp_folders() -> void:
	var root: String = create_temp_dir("guard_skip")
	var guard: UserFolderGuard = UserFolderGuard.new(root)
	for folder: String in UserFolderGuard.SKIPPED:
		DirAccess.make_dir_recursive_absolute(root.path_join(folder))
		_write(root.path_join(folder).path_join("x.bin"), "x")
	assert_array(guard.changes()).is_empty()


static func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


static func _suites(folder: String) -> Array[String]:
	var found: Array[String] = []
	var dir: DirAccess = DirAccess.open(folder)
	for name: String in dir.get_files():
		if name.ends_with("_test.gd"):
			found.append(folder.path_join(name))
	for name: String in dir.get_directories():
		found.append_array(_suites(folder.path_join(name)))
	return found

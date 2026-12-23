class_name IsolatedSuite
extends GdUnitTestSuite
## The base of every test suite. Before the first test the Save, Settings and Platform
## autoloads are moved to a throwaway folder, so no test writes the player's real files;
## after every test a guard fails the test that touched the real user folder anyway.
## A suite that has its own before_test or after_test calls super() first
## (test/unit/test_isolation_test.gd checks it).

const SANDBOX: String = "user://tmp/sunstead_sandbox"

static var _guard: UserFolderGuard


func before_test() -> void:
	if _guard == null:
		DirAccess.make_dir_recursive_absolute(SANDBOX)
		Settings.use_path(SANDBOX.path_join("settings.cfg"))
		Save.use_path(SANDBOX.path_join("save.json"))
		Platform.use_storage(SANDBOX.path_join("platform_local.json"))
		_guard = UserFolderGuard.new()
	_guard.reset()


func after_test() -> void:
	var touched: Array[String] = _guard.changes()
	_guard.reset()
	(
		assert_array(touched)
		. override_failure_message(
			"The test wrote into the real user folder: %s" % ", ".join(touched)
		)
		. is_empty()
	)

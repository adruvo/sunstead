extends GdUnitTestSuite
## The logo of the engine must never stand for the game: not on the exe, not on the window
## or the taskbar, not on the first screen.

const PRESETS: String = "res://export_presets.cfg"
const WINDOWS: String = "Windows Desktop"


func test_the_window_and_the_first_screen_have_our_own_picture() -> void:
	for setting: String in ["application/config/icon", "application/boot_splash/image"]:
		var file: String = ProjectSettings.get_setting(setting, "")
		assert_str(file).override_failure_message(setting).starts_with("res://assets/icon/")
		assert_bool(FileAccess.file_exists(file)).is_true()


func test_every_windows_build_carries_our_icon_name_and_version() -> void:
	var presets: ConfigFile = ConfigFile.new()
	assert_int(presets.load(PRESETS)).is_equal(OK)
	var version: String = ProjectSettings.get_setting("application/config/version")
	var checked: int = 0
	for section: String in presets.get_sections():
		if presets.get_value(section, "platform", "") != WINDOWS:
			continue
		checked += 1
		var options: String = section + ".options"
		assert_bool(presets.get_value(options, "application/modify_resources", false)).is_true()
		var icon: String = presets.get_value(options, "application/icon", "")
		assert_str(icon).is_equal(ProjectSettings.get_setting("application/config/icon"))
		for text: String in ["product_name", "file_description"]:
			var says: String = presets.get_value(options, "application/" + text, "")
			assert_str(says).starts_with("Sunstead")
		for number: String in ["file_version", "product_version"]:
			var says: String = presets.get_value(options, "application/" + number, "")
			assert_str(says).is_equal(version + ".0")
	assert_int(checked).is_equal(2)

extends IsolatedSuite

const DLC: Dictionary[String, int] = {"extra": 7}


func test_the_full_game_owns_only_known_dlc() -> void:
	var full: Entitlements = Entitlements.new(NullBackend.new(), false, DLC)
	assert_bool(full.is_full_game()).is_true()
	assert_bool(full.is_demo()).is_false()
	assert_bool(full.owns_dlc("unknown")).is_false()


func test_the_demo_never_owns_dlc() -> void:
	var demo: Entitlements = Entitlements.new(NullBackend.new(), true, DLC)
	assert_bool(demo.is_demo()).is_true()
	assert_bool(demo.owns_dlc("extra")).is_false()


func test_ids_are_well_formed() -> void:
	assert_str(GameConfig.GAME_ID).is_equal(GameConfig.GAME_ID.to_snake_case())
	assert_int(GameConfig.STEAM_APP_ID).is_greater(0)
	assert_int(Achievements.ALL.size()).is_equal(16)
	for id: String in Achievements.ALL:
		assert_str(id).starts_with("ACH_")
		assert_int(Achievements.ALL.count(id)).is_equal(1)
	for locale: String in GameConfig.SUPPORTED_LOCALES:
		assert_array(Array(TranslationServer.get_loaded_locales())).contains([locale])

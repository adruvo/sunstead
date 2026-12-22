extends SceneTree
## Integration check against the real Steam client. Not part of CI.
## Run: tools\steam_check.cmd   (app id from GameConfig.STEAM_APP_ID)
##
## Uses the same path as the game (the Platform autoload and its SteamBackend) and Valve's
## test app 480 (Spacewar) names. It changes nothing for good: stats get their current
## value written back (unless "-- --write-stats" is given), a test achievement is cleared
## again without being stored.
## It never prints the Steam id or the player's name.

## Names that exist on app 480.
const STAT_INT: String = "NumGames"
const STAT_FLOAT: String = "FeetTraveled"
const ACHIEVEMENT: String = "ACH_WIN_ONE_GAME"
const UNOWNED_DLC: int = 999999

var _started: bool = false
var _passed: int = 0
var _failed: int = 0
var _skipped: int = 0
var _backend: PlatformBackend


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	var platform: Node = root.get_node_or_null("Platform")
	var found: Variant = platform.get("backend") if platform != null else null
	if not found is SteamBackend:
		_fail("init", "Platform.backend is not SteamBackend. Is Steam running and logged in?")
		_finish()
		return
	_backend = found
	var steam: SteamBackend = found
	_pass("init", "steamInitEx ok, backend 'steam', app %d" % GameConfig.STEAM_APP_ID)
	_check(
		"identity",
		not steam.player_name().is_empty() and steam.player_id().to_int() > 0,
		"persona name and Steam id present (not printed)"
	)
	_check_stats(steam)
	_check_achievement(steam)
	_check(
		"dlc", not steam.owns_dlc(UNOWNED_DLC), "isDLCInstalled(%d) answered false" % UNOWNED_DLC
	)
	_check_presence(steam)
	_skip("overlay", "the store page needs the overlay of a Steam launch")
	_finish()


func _check_stats(steam: SteamBackend) -> void:
	# The Spacewar stats are increment only: Steam refuses a lower value (set returns
	# false). So the default run writes the current value back and changes nothing;
	# "--write-stats" raises both by one for good, to prove a real write end to end.
	var step: int = 1 if OS.get_cmdline_user_args().has("--write-stats") else 0
	var original: int = steam.get_stat_int(STAT_INT)
	var set_ok: bool = steam.set_stat_int(STAT_INT, original + step)
	var read_back: int = steam.get_stat_int(STAT_INT)
	_check(
		"stat int",
		set_ok and read_back == original + step,
		"setStatInt / getStatInt on %s (raised by %d)" % [STAT_INT, step]
	)
	var original_float: float = steam.get_stat_float(STAT_FLOAT)
	var float_ok: bool = steam.set_stat_float(STAT_FLOAT, original_float + float(step))
	var float_back: float = steam.get_stat_float(STAT_FLOAT)
	_check(
		"stat float",
		float_ok and is_equal_approx(float_back, original_float + float(step)),
		"setStatFloat / getStatFloat on %s (raised by %d)" % [STAT_FLOAT, step]
	)
	_check("store stats", steam.store_stats(), "storeStats accepted")


func _check_achievement(steam: SteamBackend) -> void:
	if steam.is_achievement_unlocked(ACHIEVEMENT):
		_pass("achievement", "getAchievement read %s (already unlocked, left alone)" % ACHIEVEMENT)
		return
	var set_ok: bool = steam.unlock_achievement(ACHIEVEMENT)
	var unlocked: bool = steam.is_achievement_unlocked(ACHIEVEMENT)
	var cleared: bool = steam.clear_achievement(ACHIEVEMENT)
	var locked_again: bool = not steam.is_achievement_unlocked(ACHIEVEMENT)
	_check(
		"achievement",
		set_ok and unlocked and cleared and locked_again,
		"setAchievement / getAchievement / clearAchievement on %s, not stored" % ACHIEVEMENT
	)


func _check_presence(steam: SteamBackend) -> void:
	var ok: bool = steam.set_rich_presence("status", "Integration check")
	steam.clear_rich_presence()
	_check("rich presence", ok, "setRichPresence accepted, then cleared")


func _check(step: String, ok: bool, detail: String) -> void:
	if ok:
		_pass(step, detail)
	else:
		_fail(step, detail)


func _pass(step: String, detail: String) -> void:
	_passed += 1
	print("PASS  %-22s %s" % [step, detail])


func _fail(step: String, detail: String) -> void:
	_failed += 1
	print("FAIL  %-22s %s" % [step, detail])


func _skip(step: String, detail: String) -> void:
	_skipped += 1
	print("SKIP  %-22s %s" % [step, detail])


func _finish() -> void:
	if _backend != null:
		_backend.shutdown()
		print("PASS  %-22s %s" % ["shutdown", "storeStats, steamShutdown"])
	print("")
	print("Steam check: %d passed, %d failed, %d not checkable here" % [_passed, _failed, _skipped])
	quit(1 if _failed > 0 else 0)

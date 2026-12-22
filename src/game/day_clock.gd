class_name DayClock
extends Node
## The hour the island is viewed at. The player scrubs it, or plays a whole day as a
## time-lapse. It also sets the ambience for the hour: birds by day, crickets at dusk.

signal hour_changed(hour: float)
signal day_finished

## The hour the view rests at between days: mid-afternoon, never later than LATEST_REST,
## and in winter, when the sun sets early, AFTERNOON_SHARE of the way from noon to sunset
## so the snow lies in low gold light instead of the sunset.
const LATEST_REST: float = 15.0
const AFTERNOON_SHARE: float = 0.55
const SCRUB_STEP: float = 0.5
const DAY_SECONDS: float = 9.0
const RETURN_SECONDS: float = 1.2

var hour: float = LATEST_REST
var path: SunPath
## 0 close-up to 1 whole island, for the wind.
var zoom: float = 0.5
## The season's birds, crickets and wind against the other seasons (Seasons look).
var sounds: Vector3 = Vector3.ONE
var _tween: Tween
var _resting: float = LATEST_REST


func set_season(look: Dictionary) -> void:
	var birds: float = look["birds"]
	var crickets: float = look["crickets"]
	var wind: float = look["wind"]
	sounds = Vector3(birds, crickets, wind)
	_ambience()


func is_playing() -> bool:
	return _tween != null and _tween.is_running()


## A new sun path (a new island or week); the view stays where it was scrubbed to, or moves
## with the resting hour when it was resting.
func set_path(sun_path: SunPath) -> void:
	var was_resting: bool = is_equal_approx(hour, _resting)
	path = sun_path
	_resting = resting_hour()
	set_hour(_resting if was_resting else hour)


func resting_hour() -> float:
	if path == null:
		return LATEST_REST
	return minf(LATEST_REST, 12.0 + AFTERNOON_SHARE * (path.sunset_hour() - 12.0))


func set_hour(value: float) -> void:
	hour = value
	hour_changed.emit(hour)
	_ambience()


func scrub(step: int) -> void:
	if is_playing() or path == null:
		return
	var low: float = path.sunrise_hour() - 0.25
	var high: float = path.sunset_hour() + 0.25
	set_hour(clampf(snappedf(hour, SCRUB_STEP) + SCRUB_STEP * step, low, high))


## Plays the day from before sunrise to after sunset, then eases back to the resting hour.
func play_day(seconds: float = DAY_SECONDS) -> void:
	if path == null:
		return
	stop()
	_tween = create_tween()
	_tween.tween_method(set_hour, path.sunrise_hour() - 0.4, path.sunset_hour() + 0.3, seconds)
	_tween.tween_method(set_hour, path.sunset_hour() + 0.3, _resting, RETURN_SECONDS).set_trans(
		Tween.TRANS_SINE
	)
	_tween.tween_callback(day_finished.emit)


func stop() -> void:
	if _tween:
		_tween.kill()
		_tween = null


func elevation() -> float:
	if path == null:
		return 30.0
	return rad_to_deg(asin(clampf(path.direction_at_hour(hour).y, -1.0, 1.0)))


func _ambience() -> void:
	var sun_height: float = elevation()
	var day: float = clampf(remap(sun_height, 2.0, 10.0, 0.0, 1.0), 0.0, 1.0)
	var dusk: float = 1.0 - clampf(remap(sun_height, 0.0, 8.0, 0.0, 1.0), 0.0, 1.0)
	(
		Audio
		. set_ambience(
			{
				&"amb_sea": 0.75,
				&"amb_wind": (0.2 + 0.5 * zoom) * sounds.z,
				&"amb_birds": 0.55 * day * sounds.x,
				&"amb_crickets": 0.6 * dusk * sounds.y,
			}
		)
	)

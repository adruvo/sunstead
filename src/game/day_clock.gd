class_name DayClock
extends Node
## The hour the island is viewed at. The player scrubs it, or plays a whole day as a
## time-lapse. It also sets the ambience for the hour: birds by day, crickets at dusk.

signal hour_changed(hour: float)
signal day_finished

const RESTING_HOUR: float = 15.0
const SCRUB_STEP: float = 0.5
const DAY_SECONDS: float = 9.0
const RETURN_SECONDS: float = 1.2

var hour: float = RESTING_HOUR
var path: SunPath
## 0 close-up to 1 whole island, for the wind.
var zoom: float = 0.5
var _tween: Tween


func is_playing() -> bool:
	return _tween != null and _tween.is_running()


func set_path(sun_path: SunPath) -> void:
	path = sun_path
	set_hour(hour)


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
	_tween.tween_method(set_hour, path.sunset_hour() + 0.3, RESTING_HOUR, RETURN_SECONDS).set_trans(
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
				&"amb_wind": 0.2 + 0.5 * zoom,
				&"amb_birds": 0.55 * day,
				&"amb_crickets": 0.6 * dusk,
			}
		)
	)

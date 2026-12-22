class_name SunPath
extends RefCounted
## The sun over one island on one day: the 16 scored sample directions and the direction
## for any clock hour (the view uses that one, the score never does).
##
## Solar geometry after the NOAA general solar position equations. World axes: +X east,
## +Y up, -Z north. Directions point from the ground towards the sun.
## Trigonometry runs only here; results are rounded to 1/65536 so a one-ulp difference
## between C libraries cannot change a lit flag elsewhere (see docs/architecture.md).

## Sample windows of the scoring rules (docs/gdd.md, "The sun").
enum Span { ALL, MORNING, MIDDAY, AFTERNOON }

const SAMPLES: int = 16
## Lowest sun that is scored, in degrees above the horizon.
const LOWEST_SCORED_DEGREES: float = 3.0
const QUANTUM: float = 65536.0

var latitude_degrees: float
var declination_degrees: float
var _samples: Array[Vector3] = []
var _limit_hour_angle: float = 0.0


func _init(latitude: float, declination: float) -> void:
	latitude_degrees = latitude
	declination_degrees = declination
	_limit_hour_angle = _hour_angle_at_elevation(deg_to_rad(LOWEST_SCORED_DEGREES))
	for index: int in SAMPLES:
		var share: float = (float(index) + 0.5) / float(SAMPLES)
		var hour_angle: float = -_limit_hour_angle + share * 2.0 * _limit_hour_angle
		_samples.append(_quantized(direction_at_hour_angle(hour_angle)))


## Declination of a day of the year (1 = January 1), degrees. Cooper's formula.
static func declination_for_day(day_of_year: int) -> float:
	return -23.44 * cos(TAU / 365.0 * float(day_of_year + 10))


## Bit mask of the samples in a window.
static func window_mask(window: Span) -> int:
	match window:
		Span.MORNING:
			return 0x00FF
		Span.MIDDAY:
			return 0x0FF0
		Span.AFTERNOON:
			return 0xFF00
	return 0xFFFF


static func window_size(window: Span) -> int:
	return 16 if window == Span.ALL else 8


func sample(index: int) -> Vector3:
	return _samples[index]


func samples() -> Array[Vector3]:
	return _samples.duplicate()


## Clock hour (solar time, 12 = noon) of a sample, for labels and the time-lapse.
func sample_hour(index: int) -> float:
	var share: float = (float(index) + 0.5) / float(SAMPLES)
	var hour_angle: float = -_limit_hour_angle + share * 2.0 * _limit_hour_angle
	return 12.0 + rad_to_deg(hour_angle) / 15.0


## Solar clock hours of sunrise and sunset (elevation 0).
func sunrise_hour() -> float:
	return 12.0 - rad_to_deg(_hour_angle_at_elevation(0.0)) / 15.0


func sunset_hour() -> float:
	return 12.0 + rad_to_deg(_hour_angle_at_elevation(0.0)) / 15.0


## Sun direction for a solar clock hour. Below the horizon at night (y < 0).
func direction_at_hour(hour: float) -> Vector3:
	return direction_at_hour_angle(deg_to_rad((hour - 12.0) * 15.0))


func direction_at_hour_angle(hour_angle: float) -> Vector3:
	var lat: float = deg_to_rad(latitude_degrees)
	var dec: float = deg_to_rad(declination_degrees)
	var east: float = -cos(dec) * sin(hour_angle)
	var north: float = cos(lat) * sin(dec) - sin(lat) * cos(dec) * cos(hour_angle)
	var up: float = sin(lat) * sin(dec) + cos(lat) * cos(dec) * cos(hour_angle)
	return Vector3(east, up, -north)


## Elevation of the sun at solar noon, degrees.
func noon_elevation() -> float:
	return 90.0 - latitude_degrees + declination_degrees


func _hour_angle_at_elevation(elevation: float) -> float:
	var lat: float = deg_to_rad(latitude_degrees)
	var dec: float = deg_to_rad(declination_degrees)
	var value: float = (sin(elevation) - sin(lat) * sin(dec)) / (cos(lat) * cos(dec))
	return acos(clampf(value, -1.0, 1.0))


static func _quantized(direction: Vector3) -> Vector3:
	return Vector3(
		roundf(direction.x * QUANTUM) / QUANTUM,
		roundf(direction.y * QUANTUM) / QUANTUM,
		roundf(direction.z * QUANTUM) / QUANTUM
	)

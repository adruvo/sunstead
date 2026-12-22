extends GdUnitTestSuite
## SunPath: solar geometry and the 16 scored samples.


func test_noon_elevation_follows_latitude_and_declination() -> void:
	var sun: SunPath = SunPath.new(46.0, -10.0)
	assert_float(sun.noon_elevation()).is_equal_approx(34.0, 0.0001)
	var noon: Vector3 = sun.direction_at_hour(12.0)
	assert_float(rad_to_deg(asin(noon.y))).is_equal_approx(34.0, 0.01)
	assert_float(noon.x).is_equal_approx(0.0, 0.0001)
	# The noon sun stands in the south at northern latitudes (+Z is south).
	assert_float(noon.z).is_greater(0.0)


func test_morning_is_east_and_evening_is_west() -> void:
	var sun: SunPath = SunPath.new(46.0, 0.0)
	assert_float(sun.sample(0).x).is_greater(0.5)
	assert_float(sun.sample(15).x).is_less(-0.5)
	assert_float(sun.sunrise_hour()).is_equal_approx(6.0, 0.01)
	assert_float(sun.sunset_hour()).is_equal_approx(18.0, 0.01)


func test_samples_are_above_the_horizon_in_time_order_and_quantized() -> void:
	for declination: float in [-23.44, -10.0, 0.0, 12.0, 23.44]:
		var sun: SunPath = SunPath.new(46.0, declination)
		var last_hour: float = 0.0
		for index: int in SunPath.SAMPLES:
			var direction: Vector3 = sun.sample(index)
			assert_float(direction.y).is_greater(sin(deg_to_rad(2.9)))
			assert_float(sun.sample_hour(index)).is_greater(last_hour)
			last_hour = sun.sample_hour(index)
			for axis: int in 3:
				var scaled: float = direction[axis] * SunPath.QUANTUM
				assert_float(scaled).is_equal(roundf(scaled))


func test_winter_sun_is_lower_than_autumn_sun() -> void:
	var autumn: SunPath = SunPath.new(46.0, SunPath.declination_for_day(265))
	var winter: SunPath = SunPath.new(46.0, SunPath.declination_for_day(355))
	assert_float(winter.noon_elevation()).is_less(autumn.noon_elevation() - 20.0)
	assert_float(SunPath.declination_for_day(172)).is_equal_approx(23.44, 0.1)


func test_windows() -> void:
	assert_int(SunPath.window_mask(SunPath.Span.ALL)).is_equal(0xFFFF)
	assert_int(SunPath.window_mask(SunPath.Span.MORNING)).is_equal(0x00FF)
	assert_int(SunPath.window_mask(SunPath.Span.MIDDAY)).is_equal(0x0FF0)
	assert_int(SunPath.window_mask(SunPath.Span.AFTERNOON)).is_equal(0xFF00)
	assert_int(SunPath.window_size(SunPath.Span.ALL)).is_equal(16)
	assert_int(SunPath.window_size(SunPath.Span.MORNING)).is_equal(8)

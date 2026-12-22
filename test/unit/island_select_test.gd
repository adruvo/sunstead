extends GdUnitTestSuite
## The season map's parts: island miniatures painted from the real shapes, markers for
## every campaign island, closed ones marked.


func test_miniature_shows_land_sea_and_the_landmark() -> void:
	var island: IslandDef = SpringIslands.firstlight_skerry()
	var image: Image = IslandMiniature.paint(island)
	assert_int(image.get_width()).is_equal(IslandMiniature.PIXELS)
	var scale: float = float(IslandMiniature.PIXELS) / 30.0
	var middle: Color = image.get_pixel(int(14.5 * scale), int(16.0 * scale))
	assert_float(middle.a).is_equal(1.0)
	assert_float(image.get_pixel(1, 1).a).is_less(0.2)
	var gold: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).is_equal_approx(IslandMiniature.LANDMARK):
				gold += 1
	assert_int(gold).is_greater(5)
	assert_object(IslandMiniature.texture(island)).is_same(IslandMiniature.texture(island))


func test_season_map_puts_a_marker_on_every_island() -> void:
	var map: SeasonMap = auto_free(SeasonMap.new())
	map.size = Vector2(1200.0, 800.0)
	add_child(map)
	var save: Dictionary = SaveMigrations.defaults()
	map.show_islands(Progress.unlocked(save), save)
	assert_int(map.markers.size()).is_equal(Islands.CAMPAIGN.size())
	var first: IslandMarker = map.marker_for(Islands.CAMPAIGN[0])
	assert_bool(first.is_open).is_true()
	assert_bool(map.marker_for(Islands.CAMPAIGN[1]).is_open).is_false()
	for marker: IslandMarker in map.markers:
		(
			assert_bool(Rect2(Vector2.ZERO, map.size).encloses(Rect2(marker.position, marker.size)))
			. is_true()
		)

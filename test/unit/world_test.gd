extends GdUnitTestSuite
## The view's maths and its fit to the rules: models inside their scored boxes, model
## frames matching Placement, shadow hulls, the sun clock, the HUD date and clock.

const MODEL_SLACK: float = 0.09


## The scored boxes must cover what the eye reads as the building's mass: its footprint
## and its top. Thin parts below the boxes (trunks, legs, foundations in the ground) and
## the windmill's turning sails are left out of scoring on purpose.
func test_every_building_model_fits_its_scored_boxes() -> void:
	var library: ModelLibrary = ModelLibrary.new()
	for kind: BuildingKind in Buildings.all():
		var boxes: AABB = kind.boxes[0]
		for part: AABB in kind.boxes:
			boxes = boxes.merge(part)
		for variant: int in ModelLibrary.VARIANTS:
			_check_model(library, "%s_%d" % [kind.id, variant], boxes)
	library.release()


func _check_model(library: ModelLibrary, model_name: String, boxes: AABB) -> void:
	assert_bool(library.has_model(model_name)).override_failure_message(model_name).is_true()
	var bounds: AABB = library.bounds_of(model_name)
	var message: String = "%s %s against %s" % [model_name, str(bounds), str(boxes)]
	for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
		var low: float = boxes.position[axis] - MODEL_SLACK
		var high: float = boxes.end[axis] + MODEL_SLACK
		assert_float(bounds.position[axis]).override_failure_message(message).is_greater_equal(low)
		assert_float(bounds.end[axis]).override_failure_message(message).is_less_equal(high)
	var top: float = boxes.end.y
	assert_float(bounds.end.y).override_failure_message(message).is_between(
		top - 0.3, top + MODEL_SLACK + 0.2
	)


func test_every_model_surface_has_a_material() -> void:
	var library: ModelLibrary = ModelLibrary.new()
	var names: Array[String] = []
	for id: StringName in Buildings.ORDER:
		for variant: int in ModelLibrary.VARIANTS:
			names.append("%s_%d" % [id, variant])
	for prefix: String in ["round_tree", "pine", "rock", "tuft", "flowers"]:
		for variant: int in ModelLibrary.VARIANTS:
			names.append("%s_%d" % [prefix, variant])
	for model_name: String in names:
		var model: Node3D = library.make(model_name)
		for instance: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh_instance: MeshInstance3D = instance
			for surface: int in mesh_instance.mesh.get_surface_count():
				var used: Material = mesh_instance.get_surface_override_material(surface)
				assert_str(used.resource_name).override_failure_message(model_name).is_not_empty()
				assert_bool(Materials.has_material(StringName(used.resource_name))).is_true()
		model.free()
	library.release()


func test_model_frame_matches_placement_points() -> void:
	var kind: BuildingKind = Buildings.by_id(Buildings.VINEYARD)
	for turns: int in 4:
		var placed: Placement = Placement.new(kind, Vector2i(5, 7), turns, 1.25)
		var frame: Transform3D = BuildingView.model_transform(placed)
		for local: Vector3 in [Vector3.ZERO, Vector3(2.0, 0.5, 1.0), Vector3(0.3, 0.1, 0.9)]:
			var expected: Vector3 = placed.to_world(local)
			assert_vector(frame * local).is_equal_approx(expected, Vector3.ONE * 0.0001)


func test_shadow_hull_points_away_from_the_sun() -> void:
	var box: AABB = AABB(Vector3(0.0, 0.0, 0.0), Vector3(1.0, 2.0, 1.0))
	var toward_sun: Vector3 = Vector3(1.0, 1.0, 0.0).normalized()
	var hull: PackedVector2Array = ShadowFan.hull_on_ground(box, toward_sun, 0.0)
	var low_x: float = INF
	for point: Vector2 in hull:
		low_x = minf(low_x, point.x)
	assert_float(low_x).is_equal_approx(-2.0, 0.001)
	assert_bool(ShadowFan.sample_colour(0).is_equal_approx(ShadowFan.MORNING)).is_true()
	var last: Color = ShadowFan.sample_colour(SunPath.SAMPLES - 1)
	assert_bool(last.is_equal_approx(ShadowFan.EVENING)).is_true()


func test_sun_clock_share_counts_lit_probes() -> void:
	var masks: PackedInt32Array = PackedInt32Array([0b11, 0b01])
	assert_float(SunClock.lit_share(masks, 0)).is_equal(1.0)
	assert_float(SunClock.lit_share(masks, 1)).is_equal(0.5)
	assert_float(SunClock.lit_share(masks, 2)).is_equal(0.0)
	assert_float(SunClock.lit_share(PackedInt32Array(), 0)).is_equal(0.0)


func test_dates_and_clock_text() -> void:
	assert_object(Hud.date_of(1)).is_equal(Vector2i(1, 1))
	assert_object(Hud.date_of(265)).is_equal(Vector2i(9, 22))
	assert_object(Hud.date_of(365)).is_equal(Vector2i(12, 31))
	assert_str(HourDial.clock_text(15.0)).is_equal("15:00")
	assert_str(HourDial.clock_text(6.6)).is_equal("6:30")


func test_icons_have_a_body_and_a_clear_corner() -> void:
	for icon: int in IconPainter.Icon.size():
		var image: Image = IconPainter.paint(icon as IconPainter.Icon, 48)
		assert_float(image.get_pixel(0, 0).a).is_equal(0.0)
		var filled: int = 0
		for y: int in 48:
			for x: int in 48:
				if image.get_pixel(x, y).a > 0.9:
					filled += 1
		assert_int(filled).override_failure_message(str(icon)).is_greater(150)


func test_building_variant_is_stable_per_cell() -> void:
	assert_int(BuildingView.variant_for(Vector2i(3, 4))).is_equal(
		BuildingView.variant_for(Vector2i(3, 4))
	)
	var seen: Dictionary[int, bool] = {}
	for x: int in 6:
		seen[BuildingView.variant_for(Vector2i(x, 0))] = true
	assert_int(seen.size()).is_equal(ModelLibrary.VARIANTS)

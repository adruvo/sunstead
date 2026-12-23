extends IsolatedSuite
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


## Every landmark model hugs its scored boxes the same way the buildings do, and so does
## its winter twin (the bare great willow).
func test_every_landmark_model_fits_its_scored_boxes() -> void:
	var library: ModelLibrary = ModelLibrary.new()
	for id: StringName in Landmarks.ids():
		var parts: Array[AABB] = Landmarks.local_boxes(id)
		var boxes: AABB = parts[0]
		for part: AABB in parts:
			boxes = boxes.merge(part)
		_check_model(library, Landmarks.model_name(id), boxes)
		var winter: String = Landmarks.model_name(id) + IslandNature.WINTER_SUFFIX
		if library.has_model(winter):
			_check_model(library, winter, boxes)
	assert_bool(library.has_model("landmark_great_willow" + IslandNature.WINTER_SUFFIX)).is_true()
	library.release()


## The game loads only the baked models: each file must be baked from the model file and
## the bake scripts as they are now (tools\bake_models.cmd), and its meshes come out of the
## library with the shared materials.
func test_baked_models_match_their_sources() -> void:
	for path: String in ModelLibrary.PATHS:
		var scene: PackedScene = load(ModelLibrary.baked_path(path))
		assert_object(scene).override_failure_message(path).is_not_null()
		if scene == null:
			continue
		var root: Node = scene.instantiate()
		var stamp: String = str(root.get_meta(ModelLibrary.STAMP_META, ""))
		root.free()
		(
			assert_str(stamp)
			. override_failure_message(
				"%s is older than its sources: run tools\\bake_models.cmd" % path
			)
			. is_equal(ModelLibrary.source_stamp(path))
		)
	var library: ModelLibrary = ModelLibrary.new()
	var mesh: Mesh = library.mesh_of(ModelLibrary.feature_name(IslandFeature.Kind.PINE, 0))
	assert_object(mesh.surface_get_material(0)).is_same(Materials.model_material())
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


## Every material name in the model files is in the table, and every loaded model is
## baked into one surface with the model material, plus a glass surface where it has
## clear glass.
func test_every_model_is_baked_with_known_materials() -> void:
	for path: String in ModelLibrary.PATHS:
		var scene: PackedScene = load(path)
		var root: Node = scene.instantiate()
		for instance: Node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (instance as MeshInstance3D).mesh
			for surface: int in mesh.get_surface_count():
				var imported: Material = mesh.surface_get_material(surface)
				var surface_name: StringName = StringName(imported.resource_name)
				(
					assert_bool(Materials.has_material(surface_name))
					. override_failure_message("%s in %s" % [surface_name, path])
					. is_true()
				)
		root.free()
	var library: ModelLibrary = ModelLibrary.new()
	var surfaces: Dictionary[String, int] = {
		"cottage_0": 1,
		"windmill_1": 1,
		"pine_2": 1,
		"boat_0": 1,
		"villager_1": 1,
		"glasshouse_0": 2,
		"lighthouse_2": 2,
	}
	for model_name: String in surfaces:
		var model: Node3D = library.make(model_name)
		var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
		if model is MeshInstance3D:
			meshes.append(model)
		assert_int(meshes.size()).override_failure_message(model_name).is_greater(0)
		var counted: int = 0
		for instance: Node in meshes:
			var mesh: Mesh = (instance as MeshInstance3D).mesh
			counted = maxi(counted, mesh.get_surface_count())
			assert_object(mesh.surface_get_material(0)).is_same(Materials.model_material())
			if mesh.get_surface_count() > 1:
				assert_object(mesh.surface_get_material(1)).is_same(Materials.glass_material())
		assert_int(counted).override_failure_message(model_name).is_equal(surfaces[model_name])
		model.free()
	library.release()


func test_baking_keeps_every_triangle_and_writes_the_look() -> void:
	var source: Array = BoxMesh.new().get_mesh_arrays()
	var parts: Array[Array] = [[source, &"stone"]]
	var baked: ArrayMesh = ModelBaker.bake_arrays(parts)
	assert_object(baked.surface_get_material(0)).is_same(Materials.model_material())
	var arrays: Array = baked.surface_get_arrays(0)
	var source_indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var baked_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	assert_int(baked_indices.size()).is_equal(source_indices.size())
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var looks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var expected: Array = Materials.vertex_look(&"stone")
	var expected_colour: Color = expected[0]
	var expected_look: Vector2 = expected[1]
	var got: Color = colours[0]
	var difference: Vector4 = (
		Vector4(got.r, got.g, got.b, got.a)
		- Vector4(expected_colour.r, expected_colour.g, expected_colour.b, expected_colour.a)
	)
	assert_float(difference.abs()[difference.abs().max_axis_index()]).is_less(0.01)
	assert_vector(looks[0]).is_equal(expected_look)
	assert_float(looks[0].x).is_equal(float(Materials.Detail.STONE))


## Stored models carry named surfaces and no material (dress sets it at load).
func test_stored_bake_names_surfaces_for_dressing() -> void:
	var arrays: Array = SphereMesh.new().get_mesh_arrays()
	var source: ArrayMesh = ArrayMesh.new()
	for surface_name: String in ["stone", "glass_clear"]:
		source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var named: StandardMaterial3D = StandardMaterial3D.new()
		named.resource_name = surface_name
		source.surface_set_material(source.get_surface_count() - 1, named)
	var holder: MeshInstance3D = MeshInstance3D.new()
	holder.mesh = source
	ModelBaker.bake_tree_stored(holder)
	var stored: ArrayMesh = holder.mesh
	holder.free()
	assert_int(stored.get_surface_count()).is_equal(2)
	assert_str(stored.surface_get_name(0)).is_equal(ModelBaker.SOLID_SURFACE)
	assert_str(stored.surface_get_name(1)).is_equal(ModelBaker.CLEAR_SURFACE)
	assert_object(stored.surface_get_material(0)).is_null()
	ModelBaker.dress(stored)
	assert_object(stored.surface_get_material(0)).is_same(Materials.model_material())
	assert_object(stored.surface_get_material(1)).is_same(Materials.glass_material())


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


## Colour-safe mode paints the hours as a lightness ramp: every hour brighter than the last.
func test_colour_safe_fan_is_a_lightness_ramp() -> void:
	Palette.color_safe = true
	var previous: float = -1.0
	for index: int in SunPath.SAMPLES:
		var light: float = ShadowFan.sample_colour(index).get_luminance()
		assert_float(light).is_greater(previous)
		previous = light
	Palette.color_safe = false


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
	assert_object(Hud.date_of(375)).is_equal(Vector2i(1, 10))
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


## The framing outline wraps every land cell with a little sea for the foam, and the
## soft fan strokes fade out at both edges.
func test_coast_outline_wraps_the_land_and_strokes_are_soft() -> void:
	var field: Heightfield = IslandShape.build(AutumnIslands.emberhollow().recipe).heightfield
	var outline: PackedVector3Array = IslandWorld.outline_of(field)
	assert_int(outline.size()).is_greater(3)
	var shape: PackedVector2Array = PackedVector2Array()
	for point: Vector3 in outline:
		shape.append(Vector2(point.x, point.z))
	for z: int in field.depth:
		for x: int in field.width:
			if field.is_land(Vector2i(x, z)):
				var middle: Vector2 = Vector2(x + 0.5, z + 0.5)
				assert_bool(Geometry2D.is_point_in_polygon(middle, shape)).is_true()
	var profile: Gradient = ShadowFan.stroke_profile(0.4).gradient
	assert_float(profile.sample(0.0).a).is_equal(0.0)
	assert_float(profile.sample(1.0).a).is_equal(0.0)
	assert_float(profile.sample(0.5).a).is_equal(1.0)


func test_winter_lays_snow_and_lights_windows_brighter() -> void:
	var winter: Dictionary = Seasons.look(Seasons.Season.WINTER)
	var winter_glow: float = winter["window_glow"]
	for season: int in Seasons.KEYS.size():
		var look: Dictionary = Seasons.look(season)
		assert_dict(look).contains_keys(winter.keys())
		var snow: float = look["snow"]
		assert_float(snow).is_equal(1.0 if season == Seasons.Season.WINTER else 0.0)
		var glow: float = look["window_glow"]
		assert_float(glow).is_less_equal(winter_glow)


func test_ice_covers_the_frozen_lake_and_never_the_sea() -> void:
	var field: Heightfield = IslandShape.build(Islands.by_id(Islands.FROSTMERE).recipe).heightfield
	var lake: Array[Vector2i] = IceView.lake_cells(field)
	assert_int(lake.size()).is_greater(12)
	assert_bool(lake.has(Vector2i(15, 16))).is_true()
	assert_bool(lake.has(Vector2i.ZERO)).is_false()
	for cell: Vector2i in lake:
		assert_bool(field.is_land(cell)).is_false()
	var ice: IceView = auto_free(IceView.new())
	assert_bool(ice.build(field)).is_true()
	var open_sea: Heightfield = (
		IslandShape.build(Islands.by_id(Islands.ROOKSTACK).recipe).heightfield
	)
	assert_int(IceView.lake_cells(open_sea).size()).is_equal(0)


## The ice knows how far each point is from the bank: 0 on land, growing toward the middle
## of the lake, so the shader can drift snow at the edges and keep the middle clear.
func test_ice_measures_the_distance_to_the_bank() -> void:
	var field: Heightfield = IslandShape.build(Islands.by_id(Islands.FROSTMERE).recipe).heightfield
	var distances: PackedFloat32Array = IceView.bank_distances(field)
	var columns: int = field.width * IceView.STEPS + 1
	assert_int(distances.size()).is_equal(columns * (field.depth * IceView.STEPS + 1))
	var middle: Vector2i = Vector2i(15, 16) * IceView.STEPS
	assert_float(distances[middle.y * columns + middle.x]).is_greater(0.4)
	var highest: Vector2i = Vector2i.ZERO
	for z: int in field.depth:
		for x: int in field.width:
			if field.cell_mean(Vector2i(x, z)) > field.cell_mean(highest):
				highest = Vector2i(x, z)
	var top: Vector2i = highest * IceView.STEPS + Vector2i.ONE
	assert_float(distances[top.y * columns + top.x]).is_equal(0.0)


func test_the_view_rests_earlier_when_the_winter_sun_sets_early() -> void:
	var clock: DayClock = auto_free(DayClock.new())
	clock.set_path(Islands.by_id(Islands.SALTMEADOW).sun_for_week(0))
	assert_float(clock.hour).is_equal(DayClock.LATEST_REST)
	var winter: SunPath = Islands.by_id(Islands.LONGNIGHT).sun_for_week(0)
	clock.set_path(winter)
	assert_float(clock.hour).is_less(DayClock.LATEST_REST)
	assert_float(clock.hour).is_less(winter.sunset_hour() - 1.0)
	clock.set_hour(10.0)
	clock.set_path(Islands.by_id(Islands.LONGNIGHT).sun_for_week(1))
	assert_float(clock.hour).is_equal(10.0)

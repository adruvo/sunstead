class_name Thumbnails
extends Node
## Renders a small picture of every building from its real model, once per season, for the
## cards in the hand and in the pack choice: a winter card shows the snow its model wears on
## the island. Render after Materials.set_season. Pictures arrive over a few frames; listen
## to `finished`.

signal finished

const PIXELS: int = 256
const YAW_DEGREES: float = 28.0
const PITCH_DEGREES: float = 32.0
## Distance between the models on the shared stage, so no camera sees a neighbour.
const SPACING: float = 60.0

static var _cache: Dictionary[Seasons.Season, Dictionary] = {}
static var _season: Seasons.Season = Seasons.Season.AUTUMN


## The picture of a building in the season last rendered, null before it is ready.
static func texture(id: StringName) -> Texture2D:
	var pictures: Dictionary = _cache.get(_season, {})
	var picture: Texture2D = pictures.get(id, null)
	return picture


static func has_all(season: Seasons.Season) -> bool:
	var pictures: Dictionary = _cache.get(season, {})
	return pictures.size() >= Buildings.ORDER.size()


## Renders (or reuses) the pictures of a season and makes it the one texture() answers.
func render_all(library: ModelLibrary, season: Seasons.Season) -> void:
	_season = season
	if has_all(season) or DisplayServer.get_name() == "headless":
		finished.emit.call_deferred()
		return
	# Every building at once: one shared world, the models far apart, one small viewport
	# and camera per model, so the whole set renders in the same two frames.
	var world: World3D = World3D.new()
	world.environment = _environment()
	var stage: Node3D = Node3D.new()
	var viewports: Array[SubViewport] = []
	for index: int in Buildings.ORDER.size():
		var id: StringName = Buildings.ORDER[index]
		var viewport: SubViewport = SubViewport.new()
		viewport.size = Vector2i(PIXELS, PIXELS)
		viewport.world_3d = world
		viewport.transparent_bg = true
		viewport.msaa_3d = Viewport.MSAA_4X
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(viewport)
		viewports.append(viewport)
		if index == 0:
			viewport.add_child(stage)
			stage.add_child(_sun())
		var model: Node3D = library.building(id, 0)
		model.position = Vector3(index * SPACING, 0.0, 0.0)
		stage.add_child(model)
		var camera: Camera3D = Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		viewport.add_child(camera)
		var bounds: AABB = library.bounds_of("%s_0" % id)
		bounds.position += model.position
		_frame(camera, bounds)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var pictures: Dictionary = {}
	for index: int in Buildings.ORDER.size():
		var image: Image = viewports[index].get_texture().get_image()
		pictures[Buildings.ORDER[index]] = ImageTexture.create_from_image(image)
	_cache[season] = pictures
	for viewport: SubViewport in viewports:
		viewport.queue_free()
	finished.emit()


static func _environment() -> Environment:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c9d6ea")
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	return environment


static func _sun() -> DirectionalLight3D:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("ffd99a")
	sun.light_energy = 1.2
	sun.rotation_degrees = Vector3(-42.0, 50.0, 0.0)
	sun.shadow_enabled = true
	return sun


static func _frame(camera: Camera3D, bounds: AABB) -> void:
	var centre: Vector3 = bounds.get_center()
	var yaw: float = deg_to_rad(YAW_DEGREES)
	var pitch: float = deg_to_rad(PITCH_DEGREES)
	var back: Vector3 = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.size = maxf(bounds.size.length() * 0.92, 1.0)
	camera.look_at_from_position(centre + back * 20.0, centre, Vector3.UP)

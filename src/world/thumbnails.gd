class_name Thumbnails
extends Node
## Renders a small picture of every building from its real model, once, for the cards in
## the hand and in the pack choice. Pictures arrive over a few frames; listen to `finished`.

signal finished

const PIXELS: int = 256
const YAW_DEGREES: float = 28.0
const PITCH_DEGREES: float = 32.0

static var _cache: Dictionary[StringName, Texture2D] = {}

var _library: ModelLibrary


static func texture(id: StringName) -> Texture2D:
	return _cache.get(id, null)


static func has_all() -> bool:
	return _cache.size() >= Buildings.ORDER.size()


func render_all(library: ModelLibrary) -> void:
	_library = library
	if has_all() or DisplayServer.get_name() == "headless":
		finished.emit.call_deferred()
		return
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(PIXELS, PIXELS)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c9d6ea")
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("ffd99a")
	sun.light_energy = 1.2
	sun.rotation_degrees = Vector3(-42.0, 50.0, 0.0)
	sun.shadow_enabled = true
	viewport.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	viewport.add_child(camera)
	for id: StringName in Buildings.ORDER:
		var model: Node3D = library.building(id, 0)
		viewport.add_child(model)
		_frame(camera, library.bounds_of("%s_0" % id))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image: Image = viewport.get_texture().get_image()
		_cache[id] = ImageTexture.create_from_image(image)
		model.free()
	viewport.queue_free()
	finished.emit()


static func _frame(camera: Camera3D, bounds: AABB) -> void:
	var centre: Vector3 = bounds.get_center()
	var yaw: float = deg_to_rad(YAW_DEGREES)
	var pitch: float = deg_to_rad(PITCH_DEGREES)
	var back: Vector3 = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.size = maxf(bounds.size.length() * 0.92, 1.0)
	camera.look_at_from_position(centre + back * 20.0, centre, Vector3.UP)

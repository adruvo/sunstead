class_name ShadowFan
extends Node3D
## The day's shadow of the building in hand: one soft hull per sun sample, morning blue
## through to evening amber, drawn into a texture the ground shader lays over the island.
## Hulls are the scored boxes pushed along the sun, so the fan shows what the score uses.

const REGION: float = 26.0
const PIXELS: int = 512
const SAMPLE_ALPHA: float = 0.16
const MORNING: Color = Color("41557f")
const NOON: Color = Color("5a4775")
const EVENING: Color = Color("e0743a")

var _viewport: SubViewport
var _canvas: Node2D
var _terrain: TerrainView


func setup(terrain: TerrainView) -> void:
	_terrain = terrain


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(PIXELS, PIXELS)
	_viewport.transparent_bg = true
	_viewport.disable_3d = true
	_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	# Render once empty so the texture never shows uninitialised memory.
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)
	_canvas = Node2D.new()
	_viewport.add_child(_canvas)


## Draws the fan of a placement for a sun path. Hidden when placed is null.
func show_for(placed: Placement, path: SunPath) -> void:
	if placed == null:
		hide_fan()
		return
	var centre: Vector2 = placed.centre()
	var corner: Vector2 = centre - Vector2.ONE * REGION * 0.5
	for child: Node in _canvas.get_children():
		child.free()
	for index: int in SunPath.SAMPLES:
		var toward_sun: Vector3 = path.sample(index)
		if toward_sun.y <= 0.01:
			continue
		var colour: Color = sample_colour(index)
		colour.a = SAMPLE_ALPHA
		for box: AABB in placed.boxes:
			var hull: PackedVector2Array = hull_on_ground(box, toward_sun, placed.base)
			var pixels: PackedVector2Array = PackedVector2Array()
			for point: Vector2 in hull:
				pixels.append((point - corner) / REGION * float(PIXELS))
			var polygon: Polygon2D = Polygon2D.new()
			polygon.polygon = pixels
			polygon.color = colour
			polygon.antialiased = true
			_canvas.add_child(polygon)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_terrain.show_fan(_viewport.get_texture(), Rect2(corner, Vector2.ONE * REGION))


func hide_fan() -> void:
	if _terrain:
		_terrain.show_fan(null, Rect2())


static func sample_colour(index: int) -> Color:
	var t: float = float(index) / float(SunPath.SAMPLES - 1)
	if t < 0.5:
		return MORNING.lerp(NOON, t * 2.0)
	return NOON.lerp(EVENING, (t - 0.5) * 2.0)


## Outline on the plane y = ground of the shadow a box casts toward -toward_sun.
static func hull_on_ground(box: AABB, toward_sun: Vector3, ground: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in 8:
		var corner: Vector3 = box.get_endpoint(index)
		var lift: float = maxf(corner.y - ground, 0.0)
		var shift: Vector3 = toward_sun * (lift / toward_sun.y)
		points.append(Vector2(corner.x - shift.x, corner.z - shift.z))
		points.append(Vector2(corner.x, corner.z))
	return Geometry2D.convex_hull(points)

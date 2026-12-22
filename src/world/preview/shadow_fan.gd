class_name ShadowFan
extends Node3D
## The day's shadow of the building in hand, drawn on the ground in two layers the terrain
## shader reads:
## - fill: how many of the 16 sun samples shade a point; the ground there takes a cool
##   shade-blue tint that deepens with the hours of shade;
## - lines: the crisp outline of every second sample's shadow, coloured by the hour (morning
##   blue, midday gold, evening ember) over a dark under-stroke so it reads on any ground,
##   and a ring under every neighbour the placement changes (gain gold, loss red).
## Shadows are the scored boxes pushed along the sun, so the fan shows what the score uses.

const REGION: float = 26.0
const PIXELS: int = 512
const MORNING: Color = Color("4f86ff")
const MIDDAY: Color = Color("ffd84a")
const EVENING: Color = Color("ff5a2a")
## Every sample shades the fill; every OUTLINE_STEP-th sample (and the last) is outlined,
## so the fan reads as rays of the day instead of a web.
const OUTLINE_STEP: int = 2
const UNDER_STROKE: Color = Color(0.12, 0.1, 0.14, 0.5)
const LINE_WIDTH: float = 2.2
const UNDER_WIDTH: float = 5.0
const RING_WIDTH: float = 3.2
const RING_GROW: float = 0.14

var _fill_viewport: SubViewport
var _line_viewport: SubViewport
var _fill_canvas: Node2D
var _line_canvas: Node2D
var _terrain: TerrainView
var _shapes: Array[PackedVector2Array] = []
var _outlines: Array[PackedVector2Array] = []
var _outline_colours: Array[Color] = []
var _rings: Array[Rect2] = []
var _ring_colours: Array[Color] = []


func setup(terrain: TerrainView) -> void:
	_terrain = terrain


func _ready() -> void:
	_fill_viewport = _make_viewport("FanFill")
	_fill_canvas = Node2D.new()
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fill_canvas.material = add
	_fill_canvas.draw.connect(_draw_fill)
	_fill_viewport.add_child(_fill_canvas)
	_line_viewport = _make_viewport("FanLines")
	_line_canvas = Node2D.new()
	_line_canvas.draw.connect(_draw_lines)
	_line_viewport.add_child(_line_canvas)


## Draws the fan of a placement for a sun path, with rings under the changed neighbours
## (world footprint, points won or lost). Hidden when placed is null.
func show_for(placed: Placement, path: SunPath, changed: Dictionary[Rect2, int] = {}) -> void:
	if placed == null:
		hide_fan()
		return
	var corner: Vector2 = placed.centre() - Vector2.ONE * REGION * 0.5
	_shapes.clear()
	_outlines.clear()
	_outline_colours.clear()
	for index: int in SunPath.SAMPLES:
		var toward_sun: Vector3 = path.sample(index)
		if toward_sun.y <= 0.01:
			continue
		var outlined: bool = index % OUTLINE_STEP == 0 or index == SunPath.SAMPLES - 1
		for outline: PackedVector2Array in sample_shadow(placed, toward_sun):
			var pixels: PackedVector2Array = _to_pixels(outline, corner)
			_shapes.append(pixels)
			if outlined:
				_outlines.append(_closed(pixels))
				_outline_colours.append(sample_colour(index))
	_rings.clear()
	_ring_colours.clear()
	for area: Rect2 in changed:
		var grown: Rect2 = area.grow(RING_GROW)
		_rings.append(
			Rect2((grown.position - corner) / REGION * PIXELS, grown.size / REGION * PIXELS)
		)
		_ring_colours.append(Palette.positive() if changed[area] >= 0 else Palette.negative())
	_fill_canvas.queue_redraw()
	_line_canvas.queue_redraw()
	_fill_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_line_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_terrain.show_fan(
		_fill_viewport.get_texture(),
		_line_viewport.get_texture(),
		Rect2(corner, Vector2.ONE * REGION)
	)


func hide_fan() -> void:
	if _terrain:
		_terrain.show_fan(null, null, Rect2())


static func sample_colour(index: int) -> Color:
	var t: float = float(index) / float(SunPath.SAMPLES - 1)
	if t < 0.5:
		return MORNING.lerp(MIDDAY, t * 2.0)
	return MIDDAY.lerp(EVENING, (t - 0.5) * 2.0)


## The ground shadow of all the boxes of a placement for one sun direction: the union of
## the boxes' hulls (usually one outline).
static func sample_shadow(placed: Placement, toward_sun: Vector3) -> Array[PackedVector2Array]:
	var merged: Array[PackedVector2Array] = []
	for box: AABB in placed.boxes:
		var hull: PackedVector2Array = hull_on_ground(box, toward_sun, placed.base)
		var kept: Array[PackedVector2Array] = []
		for shape: PackedVector2Array in merged:
			var joined: Array[PackedVector2Array] = Geometry2D.merge_polygons(hull, shape)
			if joined.size() == 1:
				hull = joined[0]
			else:
				kept.append(shape)
		kept.append(hull)
		merged = kept
	return merged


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


func _draw_fill() -> void:
	var step: float = 1.0 / float(SunPath.SAMPLES)
	for shape: PackedVector2Array in _shapes:
		if shape.size() >= 3:
			_fill_canvas.draw_colored_polygon(shape, Color(step, step, step, 1.0))


func _draw_lines() -> void:
	for index: int in _rings.size():
		var tint: Color = _ring_colours[index]
		_line_canvas.draw_rect(_rings[index], Color(tint, 0.22), true)
		_line_canvas.draw_rect(_rings[index], UNDER_STROKE, false, RING_WIDTH + 2.5, true)
		_line_canvas.draw_rect(_rings[index], Color(tint, 0.95), false, RING_WIDTH, true)
	for outline: PackedVector2Array in _outlines:
		_line_canvas.draw_polyline(outline, UNDER_STROKE, UNDER_WIDTH, true)
	for index: int in _outlines.size():
		_line_canvas.draw_polyline(
			_outlines[index], Color(_outline_colours[index], 0.95), LINE_WIDTH, true
		)


func _make_viewport(viewport_name: String) -> SubViewport:
	var viewport: SubViewport = SubViewport.new()
	viewport.name = viewport_name
	viewport.size = Vector2i(PIXELS, PIXELS)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	# Render once empty so the texture never shows uninitialised memory.
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	return viewport


static func _to_pixels(outline: PackedVector2Array, corner: Vector2) -> PackedVector2Array:
	var pixels: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in outline:
		pixels.append((point - corner) / REGION * float(PIXELS))
	return pixels


static func _closed(shape: PackedVector2Array) -> PackedVector2Array:
	var closed: PackedVector2Array = shape.duplicate()
	if shape.size() > 0:
		closed.append(shape[0])
	return closed

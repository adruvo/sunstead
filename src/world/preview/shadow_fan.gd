class_name ShadowFan
extends Node3D
## The day's shadow of the building in hand, drawn on the ground in two layers the terrain
## shader reads:
## - fill: how many of the 16 sun samples shade a point; the ground there takes a cool
##   shade-blue tint that deepens with the hours of shade;
## - lines: the outline of every second sample's shadow, coloured by the hour (morning
##   blue, midday gold, evening ember), drawn like a soft brush stroke: a dark wash under it
##   so it reads on any ground, a faint glow of its own colour and a core with soft edges
##   and round joins; a ring under every neighbour the placement changes (gain gold,
##   loss red); and for buildings that count their neighbours, a dashed circle of their
##   reach painted on the ground.
## Shadows are the scored boxes pushed along the sun, so the fan shows what the score uses.

const REGION: float = 26.0
const FILL_PIXELS: int = 512
## The lines are drawn finer than the fill so the soft strokes stay smooth up close.
const LINE_PIXELS: int = 1024
const MORNING: Color = Color("4f86ff")
const MIDDAY: Color = Color("ffd84a")
const EVENING: Color = Color("ff5a2a")
## Colour-safe mode: the hours as a lightness ramp of one hue, dark morning to pale evening.
const SAFE_MORNING: Color = Color("1f2c52")
const SAFE_EVENING: Color = Color("f4e6b4")
## Every sample shades the fill; every OUTLINE_STEP-th sample (and the last) is outlined,
## so the fan reads as rays of the day instead of a web.
const OUTLINE_STEP: int = 2
## Stroke layers in line pixels: dark wash, glow and core. Their profile across the width
## comes from STROKE_PROFILE, so every edge is soft.
const WASH: Color = Color(0.1, 0.08, 0.14, 0.34)
const WASH_WIDTH: float = 13.0
const GLOW_ALPHA: float = 0.22
const GLOW_WIDTH: float = 20.0
const CORE_WIDTH: float = 6.5
## How far the hour colours lean toward warm paper, so they read as paint, not neon.
const PAINT_MIX: float = 0.06
const PAPER: Color = Color("fff1da")
const RING_WIDTH: float = 6.0
const RING_GROW: float = 0.14
const REACH_DASHES: int = 48
const REACH_WIDTH: float = 5.0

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
## Reach circle in line pixels: centre and radius (0: none).
var _reach_centre: Vector2 = Vector2.ZERO
var _reach_radius: float = 0.0
var _wash_lines: Array[Line2D] = []
var _glow_lines: Array[Line2D] = []
var _core_lines: Array[Line2D] = []
var _soft_profile: GradientTexture2D
var _core_profile: GradientTexture2D


func setup(terrain: TerrainView) -> void:
	_terrain = terrain


func _ready() -> void:
	_fill_viewport = _make_viewport("FanFill", FILL_PIXELS)
	_fill_canvas = Node2D.new()
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fill_canvas.material = add
	_fill_canvas.draw.connect(_draw_fill)
	_fill_viewport.add_child(_fill_canvas)
	_line_viewport = _make_viewport("FanLines", LINE_PIXELS)
	_line_canvas = Node2D.new()
	_line_canvas.draw.connect(_draw_rings)
	_line_viewport.add_child(_line_canvas)
	_soft_profile = stroke_profile(0.0)
	_core_profile = stroke_profile(0.42)


## Draws the fan of a placement for a sun path, with rings under the changed neighbours
## (world footprint, points won or lost) and the reach of a building that counts its
## neighbours (radius in cells, 0 for none). Hidden when placed is null.
func show_for(
	placed: Placement, path: SunPath, changed: Dictionary[Rect2, int] = {}, reach: float = 0.0
) -> void:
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
			_shapes.append(_to_pixels(outline, corner, FILL_PIXELS))
			if outlined:
				_outlines.append(_to_pixels(outline, corner, LINE_PIXELS))
				_outline_colours.append(paint_colour(index))
	_rings.clear()
	_ring_colours.clear()
	for area: Rect2 in changed:
		var grown: Rect2 = area.grow(RING_GROW)
		var scale: float = float(LINE_PIXELS) / REGION
		_rings.append(Rect2((grown.position - corner) * scale, grown.size * scale))
		_ring_colours.append(Palette.positive() if changed[area] >= 0 else Palette.negative())
	var pixel_scale: float = float(LINE_PIXELS) / REGION
	_reach_centre = (placed.centre() - corner) * pixel_scale
	_reach_radius = reach * pixel_scale
	_fill_canvas.queue_redraw()
	_line_canvas.queue_redraw()
	_update_strokes()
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
	if Palette.color_safe:
		return SAFE_MORNING.lerp(SAFE_EVENING, t)
	if t < 0.5:
		return MORNING.lerp(MIDDAY, t * 2.0)
	return MIDDAY.lerp(EVENING, (t - 0.5) * 2.0)


## The hour colour of a sample as the fan paints it: a little warmer and softer.
static func paint_colour(index: int) -> Color:
	return sample_colour(index).lerp(PAPER, PAINT_MIX)


## Alpha profile across a stroke (v from one edge to the other): 0 at the edges, 1 in the
## middle; core sets how wide the full-strength middle is (0 gives a soft bell).
static func stroke_profile(core: float) -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5 - core * 0.5, 0.5 + core * 0.5, 1.0])
	gradient.colors = PackedColorArray(
		[Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]
	)
	if core <= 0.0:
		gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		gradient.colors = PackedColorArray(
			[Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]
		)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 4
	texture.height = 32
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)
	return texture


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


func _draw_rings() -> void:
	if _reach_radius > 0.0:
		_draw_reach()
	for index: int in _rings.size():
		var tint: Color = _ring_colours[index]
		_line_canvas.draw_rect(_rings[index], Color(tint, 0.22), true)
		_line_canvas.draw_rect(_rings[index], WASH, false, RING_WIDTH + 5.0, true)
		_line_canvas.draw_rect(_rings[index], Color(tint, 0.95), false, RING_WIDTH, true)


## The reach: a faint wash inside and a dashed gold circle over a dark wash, so it reads
## on grass and sand without hiding the ground.
func _draw_reach() -> void:
	_line_canvas.draw_circle(_reach_centre, _reach_radius, Color(Palette.ACCENT, 0.07))
	var step: float = TAU / REACH_DASHES
	for dash: int in REACH_DASHES:
		var start: float = dash * step
		var end: float = start + step * 0.55
		_line_canvas.draw_arc(
			_reach_centre, _reach_radius, start, end, 6, WASH, REACH_WIDTH + 4.0, true
		)
		_line_canvas.draw_arc(
			_reach_centre,
			_reach_radius,
			start,
			end,
			6,
			Color(Palette.ACCENT, 0.9),
			REACH_WIDTH,
			true
		)


## Points the pooled strokes at the current outlines: all washes first, then all glows,
## then all cores, so a core is never covered by another hour's wash.
func _update_strokes() -> void:
	_fit_pool(_wash_lines, _outlines.size(), WASH_WIDTH, _soft_profile)
	_fit_pool(_glow_lines, _outlines.size(), GLOW_WIDTH, _soft_profile)
	_fit_pool(_core_lines, _outlines.size(), CORE_WIDTH, _core_profile)
	for index: int in _outlines.size():
		var colour: Color = _outline_colours[index]
		_wash_lines[index].points = _outlines[index]
		_wash_lines[index].default_color = WASH
		_glow_lines[index].points = _outlines[index]
		_glow_lines[index].default_color = Color(colour, GLOW_ALPHA)
		_core_lines[index].points = _outlines[index]
		_core_lines[index].default_color = colour


func _fit_pool(pool: Array[Line2D], count: int, width: float, profile: Texture2D) -> void:
	while pool.size() < count:
		var stroke: Line2D = Line2D.new()
		stroke.width = width
		stroke.closed = true
		stroke.joint_mode = Line2D.LINE_JOINT_ROUND
		stroke.begin_cap_mode = Line2D.LINE_CAP_ROUND
		stroke.end_cap_mode = Line2D.LINE_CAP_ROUND
		stroke.texture = profile
		stroke.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		stroke.antialiased = true
		_line_viewport.add_child(stroke)
		pool.append(stroke)
	for index: int in pool.size():
		pool[index].visible = index < count
	# Keep the layers in order: washes, glows, cores.
	for stroke: Line2D in _wash_lines:
		_line_viewport.move_child(stroke, -1)
	for stroke: Line2D in _glow_lines:
		_line_viewport.move_child(stroke, -1)
	for stroke: Line2D in _core_lines:
		_line_viewport.move_child(stroke, -1)


func _make_viewport(viewport_name: String, pixels: int) -> SubViewport:
	var viewport: SubViewport = SubViewport.new()
	viewport.name = viewport_name
	viewport.size = Vector2i(pixels, pixels)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	# Render once empty so the texture never shows uninitialised memory.
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	return viewport


static func _to_pixels(
	outline: PackedVector2Array, corner: Vector2, pixels: int
) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in outline:
		result.append((point - corner) / REGION * float(pixels))
	return result

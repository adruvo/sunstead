class_name VillageGround
extends Node2D
## Paints what the village does to the ground into a texture the terrain shader reads:
## red the footpaths (VillagePaths), green the trodden yard around each building, blue the
## soft contact shade at walls and tree trunks. Painted additively on the GPU, once per
## change of the village. View only, never scored.

const PIXELS: int = 512
const CHANNEL: float = 0.34
const PATH_WIDTHS: Array[float] = [0.34, 0.24, 0.14]
const YARD_GROWTH: Array[float] = [0.34, 0.22, 0.12]
const SHADE_GROWTH: Array[float] = [0.14, 0.08, 0.03]

var paths: Array[PackedVector2Array] = []
var viewport: SubViewport
var _state: IslandState
var _scale: float = 1.0


## Creates the viewport this canvas draws into; add the returned node to the tree.
func make_viewport(field_size: Vector2i) -> SubViewport:
	_scale = float(PIXELS) / float(maxi(field_size.x, field_size.y))
	viewport = SubViewport.new()
	viewport.name = "VillageGround"
	viewport.size = Vector2i(PIXELS, PIXELS)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var blend: CanvasItemMaterial = CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = blend
	viewport.add_child(self)
	return viewport


## World size covered by the texture (from x, z = 0).
func area_size() -> float:
	return float(PIXELS) / _scale


func paint(state: IslandState) -> void:
	_state = state
	paths = VillagePaths.build(state)
	queue_redraw()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	if _state == null:
		return
	for line: PackedVector2Array in paths:
		var pixels: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in line:
			pixels.append(point * _scale)
		for width: float in PATH_WIDTHS:
			draw_polyline(pixels, Color(CHANNEL, 0.0, 0.0), width * _scale, true)
	for placed: Placement in _state.placements:
		var body: Rect2 = footprint(placed)
		for grow: float in YARD_GROWTH:
			_rect(body.grow(grow), Color(0.0, CHANNEL, 0.0))
		for grow: float in SHADE_GROWTH:
			_rect(body.grow(grow), Color(0.0, 0.0, CHANNEL))
		var step: Vector2 = VillagePaths.doorstep(placed) * _scale
		draw_circle(step, 0.2 * _scale, Color(CHANNEL * 2.0, 0.0, 0.0), true, -1.0, true)
	for feature: IslandFeature in _state.terrain.features:
		var spots: Array[Vector2] = [Vector2(feature.position.x, feature.position.z)]
		if feature.kind == IslandFeature.Kind.LANDMARK:
			spots.clear()
			for cell: Vector2i in feature.cells:
				spots.append(Vector2(cell) + Vector2(0.5, 0.5))
		for spot: Vector2 in spots:
			for radius: float in [0.34, 0.24, 0.14]:
				draw_circle(
					spot * _scale,
					radius * feature.scale * _scale,
					Color(0.0, 0.0, CHANNEL),
					true,
					-1.0,
					true
				)


## The ground a building's scored boxes cover, in world x, z.
static func footprint(placed: Placement) -> Rect2:
	var merged: AABB = placed.bounds()
	return Rect2(merged.position.x, merged.position.z, merged.size.x, merged.size.z)


func _rect(area: Rect2, colour: Color) -> void:
	draw_rect(Rect2(area.position * _scale, area.size * _scale), colour, true, -1.0, true)

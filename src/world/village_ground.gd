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
## A landmark box that starts this close to the landmark's base stands on the ground.
const GROUND_REACH: float = 0.1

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
		if feature.kind == IslandFeature.Kind.LANDMARK:
			_landmark_shade(feature)
			continue
		var spot: Vector2 = Vector2(feature.position.x, feature.position.z)
		for radius: float in [0.34, 0.24, 0.14]:
			draw_circle(
				spot * _scale,
				radius * feature.scale * _scale,
				Color(0.0, 0.0, CHANNEL),
				true,
				-1.0,
				true
			)


## Contact shade under the parts of a landmark that stand on the ground (the willow's
## bole, not its crown).
func _landmark_shade(feature: IslandFeature) -> void:
	for part: AABB in feature.boxes:
		if part.position.y > feature.position.y + GROUND_REACH:
			continue
		var body: Rect2 = Rect2(part.position.x, part.position.z, part.size.x, part.size.z)
		for grow: float in SHADE_GROWTH:
			_rect(body.grow(grow), Color(0.0, 0.0, CHANNEL))


## The ground a building's scored boxes cover, in world x, z.
static func footprint(placed: Placement) -> Rect2:
	var merged: AABB = placed.bounds()
	return Rect2(merged.position.x, merged.position.z, merged.size.x, merged.size.z)


func _rect(area: Rect2, colour: Color) -> void:
	draw_rect(Rect2(area.position * _scale, area.size * _scale), colour, true, -1.0, true)

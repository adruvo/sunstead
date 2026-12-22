class_name Badges
extends Node3D
## Floating marks over buildings: what a placement would win or cost each of them, and the
## result of the building in hand. Gains carry a sun, losses a cloud, so colour is never
## the only signal.

const LIFT: float = 0.55
const PIXEL: float = 0.009

var show_numbers: bool = true
var _pool: Array[Node3D] = []
var _used: int = 0


## Puts one badge at a point. Call begin() first and finish() after the last one.
func add(at: Vector3, amount: int, big: bool = false) -> void:
	var badge: Node3D = _take()
	badge.position = at + Vector3.UP * LIFT
	var icon: Sprite3D = badge.get_child(0)
	var label: Label3D = badge.get_child(1)
	var gain: bool = amount >= 0
	var tint: Color = Palette.positive() if gain else Palette.negative()
	icon.texture = IconPainter.texture(IconPainter.Icon.SUN if gain else IconPainter.Icon.CLOUD)
	icon.modulate = tint
	label.text = ("+%d" % amount) if gain else str(amount)
	label.modulate = tint.lightened(0.35)
	label.visible = show_numbers
	var scale_factor: float = 1.45 if big else 1.0
	badge.scale = Vector3.ONE * scale_factor


func begin() -> void:
	_used = 0


func finish() -> void:
	for index: int in _pool.size():
		_pool[index].visible = index < _used


func clear() -> void:
	begin()
	finish()


func _take() -> Node3D:
	if _used >= _pool.size():
		_pool.append(_make())
	var badge: Node3D = _pool[_used]
	badge.visible = true
	_used += 1
	return badge


func _make() -> Node3D:
	var badge: Node3D = Node3D.new()
	var icon: Sprite3D = Sprite3D.new()
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.no_depth_test = true
	icon.pixel_size = PIXEL * 0.5
	icon.render_priority = 3
	icon.offset = Vector2(-40.0, 0.0)
	icon.shaded = false
	icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	badge.add_child(icon)
	var label: Label3D = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = PIXEL
	label.font_size = 48
	label.outline_size = 14
	label.outline_modulate = Color(Palette.BACKGROUND, 0.85)
	label.font = load(ThemeBuilder.FONT_PATH)
	label.render_priority = 4
	label.outline_render_priority = 3
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.offset = Vector2(12.0, 0.0)
	badge.add_child(label)
	add_child(badge)
	return badge

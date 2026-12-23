class_name CapsuleTitle
extends Control
## The Sunstead logo lockup for the store capsules (tools/capsules.gd): the gold sun mark
## over the serif title in warm white, with a soft dark glow behind the letters and a calm
## pool of deep sea colour under the whole lockup, so it reads on any picture and at the
## size of the search list. Layouts: "right" (a wide capsule: the lockup in the right part),
## "side" (the small capsule: a larger title filling the right part, the mark beside it),
## "top" (a tall capsule: the lockup across the top).

const TEXT: String = "Sunstead"
const GLOW: Color = Color(0.06, 0.09, 0.14, 0.62)
const POOL: Color = Color("0f2f3d")

var layout: String = "right"
var _font: Font


func _init(capsule_size: Vector2i, where: String, theme_used: Theme) -> void:
	size = Vector2(capsule_size)
	layout = where
	theme = theme_used
	_font = theme_used.get_font(&"font", &"TitleLabel")
	var area: Rect2 = _area()
	add_child(_pool(area))
	var mark_side: float = area.size.y * (0.3 if layout != "side" else 0.4)
	var title_rect: Rect2 = area
	var mark: SunMark = SunMark.new()
	if layout == "side":
		mark.size = Vector2(mark_side, mark_side)
		mark.position = Vector2(area.position.x, area.get_center().y - mark_side * 0.5)
		title_rect = Rect2(
			area.position + Vector2(mark_side * 0.92, 0.0),
			area.size - Vector2(mark_side * 0.92, 0.0)
		)
	else:
		mark.size = Vector2(mark_side, mark_side)
		mark.position = Vector2(area.get_center().x - mark_side * 0.5, area.position.y)
		title_rect = Rect2(
			area.position + Vector2(0.0, mark_side * 0.9),
			area.size - Vector2(0.0, mark_side * 0.9)
		)
	add_child(mark)
	add_child(_label(title_rect))


## Where the lockup sits, as a share of the capsule.
func _area() -> Rect2:
	match layout:
		"side":
			return Rect2(size * Vector2(0.4, 0.1), size * Vector2(0.58, 0.8))
		"top":
			return Rect2(size * Vector2(0.08, 0.04), size * Vector2(0.84, 0.3))
		_:
			return Rect2(size * Vector2(0.58, 0.12), size * Vector2(0.39, 0.42))


## A soft radial pool of deep sea colour under the lockup: calm space for the letters.
func _pool(area: Rect2) -> TextureRect:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(POOL, 0.5))
	gradient.set_color(1, Color(POOL, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var pool: TextureRect = TextureRect.new()
	pool.texture = texture
	pool.stretch_mode = TextureRect.STRETCH_SCALE
	pool.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var grown: Rect2 = area.grow_individual(
		area.size.x * 0.3, area.size.y * 0.35, area.size.x * 0.3, area.size.y * 0.35
	)
	pool.position = grown.position
	pool.size = grown.size
	return pool


## The title as large as fits the rectangle.
func _label(rect: Rect2) -> Label:
	var label: Label = Label.new()
	label.text = TEXT
	label.theme_type_variation = &"TitleLabel"
	var at_hundred: Vector2 = _font.get_string_size(TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 100)
	var by_width: float = rect.size.x / at_hundred.x * 100.0
	var by_height: float = rect.size.y / at_hundred.y * 100.0
	var font_size: int = int(minf(by_width, by_height) * 0.96)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_shadow_color", GLOW)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", maxi(2, font_size / 28))
	label.add_theme_constant_override("shadow_outline_size", maxi(8, font_size / 6))
	label.add_theme_constant_override("outline_size", maxi(4, font_size / 22))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER if layout == "side" else VERTICAL_ALIGNMENT_TOP
	)
	label.position = rect.position
	label.size = rect.size
	return label


## The logomark: a sun disc with short rays in the game's gold, with a dark rim so it
## holds on bright water too.
class SunMark:
	extends Control

	func _draw() -> void:
		var centre: Vector2 = size * 0.5
		var radius: float = size.x * 0.24
		var width: float = maxf(size.x * 0.055, 2.0)
		for pass_index: int in 2:
			var colour: Color = CapsuleTitle.GLOW if pass_index == 0 else Palette.ACCENT
			var grow: float = width * 0.9 if pass_index == 0 else 0.0
			for ray: int in 12:
				var angle: float = TAU * float(ray) / 12.0
				var way: Vector2 = Vector2(cos(angle), sin(angle))
				draw_line(
					centre + way * (radius * 1.35 - grow * 0.5),
					centre + way * (radius * 1.85 + grow * 0.5),
					colour,
					width + grow,
					true
				)
			draw_circle(centre, radius + grow * 0.5, colour)

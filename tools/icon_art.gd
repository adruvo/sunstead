extends RefCounted
## The picture on the app icon. Every game draws its own here, tools/build_icon.gd turns it
## into files. Keep the subject inside the middle 60 percent of the layer: launchers cut the
## rest away.


func background(size: int) -> Node:
	var rect: ColorRect = ColorRect.new()
	rect.color = Palette.BACKGROUND_GLOW
	rect.size = Vector2(size, size)
	return rect


func foreground(size: int) -> Node:
	var art: Control = Control.new()
	art.size = Vector2(size, size)
	art.draw.connect(_draw_play.bind(art, float(size)))
	return art


## Placeholder: a play sign in a ring.
static func _draw_play(art: Control, size: float) -> void:
	var middle: Vector2 = Vector2(size, size) * 0.5
	art.draw_arc(middle, size * 0.22, 0.0, TAU, 128, Palette.ACCENT, size * 0.045, true)
	var points: PackedVector2Array = PackedVector2Array()
	for corner: int in 3:
		points.append(middle + Vector2.from_angle(TAU * corner / 3.0) * size * 0.11)
	art.draw_colored_polygon(points, Palette.TEXT)

extends RefCounted
## The picture on the app icon. Every game draws its own here, tools/build_icon.gd turns it
## into files. Keep the subject inside the middle 60 percent of the layer: launchers cut the
## rest away.


func background(size: int) -> Node:
	var rect: ColorRect = ColorRect.new()
	rect.color = Palette.BACKGROUND_DEEP
	rect.size = Vector2(size, size)
	return rect


func foreground(size: int) -> Node:
	var art: Control = Control.new()
	art.size = Vector2(size, size)
	art.draw.connect(_draw_island.bind(art, float(size)))
	return art


## The game in one picture: a low sun, an island, a house and its long evening shadow.
static func _draw_island(art: Control, size: float) -> void:
	var unit: float = size / 100.0
	var middle: Vector2 = Vector2(size, size) * 0.5
	var sun: Vector2 = middle + Vector2(13.0, -14.0) * unit
	for ray: int in 10:
		var way: Vector2 = Vector2.from_angle(TAU * ray / 10.0)
		var side: Vector2 = way.orthogonal() * 1.1 * unit
		var base: Vector2 = sun + way * 9.0 * unit
		var tip: Vector2 = sun + way * 13.5 * unit
		art.draw_colored_polygon(
			PackedVector2Array([base - side, tip, base + side]), Palette.ACCENT
		)
	art.draw_circle(sun, 7.0 * unit, Palette.ACCENT_BRIGHT, true, -1.0, true)
	var island: PackedVector2Array = _ellipse(
		middle + Vector2(0.0, 12.0) * unit, 27.0 * unit, 9.0 * unit
	)
	art.draw_colored_polygon(island, Color("d9c28f"))
	var grass: PackedVector2Array = _ellipse(
		middle + Vector2(0.0, 10.5) * unit, 24.0 * unit, 7.5 * unit
	)
	art.draw_colored_polygon(grass, Color("6f8f3a"))
	var foot: Vector2 = middle + Vector2(-1.0, 10.0) * unit
	var shadow: PackedVector2Array = PackedVector2Array(
		[
			foot + Vector2(-6.0, 0.0) * unit,
			foot + Vector2(6.0, 0.0) * unit,
			foot + Vector2(-9.0, 5.5) * unit,
			foot + Vector2(-21.0, 5.5) * unit,
		]
	)
	art.draw_colored_polygon(shadow, Color(Palette.SHADE, 0.85))
	var wall: Rect2 = Rect2(foot + Vector2(-6.0, -11.0) * unit, Vector2(12.0, 11.0) * unit)
	art.draw_rect(wall, Palette.SURFACE_RAISED)
	var roof: PackedVector2Array = PackedVector2Array(
		[
			foot + Vector2(-8.0, -10.0) * unit,
			foot + Vector2(0.0, -19.0) * unit,
			foot + Vector2(8.0, -10.0) * unit,
		]
	)
	art.draw_colored_polygon(roof, Palette.EMBER)
	art.draw_rect(
		Rect2(foot + Vector2(-1.8, -6.0) * unit, Vector2(3.6, 6.0) * unit), Palette.ACCENT_DEEP
	)


static func _ellipse(centre: Vector2, radius_x: float, radius_y: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in 48:
		var angle: float = TAU * step / 48.0
		points.append(centre + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points

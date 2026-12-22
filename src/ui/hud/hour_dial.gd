class_name HourDial
extends PanelContainer
## The viewing hour: a small arc from sunrise to sunset with the sun on it, and the clock.

const ARC_SIZE: Vector2 = Vector2(220.0, 92.0)

var _arc: Control
var _clock: Label
var _sunrise: float = 6.0
var _sunset: float = 18.0
var _hour: float = 15.0


func _ready() -> void:
	theme_type_variation = &"HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	_arc = Control.new()
	_arc.custom_minimum_size = ARC_SIZE
	_arc.draw.connect(_draw_arc)
	column.add_child(_arc)
	_clock = Label.new()
	_clock.name = "Clock"
	_clock.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.theme_type_variation = &"AccentLabel"
	column.add_child(_clock)


func show_hour(path: SunPath, hour: float) -> void:
	_sunrise = path.sunrise_hour()
	_sunset = path.sunset_hour()
	_hour = hour
	_clock.text = clock_text(hour)
	_arc.queue_redraw()


static func clock_text(hour: float) -> String:
	var minutes: int = roundi(hour * 60.0)
	minutes = int(minutes / 15.0) * 15
	return "%d:%02d" % [posmod(floori(minutes / 60.0), 24), posmod(minutes, 60)]


func _draw_arc() -> void:
	var centre: Vector2 = Vector2(ARC_SIZE.x * 0.5, ARC_SIZE.y - 8.0)
	var radius: float = ARC_SIZE.x * 0.42
	_arc.draw_line(
		centre - Vector2(radius + 10.0, 0.0),
		centre + Vector2(radius + 10.0, 0.0),
		Palette.OUTLINE_BRIGHT,
		2.0,
		true
	)
	_arc.draw_arc(centre, radius, PI, TAU, 48, Palette.OUTLINE_BRIGHT, 3.0, true)
	var share: float = clampf(inverse_lerp(_sunrise, _sunset, _hour), 0.0, 1.0)
	_arc.draw_arc(centre, radius, PI, PI + PI * share, 48, Palette.ACCENT, 5.0, true)
	var sun_at: Vector2 = centre + Vector2.from_angle(PI + PI * share) * radius
	var sun: Texture2D = IconPainter.texture(IconPainter.Icon.SUN)
	var icon_size: Vector2 = Vector2(40.0, 40.0)
	_arc.draw_texture_rect(sun, Rect2(sun_at - icon_size * 0.5, icon_size), false, Palette.ACCENT)

class_name SeasonMap
extends Control
## The campaign drawn as an old sea chart: a pale sea with wave marks, a soft wash of
## colour for each season with its name, the dotted route from island to island in
## campaign order and a compass rose. The islands themselves are IslandMarker buttons
## placed on it; focus moves along the route with keys, pad and mouse.

signal island_focused(island: IslandDef)
signal island_chosen(island: IslandDef)

const SEA: Color = Color("cfe2dc")
const SEA_EDGE: Color = Color("a9c9c3")
const WAVE: Color = Color("8db5ae")
const ROUTE: Color = Color("8a5a36")
const SEASON_TINTS: Dictionary[Seasons.Season, Color] = {
	Seasons.Season.SPRING: Color("9fc06a"),
	Seasons.Season.SUMMER: Color("f2c95a"),
	Seasons.Season.AUTUMN: Color("e0843a"),
	Seasons.Season.WINTER: Color("7fa3d6"),
}
const RADIUS: float = 26.0
const WAVE_STEP: float = 96.0

var markers: Array[IslandMarker] = []
var _serif: Font


func _ready() -> void:
	clip_contents = true
	_serif = load(ThemeBuilder.SERIF_PATH)
	resized.connect(_layout)


## Puts a marker on the map for every campaign island; open is the list of ids open.
func show_islands(open: Array[String], save: Dictionary) -> void:
	for marker: IslandMarker in markers:
		marker.queue_free()
	markers.clear()
	for id: StringName in Islands.CAMPAIGN:
		var island: IslandDef = Islands.by_id(id)
		var marker: IslandMarker = IslandMarker.new()
		marker.setup(island, open.has(String(id)), Progress.suns(save, String(id)))
		marker.focus_entered.connect(_on_focus.bind(marker))
		marker.mouse_entered.connect(marker.grab_focus)
		marker.pressed.connect(_on_pressed.bind(marker))
		add_child(marker)
		markers.append(marker)
	for index: int in markers.size():
		var previous: IslandMarker = markers[posmod(index - 1, markers.size())]
		var following: IslandMarker = markers[(index + 1) % markers.size()]
		var here: IslandMarker = markers[index]
		for side: Side in [SIDE_LEFT, SIDE_TOP]:
			here.set_focus_neighbor(side, here.get_path_to(previous))
		for side: Side in [SIDE_RIGHT, SIDE_BOTTOM]:
			here.set_focus_neighbor(side, here.get_path_to(following))
	_layout()


func marker_for(id: StringName) -> IslandMarker:
	for marker: IslandMarker in markers:
		if marker.island.id == id:
			return marker
	return null


func _layout() -> void:
	for marker: IslandMarker in markers:
		var spot: Vector2 = marker.island.map_spot * size
		marker.size = marker.custom_minimum_size
		marker.position = (spot - marker.size * 0.5).clamp(Vector2.ZERO, size - marker.size)
	queue_redraw()


func _on_focus(marker: IslandMarker) -> void:
	for other: IslandMarker in markers:
		other.set_pressed_no_signal(other == marker)
	island_focused.emit(marker.island)
	queue_redraw()


func _on_pressed(marker: IslandMarker) -> void:
	marker.set_pressed_no_signal(true)
	island_chosen.emit(marker.island)


func _draw() -> void:
	var sea: StyleBoxFlat = StyleBoxFlat.new()
	sea.bg_color = SEA
	sea.border_color = SEA_EDGE
	sea.set_border_width_all(3)
	sea.set_corner_radius_all(int(RADIUS))
	sea.anti_aliasing_size = 1.5
	draw_style_box(sea, Rect2(Vector2.ZERO, size))
	_draw_waves()
	_draw_seasons()
	_draw_route()
	_draw_compass(Vector2(size.x - 92.0, size.y - 96.0), 54.0)


func _draw_waves() -> void:
	var rows: int = ceili(size.y / WAVE_STEP)
	var columns: int = ceili(size.x / WAVE_STEP)
	for row: int in rows:
		for column: int in columns:
			var shift: float = 0.5 * WAVE_STEP if row % 2 == 1 else 0.0
			var at: Vector2 = Vector2(column * WAVE_STEP + shift + 30.0, row * WAVE_STEP + 40.0)
			var wobble: float = float((row * 7 + column * 13) % 5) * 6.0
			at += Vector2(wobble, -wobble * 0.5)
			for crest: int in 2:
				var centre: Vector2 = at + Vector2(crest * 16.0, 0.0)
				draw_arc(centre, 9.0, PI * 1.1, PI * 1.9, 8, Color(WAVE, 0.55), 2.5, true)


## Each season gets a soft wash around its islands and its name above them.
func _draw_seasons() -> void:
	for season: Seasons.Season in SEASON_TINTS:
		var spots: Array[Vector2] = []
		for marker: IslandMarker in markers:
			if marker.island.season == season:
				spots.append(marker.anchor_point())
		if spots.is_empty():
			continue
		var tint: Color = SEASON_TINTS[season]
		var top: float = INF
		var middle: Vector2 = Vector2.ZERO
		var reach: float = minf(size.x, size.y) * 0.17
		for spot: Vector2 in spots:
			for ring: int in 3:
				draw_circle(spot, reach * (1.0 - ring * 0.17), Color(tint, 0.1), true, -1.0, true)
			top = minf(top, spot.y)
			middle += spot
		middle /= float(spots.size())
		var title: String = tr(Seasons.name_key(season)).to_upper()
		var font_size: int = 34
		var width: float = _serif.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var at: Vector2 = Vector2(middle.x - width * 0.5, maxf(top - reach * 0.8, 44.0))
		draw_string(
			_serif, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint.darkened(0.45)
		)


## Dashes along a smooth curve through the islands in campaign order.
func _draw_route() -> void:
	if markers.size() < 2:
		return
	var points: PackedVector2Array = PackedVector2Array()
	for marker: IslandMarker in markers:
		points.append(marker.anchor_point())
	var curve: Curve2D = Curve2D.new()
	for index: int in points.size():
		var previous: Vector2 = points[maxi(index - 1, 0)]
		var following: Vector2 = points[mini(index + 1, points.size() - 1)]
		var tangent: Vector2 = (following - previous) * 0.22
		curve.add_point(points[index], -tangent, tangent)
	var path: PackedVector2Array = curve.tessellate_even_length(6, 14.0)
	for index: int in range(0, path.size() - 1, 2):
		var to: Vector2 = path[mini(index + 1, path.size() - 1)]
		var open: bool = _segment_open(path[index])
		draw_line(path[index], to, Color(ROUTE, 0.75 if open else 0.3), 4.0, true)


## The route is drawn strong up to the last open island.
func _segment_open(point: Vector2) -> bool:
	var reach: int = 0
	for index: int in markers.size():
		if markers[index].is_open:
			reach = index
	var closest: int = 0
	var best: float = INF
	for index: int in markers.size():
		var gap: float = point.distance_to(markers[index].anchor_point())
		if gap < best:
			best = gap
			closest = index
	return closest <= reach


func _draw_compass(centre: Vector2, reach: float) -> void:
	draw_circle(centre, reach * 0.62, Color(Palette.SURFACE_RAISED, 0.7), true, -1.0, true)
	draw_arc(centre, reach * 0.62, 0.0, TAU, 40, Color(ROUTE, 0.6), 2.0, true)
	for quarter: int in 4:
		var angle: float = quarter * PI * 0.5 - PI * 0.5
		var tip: Vector2 = centre + Vector2.from_angle(angle) * reach
		var side: Vector2 = Vector2.from_angle(angle + PI * 0.5) * reach * 0.16
		var colour: Color = Palette.EMBER if quarter == 0 else Color(ROUTE, 0.85)
		draw_colored_polygon(PackedVector2Array([tip, centre + side, centre - side]), colour)
	var north: String = tr("MAP_NORTH")
	var width: float = _serif.get_string_size(north, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var at: Vector2 = centre + Vector2(-width * 0.5, -reach - 8.0)
	draw_string(_serif, at, north, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ROUTE.darkened(0.3))

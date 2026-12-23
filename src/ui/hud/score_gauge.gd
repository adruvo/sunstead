class_name ScoreGauge
extends PanelContainer
## Score at the top of the screen: the number, a bar of light that fills toward the score
## that ends the week, and the three suns of the season (campaign islands only: endless
## and daily islands have no suns, only weeks).

const BAR_SIZE: Vector2 = Vector2(360.0, 14.0)

var _score: Label
var _goal: Label
var _bar: Control
var _suns: Array[TextureRect] = []
var _sun_row: HBoxContainer
var _fill: float = 0.0
var _shown_score: float = 0.0
var _target_score: int = 0
var _lit: int = -1


func _ready() -> void:
	theme_type_variation = &"HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 18)
	column.add_child(top)
	_score = Label.new()
	_score.name = "Score"
	_score.theme_type_variation = &"ScoreLabel"
	_score.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	top.add_child(_score)
	var suns: HBoxContainer = HBoxContainer.new()
	suns.add_theme_constant_override("separation", 2)
	top.add_child(suns)
	_sun_row = suns
	for index: int in 3:
		var sun: TextureRect = TextureRect.new()
		sun.texture = IconPainter.texture(IconPainter.Icon.SUN)
		sun.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sun.custom_minimum_size = Vector2(44.0, 44.0)
		sun.pivot_offset = Vector2(22.0, 22.0)
		suns.add_child(sun)
		_suns.append(sun)
	_bar = Control.new()
	_bar.custom_minimum_size = BAR_SIZE
	_bar.draw.connect(_draw_bar)
	column.add_child(_bar)
	_goal = Label.new()
	_goal.name = "Goal"
	_goal.theme_type_variation = &"DimLabel"
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_goal)


func _process(delta: float) -> void:
	if absf(_shown_score - _target_score) < 0.5:
		return
	var speed: float = 1.0 if Juice.reduced_motion else 1.0 - exp(-8.0 * delta)
	_shown_score = lerpf(_shown_score, float(_target_score), speed)
	_score.text = "%d" % roundi(_shown_score)


func show_run(run: RunState) -> void:
	var gained_sun: bool = _lit >= 0 and run.suns() > _lit
	_lit = run.suns()
	_target_score = run.score
	if _score.text.is_empty():
		_shown_score = run.score
		_score.text = "%d" % run.score
	var goal: int = run.next_threshold()
	if goal < 0:
		var next_sun: int = _next_sun(run)
		_goal.text = (
			tr("HUD_LAST_WEEK") if next_sun < 0 else tr("HUD_NEXT_SUN").format({"score": next_sun})
		)
		_fill = 1.0 if next_sun < 0 else clampf(float(run.score) / float(next_sun), 0.0, 1.0)
	else:
		var start: int = run.previous_threshold()
		_goal.text = tr("HUD_NEXT_WEEK").format({"score": goal})
		_fill = clampf(float(run.score - start) / float(maxi(goal - start, 1)), 0.0, 1.0)
	_sun_row.visible = run.island.suns.size() == _suns.size()
	if not _sun_row.visible:
		_bar.queue_redraw()
		return
	for index: int in _suns.size():
		var lit: bool = index < run.suns()
		_suns[index].modulate = Palette.ACCENT if lit else Color(Palette.OUTLINE_BRIGHT, 0.45)
		_suns[index].tooltip_text = "%d" % run.island.suns[index]
		if lit and gained_sun and index == run.suns() - 1:
			Juice.punch(_suns[index], 0.5, 0.4)
	_bar.queue_redraw()


static func _next_sun(run: RunState) -> int:
	for goal: int in run.island.suns:
		if run.score < goal:
			return goal
	return -1


func _draw_bar() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, _bar.size)
	var radius: float = rect.size.y * 0.5
	_bar.draw_style_box(_round(Color(Palette.OUTLINE, 0.8), radius), rect)
	if _fill > 0.0:
		var filled: Rect2 = Rect2(
			rect.position, Vector2(maxf(rect.size.x * _fill, radius * 2.0), rect.size.y)
		)
		_bar.draw_style_box(_round(Palette.ACCENT, radius), filled)


static func _round(colour: Color, radius: float) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing_size = 1.0
	return box

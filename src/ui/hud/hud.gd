class_name Hud
extends Control
## Everything drawn over the island while playing. Shows the run; the island scene tells
## it what changed and listens to its signals.

signal card_chosen(building: StringName)
signal pack_chosen(slot: int)

const MONTH_DAYS: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const MARGIN: float = 28.0
## Widest a hint line may grow before it wraps; it sits in the corner beside the cards,
## where the sea is, so it never covers the island.
const HINT_WIDTH: float = 500.0

var score: ScoreGauge
var hand: HandBar
var hour_dial: HourDial
var packs: PackChoice
var results: ResultsPanel
var hint_label: Label
var _date_title: Label
var _date_line: Label
var _info: Label
var _info_panel: PanelContainer
var _info_icon: TextureRect
var _hint_panel: PanelContainer
var _banner: Label
var _banner_line: Label
var _banner_box: VBoxContainer
var _glyphs: VBoxContainer
var _corner: VBoxContainer
var _bottom: VBoxContainer
var _date_panel: PanelContainer


func _ready() -> void:
	name = "Hud"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_date()
	score = ScoreGauge.new()
	_place(score, Control.PRESET_CENTER_TOP, Vector2(0.0, MARGIN))
	hour_dial = HourDial.new()
	_place(hour_dial, Control.PRESET_BOTTOM_RIGHT, Vector2(-MARGIN, -MARGIN))
	_build_bottom()
	_glyphs = VBoxContainer.new()
	_glyphs.name = "Glyphs"
	_glyphs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyphs.add_theme_constant_override("separation", 6)
	var glyph_actions: Array[StringName] = [&"rotate", &"timelapse", &"undo", &"pause"]
	var glyph_texts: Array[String] = ["HUD_ROTATE", "HUD_DAY", "HUD_UNDO", "HINT_PAUSE"]
	for index: int in glyph_actions.size():
		var row: HintBar = HintBar.new()
		row.text_variation = &"HudSmallLabel"
		row.set_hints([glyph_actions[index]], [glyph_texts[index]])
		_glyphs.add_child(row)
	_corner = VBoxContainer.new()
	_corner.name = "Corner"
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner.alignment = BoxContainer.ALIGNMENT_END
	_corner.add_theme_constant_override("separation", 18)
	_build_hint()
	_corner.add_child(_glyphs)
	_place(_corner, Control.PRESET_BOTTOM_LEFT, Vector2(MARGIN, -MARGIN))
	_build_banner()
	packs = PackChoice.new()
	packs.name = "Packs"
	_place(packs, Control.PRESET_CENTER, Vector2.ZERO)
	packs.chosen.connect(pack_chosen.emit)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	results = ResultsPanel.new()
	centre.add_child(results)


## Refreshes everything that depends on the run.
func show_run(run: RunState, selected: StringName) -> void:
	score.show_run(run)
	hand.show_hand(run.hand, selected)
	_date_title.text = run.island.name_key()
	var day: Vector2i = date_of(run.island.day_of_week(run.week))
	_date_line.text = (
		tr("HUD_WEEK_DATE" if run.island.weeks > 0 else "HUD_WEEK_SEASON_DATE")
		. format(
			{
				"week": run.week + 1,
				"weeks": run.island.weeks,
				"season": tr(Seasons.name_key(run.season())),
				"day": day.y,
				"month": tr("MONTH_%d" % day.x),
			}
		)
	)
	show_building(selected)


func show_building(id: StringName) -> void:
	_info_panel.visible = id != &""
	if id == &"":
		return
	var kind: BuildingKind = Buildings.by_id(id)
	_info.text = (
		tr("BUILDING_" + String(id).to_upper()) + "  ·  " + tr("WISH_" + String(id).to_upper())
	)
	_info_icon.texture = IconPainter.texture(IconPainter.for_rule(kind.rule))
	_info_icon.modulate = Palette.wish(kind.rule != BuildingKind.Rule.SHADE)


## One onboarding line in the corner beside the cards, above the controls; "" hides it.
func show_hint(key: String) -> void:
	if key.is_empty():
		_hint_panel.visible = false
		return
	hint_label.text = key
	var font: Font = hint_label.get_theme_font(&"font")
	var font_size: int = hint_label.get_theme_font_size(&"font_size")
	var width: float = font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	hint_label.custom_minimum_size.x = minf(ceilf(width) + 2.0, HINT_WIDTH)
	if not _hint_panel.visible:
		_hint_panel.visible = true
		Juice.fade_in(_hint_panel, 0.25)


## Fades the hint out while the pointer is over it (a zoomed-in view can put the island
## under the corner), so it never hides the spot being chosen.
func avoid_pointer(screen: Vector2) -> void:
	if not _hint_panel.visible:
		return
	var over: bool = _hint_panel.get_global_rect().grow(24.0).has_point(screen)
	_hint_panel.modulate.a = 0.12 if over else 1.0


func hint_text() -> String:
	return hint_label.text if _hint_panel.visible else ""


## Big title across the top that fades away ("Week 4" / "The sun sits lower now.").
func show_banner(title: String, line: String) -> void:
	_banner.text = title
	_banner_line.text = line
	_banner_box.visible = true
	_banner_box.modulate.a = 1.0
	var tween: Tween = create_tween()
	tween.tween_interval(2.4)
	tween.tween_property(_banner_box, "modulate:a", 0.0, 0.8)
	tween.tween_callback(_banner_box.hide)


## Hides the playing HUD (time-lapse, results); the banner and panels stay.
func set_playing_visible(shown: bool) -> void:
	_bottom.visible = shown
	_glyphs.visible = shown
	_date_panel.visible = shown


## Month (1-12) and day of a day of the year (1-365; later days run into the next year).
static func date_of(day_of_year: int) -> Vector2i:
	var left: int = posmod(day_of_year - 1, 365) + 1
	for month: int in MONTH_DAYS.size():
		if left <= MONTH_DAYS[month]:
			return Vector2i(month + 1, left)
		left -= MONTH_DAYS[month]
	return Vector2i(12, 31)


func _build_date() -> void:
	_date_panel = PanelContainer.new()
	_date_panel.theme_type_variation = &"HudPanel"
	_date_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	_date_panel.add_child(column)
	_date_title = Label.new()
	_date_title.theme_type_variation = &"HeaderLabel"
	_date_title.add_theme_font_size_override("font_size", 40)
	column.add_child(_date_title)
	_date_line = Label.new()
	_date_line.theme_type_variation = &"DimLabel"
	_date_line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	column.add_child(_date_line)
	_place(_date_panel, Control.PRESET_TOP_LEFT, Vector2(MARGIN, MARGIN))


func _build_bottom() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	_bottom = column
	column.name = "Bottom"
	column.alignment = BoxContainer.ALIGNMENT_END
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_panel = PanelContainer.new()
	_info_panel.theme_type_variation = &"HudPanel"
	_info_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var info_row: HBoxContainer = HBoxContainer.new()
	_info_panel.add_child(info_row)
	_info_icon = TextureRect.new()
	_info_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_info_icon.custom_minimum_size = Vector2(36.0, 36.0)
	_info_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_row.add_child(_info_icon)
	_info = Label.new()
	_info.name = "Info"
	_info.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	info_row.add_child(_info)
	column.add_child(_info_panel)
	hand = HandBar.new()
	hand.name = "Hand"
	hand.card_chosen.connect(card_chosen.emit)
	column.add_child(hand)
	_place(column, Control.PRESET_CENTER_BOTTOM, Vector2(0.0, -MARGIN))


func _build_hint() -> void:
	_hint_panel = PanelContainer.new()
	_hint_panel.name = "HintPanel"
	_hint_panel.theme_type_variation = &"ToastPanel"
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_hint_panel.visible = false
	hint_label = Label.new()
	hint_label.name = "Hint"
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_panel.add_child(hint_label)
	_corner.add_child(_hint_panel)


func _build_banner() -> void:
	_banner_box = VBoxContainer.new()
	_banner_box.name = "Banner"
	_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner = Label.new()
	_banner.theme_type_variation = &"TitleLabel"
	_banner.add_theme_font_size_override("font_size", 96)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_banner_box.add_child(_banner)
	_banner_line = Label.new()
	_banner_line.theme_type_variation = &"HudLabel"
	_banner_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_banner_box.add_child(_banner_line)
	_banner_box.visible = false
	_place(_banner_box, Control.PRESET_CENTER_TOP, Vector2(0.0, 220.0))


func _place(control: Control, preset: Control.LayoutPreset, shift: Vector2) -> void:
	add_child(control)
	control.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	var centred: bool = preset in [PRESET_CENTER_TOP, PRESET_CENTER_BOTTOM, PRESET_CENTER]
	var right: bool = preset in [PRESET_TOP_RIGHT, PRESET_BOTTOM_RIGHT]
	var bottom: bool = preset in [PRESET_BOTTOM_RIGHT, PRESET_BOTTOM_LEFT, PRESET_CENTER_BOTTOM]
	control.grow_horizontal = (
		GROW_DIRECTION_BOTH if centred else (GROW_DIRECTION_BEGIN if right else GROW_DIRECTION_END)
	)
	control.grow_vertical = GROW_DIRECTION_BEGIN if bottom else GROW_DIRECTION_END
	if preset == PRESET_CENTER:
		control.grow_vertical = GROW_DIRECTION_BOTH
	control.position += shift

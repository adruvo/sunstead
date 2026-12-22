class_name IslandMarker
extends Button
## One island on the season map: its painted miniature, its name and the suns won. A
## closed island is shown dim with a padlock; it can take focus so the player can read
## what opens it.

const PICTURE: float = 150.0
const SUN_SIZE: float = 30.0

var island: IslandDef
var is_open: bool = false
var _picture: TextureRect
var _suns: Array[TextureRect] = []


func setup(island_def: IslandDef, open: bool, suns: int) -> void:
	island = island_def
	is_open = open
	name = "Marker_%s" % island.id
	theme_type_variation = &"MarkerButton"
	toggle_mode = true
	custom_minimum_size = Vector2(210.0, 230.0)
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	add_child(column)
	_picture = TextureRect.new()
	_picture.texture = IslandMiniature.texture(island)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.custom_minimum_size = Vector2(PICTURE, PICTURE)
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_picture)
	var label: Label = Label.new()
	label.text = island.name_key()
	label.theme_type_variation = &"KeycapLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	for index: int in 3:
		var sun: TextureRect = TextureRect.new()
		sun.texture = IconPainter.texture(IconPainter.Icon.SUN)
		sun.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sun.custom_minimum_size = Vector2(SUN_SIZE, SUN_SIZE)
		sun.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sun.modulate = Palette.ACCENT if index < suns else Color(Palette.OUTLINE_BRIGHT, 0.5)
		row.add_child(sun)
		_suns.append(sun)
	row.visible = open
	if not open:
		_picture.modulate = Color(0.72, 0.68, 0.62, 0.55)
		label.modulate = Color(1.0, 1.0, 1.0, 0.55)
		var lock: TextureRect = TextureRect.new()
		lock.texture = IconPainter.texture(IconPainter.Icon.LOCK)
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.custom_minimum_size = Vector2(44.0, 44.0)
		lock.modulate = Palette.TEXT_DIM
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock.position.y -= 34.0
		add_child(lock)


## Where on the marker the island's miniature sits, for drawing the route to it.
func anchor_point() -> Vector2:
	return position + Vector2(size.x * 0.5, 8.0 + PICTURE * 0.5)

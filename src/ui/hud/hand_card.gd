class_name HandCard
extends Button
## One building type in the hand: its picture, how many are left and what it wants.

const CARD_SIZE: Vector2 = Vector2(150.0, 168.0)

var building: StringName
var _picture: TextureRect
var _count: Label
var _wish: TextureRect


func setup(id: StringName) -> void:
	building = id
	name = "Card_%s" % id
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = CARD_SIZE
	theme_type_variation = &"CardButton"
	tooltip_text = "BUILDING_" + String(id).to_upper()
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.offset_left = 10.0
	_picture.offset_right = -10.0
	_picture.offset_top = 8.0
	_picture.offset_bottom = -8.0
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_wish = TextureRect.new()
	_wish.texture = IconPainter.texture(IconPainter.for_rule(Buildings.by_id(id).rule))
	_wish.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wish.custom_minimum_size = Vector2(34.0, 34.0)
	_wish.size = Vector2(34.0, 34.0)
	_wish.position = Vector2(8.0, 8.0)
	_wish.modulate = Palette.wish(Buildings.by_id(id).rule != BuildingKind.Rule.SHADE)
	_wish.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wish)
	_count = Label.new()
	_count.theme_type_variation = &"CountLabel"
	_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_count.position = Vector2(CARD_SIZE.x - 52.0, 4.0)
	_count.size = Vector2(46.0, 40.0)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_count)
	refresh_picture()


func set_count(count: int) -> void:
	_count.text = "%d" % count


func refresh_picture() -> void:
	_picture.texture = Thumbnails.texture(building)

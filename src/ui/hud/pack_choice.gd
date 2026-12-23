class_name PackChoice
extends VBoxContainer
## Two packs on offer; the chosen one joins the hand. Mouse, keys and pad.

signal chosen(slot: int)

var _cards: Array[Button] = []
var _title: Label
## The building pictures of the packs on offer, for refresh_pictures.
var _pictures: Dictionary[TextureRect, StringName] = {}


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 18)
	_title = Label.new()
	_title.text = "PACK_CHOOSE"
	_title.theme_type_variation = &"HudLabel"
	_title.add_theme_font_size_override("font_size", 40)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	add_child(row)
	for slot: int in 2:
		var button: Button = Button.new()
		button.name = "Pack%d" % slot
		button.theme_type_variation = &"PackButton"
		button.custom_minimum_size = Vector2(380.0, 230.0)
		button.pressed.connect(_on_pressed.bind(slot))
		row.add_child(button)
		_cards.append(button)
	visible = false


func offer(run: RunState) -> void:
	_pictures.clear()
	for slot: int in 2:
		_fill(_cards[slot], run.offer(slot))
	visible = true
	Juice.slide_in(self, Vector2(0.0, 80.0), 0.3)
	UiOverlay.focus(_cards[0])


func card(slot: int) -> Button:
	return _cards[slot]


func _fill(card_button: Button, pack: PackDef) -> void:
	for child: Node in card_button.get_children():
		child.free()
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 18.0
	column.offset_right = -18.0
	column.offset_top = 14.0
	column.offset_bottom = -14.0
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card_button.add_child(column)
	var name_label: Label = Label.new()
	name_label.text = "PACK_" + String(pack.id).to_upper()
	name_label.theme_type_variation = &"HeaderLabel"
	name_label.add_theme_font_size_override("font_size", 40)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	for building: StringName in Buildings.ORDER:
		if not pack.contents.has(building):
			continue
		var item: VBoxContainer = VBoxContainer.new()
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_theme_constant_override("separation", 0)
		row.add_child(item)
		var picture: TextureRect = TextureRect.new()
		picture.texture = Thumbnails.texture(building)
		_pictures[picture] = building
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(104.0, 104.0)
		picture.tooltip_text = "BUILDING_" + String(building).to_upper()
		item.add_child(picture)
		var count: Label = Label.new()
		count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		count.text = "x%d" % pack.contents[building]
		count.theme_type_variation = &"AccentLabel"
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.add_child(count)


## Shows the building pictures once Thumbnails has rendered them (they may arrive after
## the choice opened).
func refresh_pictures() -> void:
	for picture: TextureRect in _pictures:
		picture.texture = Thumbnails.texture(_pictures[picture])


func _on_pressed(slot: int) -> void:
	visible = false
	chosen.emit(slot)

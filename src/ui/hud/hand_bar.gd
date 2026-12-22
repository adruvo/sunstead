class_name HandBar
extends HBoxContainer
## The hand: one card per building type the player holds, in the fixed building order.

signal card_chosen(building: StringName)

var _cards: Dictionary[StringName, HandCard] = {}
var _selected: StringName = &""


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 14)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the hand. Cards with nothing left disappear.
func show_hand(hand: Dictionary[StringName, int], selected: StringName) -> void:
	for id: StringName in Buildings.ORDER:
		var count: int = hand.get(id, 0)
		if count <= 0:
			if _cards.has(id):
				_cards[id].queue_free()
				_cards.erase(id)
			continue
		if not _cards.has(id):
			var fresh: HandCard = HandCard.new()
			fresh.setup(id)
			fresh.pressed.connect(_on_card_pressed.bind(id))
			add_child(fresh)
			_cards[id] = fresh
			Juice.pop(fresh)
		_cards[id].set_count(count)
	_reorder()
	select(selected)


func select(id: StringName) -> void:
	_selected = id
	for card_id: StringName in _cards:
		var shown_card: HandCard = _cards[card_id]
		shown_card.set_pressed_no_signal(card_id == id)
		shown_card.z_index = 1 if card_id == id else 0


## Ids of the cards in the order shown.
func shown() -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in Buildings.ORDER:
		if _cards.has(id):
			result.append(id)
	return result


func card(id: StringName) -> HandCard:
	return _cards.get(id, null)


func refresh_pictures() -> void:
	for card_item: HandCard in _cards.values():
		card_item.refresh_picture()


func _reorder() -> void:
	var index: int = 0
	for id: StringName in Buildings.ORDER:
		if _cards.has(id):
			move_child(_cards[id], index)
			index += 1


func _on_card_pressed(id: StringName) -> void:
	select(id)
	card_chosen.emit(id)

class_name RunAction
extends RefCounted
## One player decision. A run is its seed plus the list of its actions, so a save can be
## replayed and a test can play a fixed game.

enum Type { PICK_PACK, PLACE, UNDO }

var type: Type
var choice: int = 0
var building: StringName = &""
var cell: Vector2i = Vector2i.ZERO
var rotation: int = 0


static func pick(offer_index: int) -> RunAction:
	var action: RunAction = RunAction.new()
	action.type = Type.PICK_PACK
	action.choice = offer_index
	return action


static func place(kind_id: StringName, at_cell: Vector2i, turns: int) -> RunAction:
	var action: RunAction = RunAction.new()
	action.type = Type.PLACE
	action.building = kind_id
	action.cell = at_cell
	action.rotation = turns
	return action


static func undo() -> RunAction:
	var action: RunAction = RunAction.new()
	action.type = Type.UNDO
	return action


func to_dict() -> Dictionary:
	match type:
		Type.PICK_PACK:
			return {"t": "pick", "i": choice}
		Type.PLACE:
			return {"t": "place", "k": String(building), "x": cell.x, "z": cell.y, "r": rotation}
	return {"t": "undo"}


## Null when the dictionary is not a valid action.
static func from_dict(data: Dictionary) -> RunAction:
	var kind: Variant = data.get("t", "")
	if kind is not String:
		return null
	match str(kind):
		"pick":
			var index: Variant = data.get("i")
			return pick(_int(index)) if _is_number(index) else null
		"place":
			var building_id: Variant = data.get("k")
			var x: Variant = data.get("x")
			var z: Variant = data.get("z")
			var turns: Variant = data.get("r")
			if building_id is not String or not (_is_number(x) and _is_number(z)):
				return null
			if not _is_number(turns):
				return null
			return place(StringName(str(building_id)), Vector2i(_int(x), _int(z)), _int(turns))
		"undo":
			return undo()
	return null


static func _is_number(value: Variant) -> bool:
	return value is int or value is float


static func _int(value: Variant) -> int:
	if value is int:
		var whole: int = value
		return whole
	var number: float = value
	return roundi(number)

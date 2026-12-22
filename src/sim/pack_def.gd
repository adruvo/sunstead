class_name PackDef
extends RefCounted
## A themed set of buildings the player can choose to add to the hand.

var id: StringName
## Building id -> how many.
var contents: Dictionary[StringName, int] = {}


func _init(pack_id: StringName) -> void:
	id = pack_id


func with(building: StringName, count: int) -> PackDef:
	contents[building] = count
	return self


func size() -> int:
	var total: int = 0
	for building: StringName in contents:
		total += contents[building]
	return total

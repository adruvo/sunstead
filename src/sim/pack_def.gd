class_name PackDef
extends RefCounted
## A themed set of buildings the player can choose to add to the hand.

var id: StringName
## Building id -> how many.
var contents: Dictionary[StringName, int] = {}
## The first week (0-based) whose offer may hold this pack. Shade lovers wait until the
## island has something to stand behind (balance.md "Early stall").
var earliest_week: int = 0


func _init(pack_id: StringName) -> void:
	id = pack_id


func with(building: StringName, count: int) -> PackDef:
	contents[building] = count
	return self


## Holds the pack back from the offers before a week (0-based).
func from_week(week: int) -> PackDef:
	earliest_week = week
	return self


func size() -> int:
	var total: int = 0
	for building: StringName in contents:
		total += contents[building]
	return total

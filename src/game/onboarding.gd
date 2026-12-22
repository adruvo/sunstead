class_name Onboarding
extends RefCounted
## Short hints that teach the game while it is played (docs/gdd.md, Onboarding). Each one
## shows once per profile, next to the moment it is about, and goes away when the player
## does what it says. Only the tutorial island teaches.

const PACK: String = "HINT_PACK"
const MOVE: String = "HINT_MOVE"
const CLOCK: String = "HINT_CLOCK"
const ROTATE: String = "HINT_ROTATE"
const DAY: String = "HINT_DAY"
const WEEK: String = "HINT_WEEK"
const LOSS: String = "HINT_LOSS"

var current: String = ""
## Hints live on the tutorial island (Firstlight Skerry); elsewhere the game stays quiet.
var active: bool = true
var _save: Dictionary


func _init(save_data: Dictionary, on_tutorial_island: bool = true) -> void:
	_save = save_data
	active = on_tutorial_island


## Shows a hint if it was never shown and nothing else is showing. True when shown.
func offer(key: String) -> bool:
	if not active or not current.is_empty() or Progress.hint_seen(_save, key):
		return false
	Progress.mark_hint(_save, key)
	current = key
	return true


## The player did what a hint asks; it goes away. True when it was showing.
func done(key: String) -> bool:
	if current != key:
		return false
	current = ""
	return true


## Any placement ends the hints that are about choosing a spot.
func placed() -> bool:
	for key: String in [MOVE, CLOCK, ROTATE, LOSS, WEEK]:
		if done(key):
			return true
	return false

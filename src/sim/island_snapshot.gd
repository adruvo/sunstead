class_name IslandSnapshot
extends RefCounted
## A copy of an IslandState for undo.

var sun: SunPath
var placements: Array[Placement] = []
var masks: Array[PackedInt32Array] = []
var points: PackedInt32Array = PackedInt32Array()
var occupancy: PackedInt32Array = PackedInt32Array()
var store: BoxStore

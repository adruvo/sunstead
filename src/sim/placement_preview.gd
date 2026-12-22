class_name PlacementPreview
extends RefCounted
## What would happen if a building were placed here: computed by IslandState.preview(),
## applied unchanged by IslandState.commit().

enum Reason { OK, OUTSIDE, WATER, OCCUPIED, FEATURE, TOO_STEEP, NOT_SHORE }

var valid: bool = false
var reason: Reason = Reason.OUTSIDE
var placement: Placement
## Lit masks of the new building's probes and its own points.
var masks: PackedInt32Array = PackedInt32Array()
var points: int = 0
## Change of the island total: own points plus every gain and loss in others.
var delta: int = 0
## Placement index -> new masks / new points for every building that changes.
var changed_masks: Dictionary[int, PackedInt32Array] = {}
var changed_points: Dictionary[int, int] = {}
## Placement index -> change of its points (negative for losses).
var changes: Dictionary[int, int] = {}


static func invalid(why: Reason) -> PlacementPreview:
	var preview: PlacementPreview = PlacementPreview.new()
	preview.valid = false
	preview.reason = why
	return preview


func exposure() -> float:
	return Scorer.exposure(placement.kind, masks)

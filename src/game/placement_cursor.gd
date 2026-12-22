class_name PlacementCursor
extends RefCounted
## Where the building in hand would go: the cell under the pointer, the turn, and the
## preview for that spot. The preview is only recomputed when something changed.

var building: StringName = &""
var cell: Vector2i = Vector2i(15, 15)
var rotation: int = 0
var preview: PlacementPreview
var _key: String = ""


## Footprint origin for the cell under the pointer: the building is centred on it.
func origin(run: RunState) -> Vector2i:
	var kind: BuildingKind = run.island.kind(building)
	if kind == null:
		return cell
	var turned: Vector2i = kind.turned_size(rotation)
	return cell - (turned - Vector2i.ONE) / 2


## Recomputes the preview when the spot, building, turn or run changed. True when it did.
func refresh(run: RunState) -> bool:
	if building == &"" or run.phase != RunState.Phase.PLACE:
		var had: bool = preview != null
		preview = null
		_key = ""
		return had
	var at: Vector2i = origin(run)
	var key: String = "%s|%d|%d|%d|%d" % [building, at.x, at.y, rotation, run.actions.size()]
	if key == _key:
		return false
	_key = key
	preview = run.preview(building, at, rotation)
	return true


## The spot as a placement even when it is not allowed (for the grey ghost).
func ghost_placement(run: RunState) -> Placement:
	if preview != null and preview.placement != null:
		return preview.placement
	var kind: BuildingKind = run.island.kind(building)
	if kind == null:
		return null
	var at: Vector2i = origin(run)
	var field: Heightfield = run.state.terrain.heightfield
	var base: float = 0.0
	for spot: Vector2i in Placement.footprint(kind, at, rotation):
		var clamped: Vector2i = spot.clamp(
			Vector2i.ZERO, Vector2i(field.width - 1, field.depth - 1)
		)
		base = maxf(base, field.cell_max(clamped))
	return Placement.new(kind, at, rotation, base)


func action() -> RunAction:
	return RunAction.place(building, preview.placement.cell, rotation)


func turn(step: int) -> void:
	rotation = posmod(rotation + step, 4)


func invalidate() -> void:
	_key = ""

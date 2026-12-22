class_name PreviewPresenter
extends Node3D
## Shows a placement preview in the world: ghost, shadow fan, sun clock, footprint on the
## ground, and for each building the placement changes a ring on the ground and a badge
## with what it would win or lose.

var fan: ShadowFan
var clock: SunClock
var ghost: Ghost
var badges: Badges
var _world: IslandWorld


func setup(world: IslandWorld) -> void:
	_world = world
	fan = ShadowFan.new()
	fan.name = "ShadowFan"
	fan.setup(world.terrain_view)
	add_child(fan)
	clock = SunClock.new()
	clock.name = "SunClock"
	add_child(clock)
	ghost = Ghost.new()
	ghost.name = "Ghost"
	add_child(ghost)
	ghost.setup(world.library)
	badges = Badges.new()
	badges.name = "Badges"
	add_child(badges)


func show_preview(preview: PlacementPreview, ghost_at: Placement, path: SunPath) -> void:
	if ghost_at == null:
		clear()
		return
	var valid: bool = preview != null and preview.valid
	ghost.show_at(ghost_at, valid)
	var size: Vector2i = ghost_at.kind.turned_size(ghost_at.rotation)
	var tint: Color = Color(Palette.ACCENT, 1.0) if valid else Color(0.45, 0.45, 0.5, 1.0)
	_world.terrain_view.show_footprint(Rect2i(ghost_at.cell, size), tint)
	var centre: Vector2 = ghost_at.centre()
	_world.terrain_view.show_grid(Vector3(centre.x, ghost_at.base, centre.y), 1.0)
	badges.show_numbers = Settings.data.show_numbers
	badges.begin()
	if not valid:
		fan.hide_fan()
		clock.show_for(null, path)
		badges.finish()
		return
	clock.show_for(preview, path)
	var top: float = preview.placement.bounds().end.y
	badges.add(Vector3(centre.x, top, centre.y), preview.delta, true)
	var rings: Dictionary[Rect2, int] = {}
	for index: int in preview.changes:
		var view: BuildingView = _world.view_at(index)
		if view == null:
			continue
		var other: Placement = view.placement
		var middle: Vector2 = other.centre()
		badges.add(Vector3(middle.x, other.bounds().end.y, middle.y), preview.changes[index])
		rings[VillageGround.footprint(other)] = preview.changes[index]
	badges.finish()
	fan.show_for(preview.placement, path, rings)


func clear() -> void:
	ghost.show_at(null, false)
	fan.hide_fan()
	clock.show_for(null, null)
	badges.clear()
	if _world:
		_world.terrain_view.show_footprint(Rect2i(), Color(0, 0, 0, 0))
		_world.terrain_view.show_grid(Vector3.ZERO, 0.0)

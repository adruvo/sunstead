class_name VillagePaths
extends RefCounted
## The footpaths the village treads between its buildings (view only, never scored): a
## minimum spanning tree over the buildings' doorsteps, each link routed over the cells
## around buildings, trees and steep ground, then smoothed. Townscaper's rule from the GDD:
## the player picks spot and facing, the game adds paths and detail around it.

## Links longer than this (in cells) are left out: far buildings stay on their own.
const LONGEST_LINK: float = 7.5
const SLOPE_COST: float = 6.0
const BLOCKED_COST: float = 14.0
const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
	Vector2i(1, 1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]


## Where a building's path starts: just outside the middle of its front (the door side of
## a cottage, +z in the model frame).
static func doorstep(placed: Placement) -> Vector2:
	var size: Vector2 = Vector2(placed.kind.size)
	var local: Vector3 = Vector3(size.x * 0.5, 0.0, size.y + 0.12)
	var world: Vector3 = BuildingView.model_transform(placed) * local
	return Vector2(world.x, world.z)


## Polylines in world x, z: one per link of the tree.
static func build(state: IslandState) -> Array[PackedVector2Array]:
	var placements: Array[Placement] = state.placements
	var result: Array[PackedVector2Array] = []
	if placements.size() < 2:
		return result
	var blocked: Dictionary[Vector2i, bool] = _blocked(state)
	var steps: Array[Vector2] = []
	for placed: Placement in placements:
		steps.append(doorstep(placed))
	for link: Vector2i in _tree(steps):
		var route: PackedVector2Array = _route(
			state.terrain.heightfield, blocked, steps[link.x], steps[link.y]
		)
		if route.size() >= 2:
			result.append(smooth(route))
	return result


## Chaikin corner cutting, twice; the ends stay where they are.
static func smooth(line: PackedVector2Array) -> PackedVector2Array:
	var current: PackedVector2Array = line
	for pass_index: int in 2:
		var next: PackedVector2Array = PackedVector2Array([current[0]])
		for index: int in current.size() - 1:
			var a: Vector2 = current[index]
			var b: Vector2 = current[index + 1]
			next.append(a.lerp(b, 0.25))
			next.append(a.lerp(b, 0.75))
		next.append(current[current.size() - 1])
		current = next
	return current


## Prim's tree over the points, links no longer than LONGEST_LINK. Pairs of indices.
static func _tree(points: Array[Vector2]) -> Array[Vector2i]:
	var links: Array[Vector2i] = []
	var joined: Array[bool] = []
	joined.resize(points.size())
	joined.fill(false)
	for start: int in points.size():
		if joined[start]:
			continue
		joined[start] = true
		while true:
			var best: Vector2i = Vector2i(-1, -1)
			var best_length: float = LONGEST_LINK
			for from: int in points.size():
				if not joined[from]:
					continue
				for to: int in points.size():
					if joined[to]:
						continue
					var length: float = points[from].distance_to(points[to])
					if length < best_length:
						best_length = length
						best = Vector2i(from, to)
			if best.x < 0:
				break
			joined[best.y] = true
			links.append(best)
	return links


static func _blocked(state: IslandState) -> Dictionary[Vector2i, bool]:
	var blocked: Dictionary[Vector2i, bool] = {}
	for placed: Placement in state.placements:
		for cell: Vector2i in placed.cells:
			blocked[cell] = true
	for feature: IslandFeature in state.terrain.features:
		for cell: Vector2i in feature.cells:
			blocked[cell] = true
	return blocked


## Cheapest way over cell centres from a to b (A* with eight neighbours), as points
## from a to b. Sea cells are never used; buildings, trees and slopes cost more.
static func _route(
	field: Heightfield, blocked: Dictionary[Vector2i, bool], a: Vector2, b: Vector2
) -> PackedVector2Array:
	var start: Vector2i = Vector2i(floori(a.x), floori(a.y))
	var goal: Vector2i = Vector2i(floori(b.x), floori(b.y))
	if not field.contains_cell(start) or not field.contains_cell(goal):
		return PackedVector2Array()
	var cost: Dictionary[Vector2i, float] = {start: 0.0}
	var came: Dictionary[Vector2i, Vector2i] = {}
	var open: Array[Vector2i] = [start]
	while not open.is_empty():
		var at: int = 0
		var lowest: float = INF
		for index: int in open.size():
			var guess: float = cost[open[index]] + Vector2(open[index]).distance_to(Vector2(goal))
			if guess < lowest:
				lowest = guess
				at = index
		var cell: Vector2i = open[at]
		open.remove_at(at)
		if cell == goal:
			break
		for step: Vector2i in NEIGHBOURS:
			var next: Vector2i = cell + step
			if not field.is_land(next) and next != goal:
				continue
			var price: float = cost[cell] + _step_cost(field, blocked, cell, next, goal)
			if price < cost.get(next, INF):
				cost[next] = price
				came[next] = cell
				if not open.has(next):
					open.append(next)
	if not cost.has(goal):
		return PackedVector2Array()
	var cells: Array[Vector2i] = [goal]
	while cells.back() != start:
		cells.append(came[cells.back()])
	cells.reverse()
	var points: PackedVector2Array = PackedVector2Array([a])
	for index: int in range(1, cells.size() - 1):
		points.append(Vector2(cells[index]) + Vector2(0.5, 0.5))
	points.append(b)
	return points


static func _step_cost(
	field: Heightfield,
	blocked: Dictionary[Vector2i, bool],
	from: Vector2i,
	to: Vector2i,
	goal: Vector2i
) -> float:
	var length: float = Vector2(to - from).length()
	var rise: float = absf(field.cell_mean(to) - field.cell_mean(from))
	var price: float = length * (1.0 + rise * SLOPE_COST)
	if blocked.has(to) and to != goal:
		price += BLOCKED_COST
	return price

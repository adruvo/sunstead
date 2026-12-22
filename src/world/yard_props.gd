class_name YardProps
extends InstancedSet
## The small things that make a building lived in: laundry, woodpiles, vegetable beds,
## fences, barrels, benches, sacks. They stand in the margin of the building's own cells,
## so they never reach a neighbour's spot; they are low and not scored. Data per building
## kind and variant, in the model frame (cells from 0, front of the building toward +z).

## kind: one list per variant of [model, position, turn in degrees].
const TABLE: Dictionary[StringName, Array] = {
	&"cottage":
	[
		[["laundry_0", Vector3(0.5, 0.0, 0.08), 0.0], ["woodpile_0", Vector3(0.94, 0.0, 0.5), 0.0]],
		[
			["garden_1", Vector3(0.06, 0.0, 0.5), 0.0],
			["fence_0", Vector3(0.0, 0.0, 0.04), 0.0],
			["barrels_1", Vector3(0.93, 0.0, 0.2), 30.0],
		],
		[
			["bench_0", Vector3(0.24, 0.0, 0.95), 0.0],
			["fence_1", Vector3(0.04, 0.0, 1.0), 90.0],
			["garden_2", Vector3(0.94, 0.0, 0.5), 0.0],
		],
	],
	&"chapel":
	[
		[["bench_2", Vector3(0.45, 0.0, 0.95), 0.0], ["bench_2", Vector3(0.95, 0.0, 0.95), 0.0]],
		[["fence_2", Vector3(0.0, 0.0, 0.05), 0.0], ["fence_2", Vector3(1.0, 0.0, 0.05), 0.0]],
		[["bench_1", Vector3(0.6, 0.0, 0.95), 0.0], ["sacks_0", Vector3(1.95, 0.0, 0.93), 0.0]],
	],
	&"watchtower":
	[
		[["barrels_0", Vector3(0.1, 0.0, 0.12), 0.0], ["sacks_1", Vector3(0.88, 0.0, 0.88), 0.0]],
		[["barrels_2", Vector3(0.88, 0.0, 0.12), 60.0]],
		[["sacks_2", Vector3(0.1, 0.0, 0.88), 0.0], ["woodpile_1", Vector3(0.93, 0.0, 0.5), 0.0]],
	],
	&"windmill":
	[
		[["sacks_0", Vector3(0.1, 0.0, 0.88), 0.0]],
		[["sacks_1", Vector3(0.9, 0.0, 0.88), 0.0], ["barrels_0", Vector3(0.9, 0.0, 0.12), 0.0]],
		[["sacks_2", Vector3(0.1, 0.0, 0.12), 0.0]],
	],
	&"mushroom_shed":
	[
		[["woodpile_0", Vector3(0.07, 0.0, 0.5), 0.0]],
		[["woodpile_1", Vector3(0.93, 0.0, 0.5), 0.0]],
		[["woodpile_2", Vector3(0.07, 0.0, 0.5), 0.0], ["barrels_2", Vector3(0.9, 0.0, 0.9), 0.0]],
	],
	&"cellar":
	[
		[["barrels_0", Vector3(0.88, 0.0, 0.9), 0.0]],
		[["barrels_1", Vector3(0.12, 0.0, 0.9), 0.0]],
		[["barrels_2", Vector3(0.88, 0.0, 0.9), 20.0]],
	],
	&"drying_racks":
	[
		[["sacks_0", Vector3(0.08, 0.0, 0.1), 0.0]],
		[["sacks_1", Vector3(0.92, 0.0, 0.9), 0.0]],
		[],
	],
}


## Places the props of every building again.
func rebuild(state: IslandState) -> void:
	clear()
	for placed: Placement in state.placements:
		for entry: Array in props_of(placed):
			var model_name: String = entry[0]
			var local: Transform3D = entry[1]
			add(model_name, BuildingView.model_transform(placed) * local)
	commit()


## [model, transform in the model frame] of each prop of a placed building.
static func props_of(placed: Placement) -> Array[Array]:
	var result: Array[Array] = []
	var variants: Array = TABLE.get(placed.kind.id, [])
	if variants.is_empty():
		return result
	var chosen: Array = variants[BuildingView.variant_for(placed.cell) % variants.size()]
	for entry: Array in chosen:
		var model_name: String = entry[0]
		var position: Vector3 = entry[1]
		var turn: float = entry[2]
		result.append([model_name, Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), position)])
	return result

class_name IslandTerrain
extends RefCounted
## The shaped island: heights plus trees and rocks.

var heightfield: Heightfield
var features: Array[IslandFeature] = []


func _init(field: Heightfield) -> void:
	heightfield = field


func feature_at(cell: Vector2i) -> IslandFeature:
	for feature: IslandFeature in features:
		if feature.cells.has(cell):
			return feature
	return null


## The island's landmark, null when it has none.
func landmark() -> IslandFeature:
	for feature: IslandFeature in features:
		if feature.kind == IslandFeature.Kind.LANDMARK:
			return feature
	return null

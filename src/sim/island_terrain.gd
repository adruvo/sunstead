class_name IslandTerrain
extends RefCounted
## The shaped island: heights plus trees and rocks.

var heightfield: Heightfield
var features: Array[IslandFeature] = []


func _init(field: Heightfield) -> void:
	heightfield = field


func feature_at(cell: Vector2i) -> IslandFeature:
	for feature: IslandFeature in features:
		if feature.cell == cell:
			return feature
	return null

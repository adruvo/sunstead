class_name IslandRecipe
extends RefCounted
## How an island is shaped: coast, ridges, hills, groves and rocks. Hand-made per island in
## src/data/islands.gd; IslandShape turns it into heights and features.

var size: Vector2i = Vector2i(30, 30)
var seed_value: int = 1
var centre: Vector2 = Vector2(15.0, 15.0)
## Radius of the coast in cells and how much it wobbles (0 to 1).
var radius: float = 12.0
var wobble: float = 0.35
var base_height: float = 0.5
var noise_height: float = 0.18
## Ridges: line from (x, y) to (z, w) in cells, with shape (width, height).
var ridge_lines: Array[Vector4] = []
var ridge_shapes: Array[Vector2] = []
## Hills and dips: (x, z, radius, height). Negative height digs a hollow.
var hills: Array[Vector4] = []
## Groves of trees and rock groups: (x, z, radius, count).
var groves: Array[Vector4] = []
var pine_groves: Array[Vector4] = []
var rock_groups: Array[Vector4] = []


func add_ridge(from: Vector2, to: Vector2, ridge_width: float, height: float) -> IslandRecipe:
	ridge_lines.append(Vector4(from.x, from.y, to.x, to.y))
	ridge_shapes.append(Vector2(ridge_width, height))
	return self


func add_hill(at: Vector2, hill_radius: float, height: float) -> IslandRecipe:
	hills.append(Vector4(at.x, at.y, hill_radius, height))
	return self


func add_grove(at: Vector2, grove_radius: float, count: int) -> IslandRecipe:
	groves.append(Vector4(at.x, at.y, grove_radius, float(count)))
	return self


func add_pines(at: Vector2, grove_radius: float, count: int) -> IslandRecipe:
	pine_groves.append(Vector4(at.x, at.y, grove_radius, float(count)))
	return self


func add_rocks(at: Vector2, group_radius: float, count: int) -> IslandRecipe:
	rock_groups.append(Vector4(at.x, at.y, group_radius, float(count)))
	return self

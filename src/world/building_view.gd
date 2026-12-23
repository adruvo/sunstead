class_name BuildingView
extends Node3D
## One placed building: its model, turned and lifted as the Placement says, on a stone
## foundation where the ground falls away (a terrace wall under fields). Rises out of the
## ground when it is placed.

const RISE_SECONDS: float = 0.38
const SAIL_SPEED: float = 0.6
const FIELD_MATERIALS: Array[StringName] = [&"earth", &"leaves"]
const PLINTH_MARGIN: float = 0.05
const PLINTH_SINK: float = 0.12

static var _plinths: Dictionary[String, ArrayMesh] = {}
## The arrays of a unit box, made once.
static var _unit_box: Array = []

var placement: Placement
var _sails: Node3D
var _model: Node3D


## Variant is picked from the cell so a reloaded island looks the same.
static func variant_for(cell: Vector2i) -> int:
	return posmod(cell.x * 7 + cell.y * 13, ModelLibrary.VARIANTS)


static func model_transform(placed: Placement) -> Transform3D:
	var turned: Vector2 = Vector2(placed.kind.turned_size(placed.rotation)) * 0.5
	var half: Vector2 = Vector2(placed.kind.size) * 0.5
	var origin: Vector3 = Vector3(placed.cell.x + turned.x, placed.base, placed.cell.y + turned.y)
	var turn: Basis = Basis(Vector3.UP, -PI * 0.5 * placed.rotation)
	return Transform3D(turn, origin) * Transform3D(Basis.IDENTITY, Vector3(-half.x, 0.0, -half.y))


func setup(placed: Placement, library: ModelLibrary, field: Heightfield) -> void:
	placement = placed
	name = "Building_%s_%d_%d" % [placed.kind.id, placed.cell.x, placed.cell.y]
	_model = library.building(placed.kind.id, variant_for(placed.cell))
	_model.transform = model_transform(placed)
	add_child(_model)
	_sails = _model.find_child("*_sails", true, false) as Node3D
	_add_plinth(placed, field)


## Rises from the ground. Reduced motion: a short plain rise without overshoot.
func rise(reduced: bool) -> void:
	var target: Vector3 = _model.scale
	_model.scale = Vector3(target.x, 0.02, target.z)
	var tween: Tween = create_tween()
	if reduced:
		tween.tween_property(_model, "scale", target, 0.12)
		return
	(
		tween
		. tween_property(_model, "scale", target, RISE_SECONDS)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)


## Sinks back into the ground and frees itself (undo).
func sink() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_model, "scale:y", 0.02, 0.2).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func turn_sails(delta: float) -> void:
	if _sails:
		_sails.rotate_object_local(Vector3.BACK, delta * SAIL_SPEED)


func _add_plinth(placed: Placement, field: Heightfield) -> void:
	var lowest: float = placed.base
	for cell: Vector2i in placed.cells:
		lowest = minf(lowest, field.cell_min(cell))
	if placed.base - lowest < 0.03:
		return
	var field_kind: bool = placed.kind.material in FIELD_MATERIALS
	var area: Rect2 = VillageGround.footprint(placed).grow(PLINTH_MARGIN)
	if field_kind:
		var size: Vector2 = Vector2(placed.kind.turned_size(placed.rotation))
		area = Rect2(Vector2(placed.cell), size).grow(-0.03)
	var height: float = placed.base - lowest + PLINTH_SINK + 0.02
	var plinth: MeshInstance3D = MeshInstance3D.new()
	plinth.name = "Plinth"
	plinth.mesh = plinth_mesh(Vector3(area.size.x, height, area.size.y), field_kind)
	plinth.material_override = Materials.model_material()
	var centre: Vector2 = area.get_center()
	plinth.position = Vector3(centre.x, placed.base + 0.02 - height * 0.5, centre.y)
	add_child(plinth)


## A block of coursed stone for the model shader; a terrace (under fields) has a turf top
## so it reads as raised ground, not as paving. Built from arrays: making a mesh and a
## material per part costs tens of milliseconds with a real renderer.
static func plinth_mesh(size: Vector3, terrace: bool) -> ArrayMesh:
	var key: String = "%.2f_%.2f_%.2f_%s" % [size.x, size.y, size.z, terrace]
	if _plinths.has(key):
		return _plinths[key]
	var parts: Array[Array] = [[_box_arrays(size, Vector3.ZERO), &"stone"]]
	if terrace:
		var turf: Vector3 = Vector3(size.x - 0.02, 0.04, size.z - 0.02)
		parts.append([_box_arrays(turf, Vector3(0.0, size.y * 0.5 - 0.01, 0.0)), &"mound"])
	var baked: ArrayMesh = ModelBaker.bake_arrays(parts)
	_plinths[key] = baked
	return baked


## Arrays of a box of this size around offset, with world-aligned UVs for the detail map.
static func _box_arrays(size: Vector3, offset: Vector3) -> Array:
	if _unit_box.is_empty():
		_unit_box = BoxMesh.new().get_mesh_arrays()
	var arrays: Array = _unit_box.duplicate()
	var unit: PackedVector3Array = _unit_box[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = _unit_box[Mesh.ARRAY_NORMAL]
	var vertices: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	vertices.resize(unit.size())
	uvs.resize(unit.size())
	for index: int in unit.size():
		var at: Vector3 = unit[index] * size + offset
		vertices[index] = at
		var facing: Vector3 = normals[index].abs()
		if facing.y > 0.5:
			uvs[index] = Vector2(at.x, at.z)
		elif facing.x > 0.5:
			uvs[index] = Vector2(at.z, -at.y)
		else:
			uvs[index] = Vector2(at.x, -at.y)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	return arrays

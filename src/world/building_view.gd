class_name BuildingView
extends Node3D
## One placed building: its model on a plinth, turned and lifted as the Placement says.
## Rises out of the ground when it is placed.

const RISE_SECONDS: float = 0.38
const SAIL_SPEED: float = 0.6
const FIELD_MATERIALS: Array[StringName] = [&"earth", &"leaves"]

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
	_add_plinth(placed, library, field)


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


func _add_plinth(placed: Placement, library: ModelLibrary, field: Heightfield) -> void:
	var lowest: float = placed.base
	for cell: Vector2i in placed.cells:
		lowest = minf(lowest, field.cell_min(cell))
	if placed.base - lowest < 0.03:
		return
	var size: Vector2 = Vector2(placed.kind.turned_size(placed.rotation))
	var box: BoxMesh = BoxMesh.new()
	var height: float = placed.base - lowest + 0.12
	box.size = Vector3(size.x - 0.04, height, size.y - 0.04)
	var plinth: MeshInstance3D = MeshInstance3D.new()
	plinth.name = "Plinth"
	plinth.mesh = box
	var field_kind: bool = placed.kind.material in FIELD_MATERIALS
	var material_name: StringName = &"soil" if field_kind else &"stone_dark"
	plinth.material_override = library.materials.get_material(material_name)
	var centre: Vector2 = placed.centre()
	plinth.position = Vector3(centre.x, placed.base - height * 0.5 + 0.005, centre.y)
	add_child(plinth)

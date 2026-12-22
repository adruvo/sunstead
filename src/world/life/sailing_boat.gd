class_name SailingBoat
extends Node3D
## A small fishing boat sailing slow rounds off the coast, rocking on the swell. One mesh;
## it stands still with reduced effects.

const SPEED: float = 0.32
const OFFSHORE: float = 5.5

var _model: Node3D
var _centre: Vector2 = Vector2.ZERO
var _radius: float = 16.0
var _angle: float = 0.6
var _time: float = 0.0


## coast: (centre x, centre z, radius) of the island.
func setup(library: ModelLibrary, coast: Vector3) -> void:
	name = "Boat"
	_centre = Vector2(coast.x, coast.y)
	_radius = coast.z + OFFSHORE
	_model = library.make("boat_1")
	add_child(_model)
	advance(0.0)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_time += delta
	_angle += delta * SPEED / _radius
	var squash: Vector2 = Vector2(1.0, 0.86)
	var at: Vector2 = _centre + Vector2(cos(_angle), sin(_angle)) * squash * _radius
	var ahead: Vector2 = Vector2(-sin(_angle), cos(_angle)) * squash
	var yaw: float = atan2(-ahead.x, -ahead.y)
	var roll: float = 0.07 * sin(_time * 1.3)
	var pitch: float = 0.04 * sin(_time * 0.9 + 1.0)
	_model.transform = Transform3D(
		Basis.from_euler(Vector3(pitch, yaw, roll)), Vector3(at.x, 0.02 * sin(_time * 1.1), at.y)
	)

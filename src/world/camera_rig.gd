class_name CameraRig
extends Node3D
## Three-quarter orbit camera around a focus point: four headings with easing between
## them, zoom from the whole island to close-up, panning kept over the island.

const HEADING_OFFSET_DEGREES: float = 28.0
const ZOOM_NEAR: float = 9.0
const ZOOM_FAR: float = 40.0
const PITCH_NEAR_DEGREES: float = 38.0
const PITCH_FAR_DEGREES: float = 56.0
const EASE: float = 7.0

var camera: Camera3D
var heading: int = 0
var zoom: float = 0.6
## Extra slow turn in degrees per second (menu showcase).
var drift: float = 0.0
var invert_orbit: bool = false
var _focus: Vector3 = Vector3.ZERO
var _yaw: float = 0.0
var _shown_zoom: float = 0.6
var _shown_focus: Vector3 = Vector3.ZERO
var _bounds: Rect2 = Rect2(0.0, 0.0, 30.0, 30.0)


func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 38.0
	camera.near = 0.2
	camera.far = 400.0
	add_child(camera)
	_yaw = _target_yaw()
	_apply()


func set_bounds(area: Rect2) -> void:
	_bounds = area


func set_focus(point: Vector3, at_once: bool = false) -> void:
	_focus = Vector3(
		clampf(point.x, _bounds.position.x, _bounds.end.x),
		point.y,
		clampf(point.z, _bounds.position.y, _bounds.end.y)
	)
	if at_once:
		_shown_focus = _focus
		_apply()


func focus() -> Vector3:
	return _focus


func orbit(step: int) -> void:
	heading = posmod(heading + (-step if invert_orbit else step), 4)


func zoom_by(amount: float) -> void:
	zoom = clampf(zoom + amount, 0.0, 1.0)


## Pans in screen directions (x right, y forward) by world units.
func pan(screen: Vector2) -> void:
	var right: Vector3 = camera.global_basis.x
	right.y = 0.0
	var forward: Vector3 = -camera.global_basis.z
	forward.y = 0.0
	var move: Vector3 = right.normalized() * screen.x + forward.normalized() * screen.y
	set_focus(_focus + move)


func snap() -> void:
	_yaw = _target_yaw()
	_shown_zoom = zoom
	_shown_focus = _focus
	_apply()


func _process(delta: float) -> void:
	var blend: float = 1.0 if Juice.reduced_motion else 1.0 - exp(-EASE * delta)
	var target: float = _target_yaw()
	if drift != 0.0:
		_yaw += deg_to_rad(drift) * delta
	else:
		_yaw += angle_difference(_yaw, target) * blend
	_shown_zoom = lerpf(_shown_zoom, zoom, blend)
	_shown_focus = _shown_focus.lerp(_focus, blend)
	_apply()


## Where a screen point looks at on the island (land or sea level), or null-like
## Vector3.INF when the ray goes into the sky.
func pick(screen: Vector2, field: Heightfield) -> Vector3:
	var origin: Vector3 = camera.project_ray_origin(screen)
	var direction: Vector3 = camera.project_ray_normal(screen)
	if direction.y >= -0.001:
		return Vector3.INF
	var step: float = 0.12
	var travelled: float = 0.0
	var top: float = field.max_height() + 0.5
	if origin.y > top:
		travelled = (origin.y - top) / -direction.y
	var previous: Vector3 = origin + direction * travelled
	while travelled < 400.0:
		travelled += step
		var point: Vector3 = origin + direction * travelled
		var ground: float = maxf(field.height_at(point.x, point.z), 0.0)
		if point.y <= ground:
			return _refine(previous, point, field)
		previous = point
	return Vector3.INF


func distance_now() -> float:
	return lerpf(ZOOM_NEAR, ZOOM_FAR, _shown_zoom)


func _refine(above: Vector3, below: Vector3, field: Heightfield) -> Vector3:
	for _iteration: int in 8:
		var middle: Vector3 = (above + below) * 0.5
		if middle.y <= maxf(field.height_at(middle.x, middle.z), 0.0):
			below = middle
		else:
			above = middle
	return below


func _target_yaw() -> float:
	return deg_to_rad(HEADING_OFFSET_DEGREES + 90.0 * heading)


func _apply() -> void:
	if camera == null:
		return
	var distance: float = distance_now()
	var pitch: float = deg_to_rad(lerpf(PITCH_NEAR_DEGREES, PITCH_FAR_DEGREES, _shown_zoom))
	var offset: Vector3 = (
		Vector3(sin(_yaw) * cos(pitch), sin(pitch), cos(_yaw) * cos(pitch)) * distance
	)
	camera.global_position = _shown_focus + offset
	camera.look_at(_shown_focus, Vector3.UP)

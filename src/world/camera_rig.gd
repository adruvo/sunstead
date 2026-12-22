class_name CameraRig
extends Node3D
## Three-quarter orbit camera around a focus point: four headings with easing between
## them, zoom from the whole island to close-up, panning kept over the island.

const HEADING_OFFSET_DEGREES: float = 28.0
const ZOOM_NEAR: float = 9.0
const ZOOM_FAR: float = 40.0
const PITCH_NEAR_DEGREES: float = 33.0
const PITCH_FAR_DEGREES: float = 50.0
## Screen margins (left, top, right, bottom as shares of the view) kept free when the
## whole island is framed: the top leaves room for the score card.
const FRAME_MARGINS: Vector4 = Vector4(0.015, 0.11, 0.015, 0.0)
const FRAME_POINTS: int = 24
## The coast wobbles past its recipe radius; frame a little wider.
const FRAME_REACH: float = 1.1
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


## The cell step a screen direction (x right, y down) makes from the current view: the
## world axis closest to it, so a stick or d-pad never moves diagonally by surprise.
func grid_step(direction: Vector2i) -> Vector2i:
	var forward: Vector3 = -camera.global_basis.z
	var right: Vector3 = camera.global_basis.x
	var world_step: Vector3 = right * direction.x - forward * direction.y
	if absf(world_step.x) >= absf(world_step.z):
		return Vector2i(roundi(signf(world_step.x)), 0)
	return Vector2i(0, roundi(signf(world_step.z)))


## Pans in screen directions (x right, y forward) by world units.
func pan(screen: Vector2) -> void:
	var right: Vector3 = camera.global_basis.x
	right.y = 0.0
	var forward: Vector3 = -camera.global_basis.z
	forward.y = 0.0
	var move: Vector3 = right.normalized() * screen.x + forward.normalized() * screen.y
	set_focus(_focus + move)


## Focus and zoom that show the whole island (its coast circle, x z centre and radius)
## as large as it fits between FRAME_MARGINS, centred in the free band. Eases there
## unless at_once.
func frame_island(coast: Vector3, at_once: bool = false) -> void:
	var target: Vector3 = Vector3(coast.x, 0.4, coast.y)
	for _pass: int in 3:
		_focus = target
		zoom = fitting_zoom(coast)
		target += _ground_forward() * _centring_shift(coast)
	set_focus(target, at_once)
	zoom = fitting_zoom(coast)
	if at_once:
		snap()


## The closest zoom at which the coast circle stays inside the margins, for the current
## heading and focus.
func fitting_zoom(coast: Vector3) -> float:
	var kept_zoom: float = _shown_zoom
	var kept_focus: Vector3 = _shown_focus
	var kept_yaw: float = _yaw
	_shown_focus = _focus
	_yaw = _target_yaw()
	var near: float = 0.0
	var far: float = 1.0
	for _iteration: int in 14:
		var middle: float = (near + far) * 0.5
		_shown_zoom = middle
		_apply()
		if _fits(coast):
			far = middle
		else:
			near = middle
	_shown_zoom = kept_zoom
	_shown_focus = kept_focus
	_yaw = kept_yaw
	_apply()
	return far


## World units to move the focus forward so the island sits in the middle of the band.
func _centring_shift(coast: Vector3) -> float:
	var kept_zoom: float = _shown_zoom
	var kept_focus: Vector3 = _shown_focus
	var kept_yaw: float = _yaw
	_shown_zoom = zoom
	_shown_focus = _focus
	_yaw = _target_yaw()
	_apply()
	var size: Vector2 = camera.get_viewport().get_visible_rect().size
	var top: float = INF
	var bottom: float = -INF
	for point: Vector3 in _coast_points(coast):
		var screen: Vector2 = camera.unproject_position(point)
		top = minf(top, screen.y)
		bottom = maxf(bottom, screen.y)
	var band_middle: float = lerpf(FRAME_MARGINS.y, 1.0 - FRAME_MARGINS.w, 0.5) * size.y
	var here: float = camera.unproject_position(_focus).y
	var ahead: float = camera.unproject_position(_focus + _ground_forward()).y
	_shown_zoom = kept_zoom
	_shown_focus = kept_focus
	_yaw = kept_yaw
	_apply()
	var per_unit: float = here - ahead
	if per_unit <= 0.001:
		return 0.0
	return -((top + bottom) * 0.5 - band_middle) / per_unit


func _ground_forward() -> Vector3:
	var yaw: float = _target_yaw()
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func _coast_points(coast: Vector3) -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	var reach: float = coast.z * FRAME_REACH
	for index: int in FRAME_POINTS:
		var angle: float = TAU * index / FRAME_POINTS
		points.append(Vector3(coast.x + cos(angle) * reach, 0.0, coast.y + sin(angle) * reach))
	return points


func _fits(coast: Vector3) -> bool:
	var size: Vector2 = camera.get_viewport().get_visible_rect().size
	var low: Vector2 = Vector2(FRAME_MARGINS.x, FRAME_MARGINS.y) * size
	var high: Vector2 = size - Vector2(FRAME_MARGINS.z, FRAME_MARGINS.w) * size
	for point: Vector3 in _coast_points(coast):
		if camera.is_position_behind(point):
			return false
		var screen: Vector2 = camera.unproject_position(point)
		if screen.x < low.x or screen.y < low.y or screen.x > high.x or screen.y > high.y:
			return false
	return true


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

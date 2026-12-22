class_name MenuIsland
extends Node3D
## The world behind the main menu: Emberhollow with a finished village (Showcase), the
## camera drifting around it and the afternoon light slowly turning gold.

const DRIFT_DEGREES: float = 2.2
const HOUR_FROM: float = 15.2
const HOUR_TO: float = 17.6
const HOUR_SECONDS: float = 40.0

var world: IslandWorld
var camera: CameraRig
var _time: float = 0.0


func _ready() -> void:
	world = IslandWorld.new()
	world.name = "World"
	add_child(world)
	world.setup(Showcase.run())
	camera = CameraRig.new()
	camera.name = "CameraRig"
	add_child(camera)
	camera.set_bounds(Rect2(0.0, 0.0, 30.0, 30.0))
	camera.set_focus(Vector3(13.5, 0.8, 17.0), true)
	camera.zoom = 0.42
	camera.snap()
	camera.drift = 0.0 if Juice.reduced_motion else DRIFT_DEGREES
	world.set_hour(HOUR_FROM)
	Audio.set_ambience(
		{&"amb_sea": 0.8, &"amb_wind": 0.45, &"amb_birds": 0.45, &"amb_crickets": 0.0}
	)


func _process(delta: float) -> void:
	if Juice.reduced_motion:
		camera.drift = 0.0
		return
	camera.drift = DRIFT_DEGREES
	_time += delta
	var wave: float = 0.5 - 0.5 * cos(TAU * _time / (HOUR_SECONDS * 2.0))
	world.set_hour(lerpf(HOUR_FROM, HOUR_TO, wave))

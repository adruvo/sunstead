extends Node
## Performance bench on the busiest island: the menu's showcase village (30 buildings)
## opened as a run, the cursor sweeping a new cell every frame (a fresh preview each
## frame, the worst case), then a full day time-lapse. Prints frame time statistics and
## the preview cost; writes them to out/bench.json. Run: tools\bench.cmd [frames] [island]
## With an island id (tools\bench.cmd 300 longnight) the bench opens that island with a
## village the greedy player built over BUSY_MOVES moves instead (winter: snow, ice,
## snowfall). Vsync is turned off for the run. Needs a real window.
## It also reads the GPU and CPU render time of the window's viewport every frame, which
## another program on the GPU disturbs less than the frame time. "--without=Ice,Snowfall"
## hides those nodes of the island world (by name: Ice, Snowfall, Dressing, Nature, Life,
## Water) before measuring, to find what a frame costs. "--quality=deck" measures on that
## graphics preset (tools\bench.cmd 300 "" "" deck, at 1280x800 for the Steam Deck).

const SAVE_PATH: String = "user://bench_save.json"
const SETTINGS_PATH: String = "user://bench_settings.cfg"
const BUSY_MOVES: int = 45

## Frames to measure while sweeping, from --bench=N.
var argument: String = "600"

var _times: PackedFloat32Array = PackedFloat32Array()
var _previews: PackedFloat32Array = PackedFloat32Array()
var _gpu: PackedFloat32Array = PackedFloat32Array()
var _cpu: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var frames: int = maxi(argument.to_int(), 60)
	for path: String in [SAVE_PATH, SETTINGS_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Save.use_path(SAVE_PATH)
	Platform.use_storage("user://bench_platform.json")
	var quality: String = DevTools.argument(DevTools.user_arguments(), "--quality")
	if DevTools.QUALITY.has(quality):
		Settings.set_quality(DevTools.QUALITY[quality])
		print("BENCH quality preset: %s" % quality)
	var only: String = DevTools.argument(DevTools.user_arguments(), "--island")
	if only.is_empty():
		var actions: Array[Dictionary] = []
		for entry: Dictionary in Showcase.ACTIONS:
			actions.append(entry)
		Progress.set_run(Save.data, Islands.EMBERHOLLOW, Showcase.SEED, actions)
	elif not _busy_run(StringName(only)):
		get_tree().quit(1)
		return
	IslandScene.resume_requested = true
	var started: int = Time.get_ticks_msec()
	SceneRouter.go_to_game()
	var island: IslandScene = await _island()
	if island == null:
		get_tree().quit(1)
		return
	var load_ms: int = Time.get_ticks_msec() - started
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var hidden: PackedStringArray = _hide(island)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if island.mode == IslandScene.Mode.PICK:
		island.hud.packs.card(0).pressed.emit()
	await _sweep(island, frames)
	var sweep: Dictionary = _stats(_times)
	_times.clear()
	island.play_day()
	while island.mode == IslandScene.Mode.DAY:
		await get_tree().process_frame
		_times.append(get_process_delta_time() * 1000.0)
	var day: Dictionary = _stats(_times)
	var preview: Dictionary = _stats(_previews)
	var report: Dictionary = {
		"island": String(island.run().island.id),
		"buildings": island.run().state.placements.size(),
		"island_open_ms": load_ms,
		"sweep_frame_ms": sweep,
		"timelapse_frame_ms": day,
		"preview_ms": preview,
		"sweep_gpu_ms": _stats(_gpu),
		"sweep_render_cpu_ms": _stats(_cpu),
		"hidden": hidden,
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"video_memory_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"static_memory_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"window": "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
	}
	print("BENCH: %s" % JSON.stringify(report))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://out"))
	var file: FileAccess = FileAccess.open("res://out/bench.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	get_tree().quit(0)


## Saves a run on the island with the village a greedy player builds; false for an
## unknown island.
func _busy_run(id: StringName) -> bool:
	var island: IslandDef = Islands.by_id(id)
	if island == null:
		printerr("BENCH: no island %s" % id)
		return false
	var run: RunState = RunState.new(island, Showcase.SEED)
	GreedyPlayer.new(Showcase.SEED).play_out(run, BUSY_MOVES)
	var actions: Array[Dictionary] = []
	for action: RunAction in run.actions:
		actions.append(action.to_dict())
	Progress.set_run(Save.data, String(id), Showcase.SEED, actions)
	return true


func _sweep(island: IslandScene, frames: int) -> void:
	var field: Heightfield = island.run().state.terrain.heightfield
	var cells: Array[Vector2i] = []
	for z: int in range(4, field.depth - 4):
		for x: int in range(4, field.width - 4):
			cells.append(Vector2i(x, z))
	for index: int in frames:
		var cell: Vector2i = cells[index % cells.size()]
		var screen: Vector2 = island.camera.camera.unproject_position(
			Vector3(cell.x + 0.5, field.height_at(cell.x + 0.5, cell.y + 0.5), cell.y + 0.5)
		)
		var before: int = Time.get_ticks_usec()
		island.controls.pointer_moved.emit(screen)
		_previews.append((Time.get_ticks_usec() - before) / 1000.0)
		await get_tree().process_frame
		_times.append(get_process_delta_time() * 1000.0)
		var viewport: RID = get_viewport().get_viewport_rid()
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))


## Hides the island world's nodes named in --without; returns the names it found.
func _hide(island: IslandScene) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	var wanted: String = DevTools.argument(DevTools.user_arguments(), "--without")
	if wanted.is_empty():
		return found
	for node_name: String in wanted.split(","):
		var node: Node3D = island.world.find_child(node_name, true, false) as Node3D
		if node == null:
			printerr("BENCH: no %s in the island world" % node_name)
			continue
		node.visible = false
		if node is GPUParticles3D:
			(node as GPUParticles3D).emitting = false
		found.append(node_name)
	return found


static func _stats(values: PackedFloat32Array) -> Dictionary:
	if values.is_empty():
		return {}
	var sorted: Array = Array(values)
	sorted.sort()
	var total: float = 0.0
	for value: float in values:
		total += value
	var p95: float = sorted[int(sorted.size() * 0.95)]
	var top: float = sorted[sorted.size() - 1]
	return {
		"mean": snappedf(total / values.size(), 0.01),
		"p95": snappedf(p95, 0.01),
		"max": snappedf(top, 0.01),
		"count": values.size(),
	}


func _island() -> IslandScene:
	for attempt: int in 80:
		await get_tree().create_timer(0.1).timeout
		var scene: IslandScene = get_tree().current_scene as IslandScene
		if scene != null and scene.mode != IslandScene.Mode.LOADING:
			return scene
	printerr("BENCH: the island did not open")
	return null

class_name IslandScene
extends Node3D
## The island being played: wires the session (rules and saving), the world view, the
## preview, the clock, the HUD and the input together. Holds no rules itself.

enum Mode { LOADING, PICK, PLACE, DAY, ENDED }

const PLACE_SOUNDS: Dictionary[StringName, StringName] = {
	&"timber": &"place_timber",
	&"stone": &"place_stone",
	&"earth": &"place_earth",
	&"cloth": &"place_cloth",
	&"leaves": &"place_leaves",
}
const PAUSE_LAYER: int = 20

## Set by the menu before the scene opens: continue the saved run instead of a new one.
static var resume_requested: bool = false

var mode: Mode = Mode.LOADING
var session: IslandSession
var world: IslandWorld
var camera: CameraRig
var presenter: PreviewPresenter
var clock: DayClock
var hud: Hud
var controls: IslandInput
var cursor: PlacementCursor = PlacementCursor.new()
var onboarding: Onboarding
var _overlay: CanvasLayer
var _moves_since_hint: int = 0


func _ready() -> void:
	session = (
		IslandSession.resume(Save.data, Platform.backend, Save.save_game)
		if resume_requested
		else null
	)
	resume_requested = false
	if session == null:
		var run_seed: int = randi_range(1, 1_000_000)
		session = IslandSession.start(
			Islands.EMBERHOLLOW, run_seed, Save.data, Platform.backend, Save.save_game
		)
	onboarding = Onboarding.new(Save.data)
	_build()
	Audio.play_music(&"music_island")
	var thumbs: Thumbnails = Thumbnails.new()
	add_child(thumbs)
	thumbs.render_all(world.library)
	await thumbs.finished
	thumbs.queue_free()
	hud.hand.refresh_pictures()
	_enter_phase()


func run() -> RunState:
	return session.run


func _build() -> void:
	world = IslandWorld.new()
	world.name = "World"
	add_child(world)
	world.setup(session.run)
	camera = CameraRig.new()
	camera.name = "CameraRig"
	add_child(camera)
	var field: Heightfield = session.run.state.terrain.heightfield
	camera.set_bounds(Rect2(3.0, 3.0, field.width - 6.0, field.depth - 6.0))
	camera.set_focus(world.centre(), true)
	camera.zoom = 0.62
	camera.snap()
	presenter = PreviewPresenter.new()
	presenter.name = "Preview"
	add_child(presenter)
	presenter.setup(world)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "HudLayer"
	add_child(layer)
	hud = Hud.new()
	layer.add_child(hud)
	hud.card_chosen.connect(_select)
	hud.pack_chosen.connect(_on_pack_chosen)
	hud.results.again_pressed.connect(_on_again)
	hud.results.menu_pressed.connect(_on_menu)
	clock = DayClock.new()
	clock.name = "Clock"
	add_child(clock)
	clock.hour_changed.connect(_on_hour_changed)
	clock.day_finished.connect(_on_day_finished)
	clock.set_path(session.run.state.sun)
	_overlay = CanvasLayer.new()
	_overlay.layer = PAUSE_LAYER
	add_child(_overlay)
	controls = IslandInput.new()
	controls.name = "Input"
	add_child(controls)
	_connect_input()
	Events.setting_changed.connect(_on_setting_changed)
	_on_setting_changed(&"")


func _connect_input() -> void:
	controls.pointer_moved.connect(_on_pointer)
	controls.cursor_stepped.connect(_on_cursor_step)
	controls.place_requested.connect(place)
	controls.rotate_requested.connect(_on_rotate)
	controls.card_requested.connect(_on_card_step)
	controls.hour_requested.connect(_on_hour_step)
	controls.day_requested.connect(play_day)
	controls.undo_requested.connect(undo)
	controls.orbit_requested.connect(_on_orbit)
	controls.zoom_requested.connect(_on_zoom)
	controls.pan_requested.connect(camera.pan)
	controls.pause_requested.connect(_on_pause)


## Moves to the mode the run is in and shows it.
func _enter_phase() -> void:
	var state: RunState = session.run
	match state.phase:
		RunState.Phase.PICK_PACK:
			mode = Mode.PICK
			presenter.clear()
			hud.packs.offer(state)
			Audio.play_sfx(&"pack_open")
			_hint(Onboarding.PACK)
		RunState.Phase.PLACE:
			mode = Mode.PLACE
			if state.count_in_hand(cursor.building) <= 0:
				cursor.building = _first_in_hand()
			_hint(Onboarding.MOVE)
		RunState.Phase.ENDED:
			_show_results()
	controls.enabled = mode == Mode.PLACE or mode == Mode.PICK
	hud.show_run(state, cursor.building if mode == Mode.PLACE else &"")
	_refresh_preview()


func place() -> void:
	if mode != Mode.PLACE:
		return
	cursor.refresh(session.run)
	var preview: PlacementPreview = cursor.preview
	if preview == null or not preview.valid:
		Audio.play_sfx(&"invalid", 0.05)
		return
	var kind: BuildingKind = preview.placement.kind
	if not session.apply(cursor.action()):
		Audio.play_sfx(&"invalid")
		return
	var added: Array[BuildingView] = world.sync_buildings(true)
	var sound: StringName = PLACE_SOUNDS.get(kind.material, &"place_timber")
	Audio.play_sfx(sound, 0.06)
	if preview.delta > 0:
		Audio.play_score(clampi(floori(preview.delta * 0.5), 0, 9))
	var lost: bool = preview.changes.values().any(func(change: int) -> bool: return change < 0)
	if preview.delta <= 0 or lost:
		Audio.play_sfx(&"loss", 0.04)
	presenter.clear()
	if not added.is_empty():
		_nudge_camera(added[0])
	_moves_since_hint += 1
	if onboarding.placed():
		hud.show_hint("")
	if session.run.actions.size() >= 4 and _count_places() == 3:
		_hint(Onboarding.DAY)
	_after_action(preview)


func undo() -> void:
	if mode != Mode.PLACE or not session.run.can_undo():
		Audio.play_sfx(&"invalid")
		return
	session.apply(RunAction.undo())
	world.sync_buildings(true)
	Audio.play_sfx(&"undo")
	cursor.invalidate()
	_enter_phase()


func play_day() -> void:
	if mode != Mode.PLACE and mode != Mode.PICK:
		return
	if onboarding.done(Onboarding.DAY):
		hud.show_hint("")
	_start_day(DayClock.DAY_SECONDS)
	session.watched_day()


func _start_day(seconds: float) -> void:
	mode = Mode.DAY
	controls.enabled = false
	presenter.clear()
	hud.set_playing_visible(false)
	hud.packs.visible = false
	Audio.play_sfx(&"timelapse_start")
	clock.play_day(seconds)


func _on_day_finished() -> void:
	Audio.play_sfx(&"timelapse_end")
	hud.set_playing_visible(true)
	_enter_phase()


func _after_action(preview: PlacementPreview) -> void:
	var state: RunState = session.run
	var week_turned: bool = state.phase == RunState.Phase.PICK_PACK and state.week > 0
	if week_turned and state.actions.back().type == RunAction.Type.PLACE:
		_turn_week()
		return
	if preview.changes.values().any(func(change: int) -> bool: return change < 0):
		_hint(Onboarding.LOSS)
	_enter_phase()


func _turn_week() -> void:
	var state: RunState = session.run
	world.set_sun_path(state.state.sun)
	clock.set_path(state.state.sun)
	Audio.play_sfx(&"week_bell")
	var title: String = tr("HUD_WEEK").format({"week": state.week + 1})
	hud.show_banner(title, tr("HUD_SUN_LOWER"))
	hud.show_run(state, &"")
	_hint(Onboarding.WEEK)
	if Juice.reduced_motion:
		_enter_phase()
	else:
		_start_day(5.0)


func _show_results() -> void:
	mode = Mode.ENDED
	presenter.clear()
	hud.set_playing_visible(false)
	hud.show_hint("")
	Audio.play_music(&"music_end")
	Audio.play_sfx(&"season_end")
	hud.results.show_result(session.run, session.best(), session.new_best)


func _select(id: StringName) -> void:
	if mode != Mode.PLACE or session.run.count_in_hand(id) <= 0:
		return
	if id != cursor.building:
		Audio.play_sfx(&"card_pick", 0.04)
	cursor.building = id
	hud.hand.select(id)
	hud.show_building(id)
	_refresh_preview()


func _on_card_step(step: int) -> void:
	var shown: Array[StringName] = hud.hand.shown()
	if shown.is_empty():
		return
	var at: int = maxi(shown.find(cursor.building), 0)
	_select(shown[posmod(at + step, shown.size())])


func _on_pack_chosen(slot: int) -> void:
	if mode != Mode.PICK:
		return
	session.apply(RunAction.pick(slot))
	Audio.play_ui(&"ui_confirm")
	if onboarding.done(Onboarding.PACK):
		hud.show_hint("")
	_enter_phase()


func _on_pointer(screen: Vector2) -> void:
	var hit: Vector3 = camera.pick(screen, session.run.state.terrain.heightfield)
	if hit == Vector3.INF:
		return
	_move_cursor(Vector2i(floori(hit.x), floori(hit.z)))


## The cell step a screen direction (x right, y down) makes from the current view: the
## world axis closest to it, so a stick or d-pad never moves diagonally by surprise.
func step_for(direction: Vector2i) -> Vector2i:
	var forward: Vector3 = -camera.camera.global_basis.z
	var right: Vector3 = camera.camera.global_basis.x
	var world_step: Vector3 = right * direction.x - forward * direction.y
	if absf(world_step.x) >= absf(world_step.z):
		return Vector2i(roundi(signf(world_step.x)), 0)
	return Vector2i(0, roundi(signf(world_step.z)))


func _on_cursor_step(direction: Vector2i) -> void:
	var step: Vector2i = step_for(Vector2i(direction.x, 0)) + step_for(Vector2i(0, direction.y))
	_move_cursor(cursor.cell + step)
	var target: Vector3 = Vector3(cursor.cell.x + 0.5, camera.focus().y, cursor.cell.y + 0.5)
	if Vector2(target.x, target.z).distance_to(Vector2(camera.focus().x, camera.focus().z)) > 6.0:
		camera.set_focus(camera.focus().lerp(target, 0.35))


func _move_cursor(cell: Vector2i) -> void:
	var field: Heightfield = session.run.state.terrain.heightfield
	var clamped: Vector2i = cell.clamp(Vector2i.ZERO, Vector2i(field.width - 1, field.depth - 1))
	if clamped == cursor.cell:
		return
	cursor.cell = clamped
	if mode == Mode.PLACE:
		Audio.play_sfx(&"cursor_step", 0.1, -8.0)
		_refresh_preview()
		_moves_since_hint += 1
		if _moves_since_hint > 12 and onboarding.done(Onboarding.MOVE):
			hud.show_hint("")
			_hint(Onboarding.CLOCK)


func _on_rotate(step: int) -> void:
	if mode != Mode.PLACE:
		return
	cursor.turn(step)
	Audio.play_sfx(&"rotate", 0.05)
	if onboarding.done(Onboarding.ROTATE):
		hud.show_hint("")
	_refresh_preview()


func _on_hour_step(step: int) -> void:
	clock.scrub(step)


func _on_orbit(step: int) -> void:
	camera.orbit(step)
	_refresh_preview()


func _on_zoom(amount: float) -> void:
	camera.zoom_by(amount)
	clock.zoom = camera.zoom


func _on_hour_changed(hour: float) -> void:
	world.set_hour(hour)
	hud.hour_dial.show_hour(clock.path, hour)


func _refresh_preview() -> void:
	if mode != Mode.PLACE:
		presenter.clear()
		return
	cursor.refresh(session.run)
	presenter.show_preview(cursor.preview, cursor.ghost_placement(session.run), clock.path)
	var preview: PlacementPreview = cursor.preview
	if preview != null and preview.valid and cursor.building == Buildings.COTTAGE:
		if preview.points * 2 < preview.placement.kind.value:
			_hint(Onboarding.ROTATE)


func _hint(key: String) -> void:
	if onboarding.offer(key):
		hud.show_hint(
			tr(key).format(
				{"rotate": InputHints.glyph(&"rotate"), "day": InputHints.glyph(&"timelapse")}
			)
		)


func _first_in_hand() -> StringName:
	for id: StringName in Buildings.ORDER:
		if session.run.count_in_hand(id) > 0:
			return id
	return &""


func _count_places() -> int:
	var count: int = 0
	for action: RunAction in session.run.actions:
		if action.type == RunAction.Type.PLACE:
			count += 1
	return count


func _nudge_camera(view: BuildingView) -> void:
	if Juice.reduced_motion:
		return
	var centre_2d: Vector2 = view.placement.centre()
	camera.set_focus(camera.focus().lerp(Vector3(centre_2d.x, camera.focus().y, centre_2d.y), 0.08))


func _on_pause() -> void:
	if mode == Mode.ENDED or get_tree().paused:
		return
	var menu: PauseMenu = PauseMenu.new()
	get_tree().paused = true
	Events.pause_changed.emit(true)
	UiOverlay.open(hud, menu, _overlay)
	menu.resumed.connect(_on_resumed)
	menu.menu_requested.connect(_on_menu)


func _on_resumed() -> void:
	get_tree().paused = false
	Events.pause_changed.emit(false)


func _on_again() -> void:
	SceneRouter.go_to_game()


func _on_menu() -> void:
	Save.save_game()
	SceneRouter.go_to_menu()


func _on_setting_changed(_key: StringName) -> void:
	camera.invert_orbit = Settings.data.invert_orbit
	controls.cursor_speed = Settings.data.cursor_speed
	if mode == Mode.PLACE:
		_refresh_preview()

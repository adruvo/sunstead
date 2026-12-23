extends Node
## Store art from the game itself: every Steamworks capsule size (docs/release.md, "Store
## art") rendered from Willow Holm with a village in autumn gold, the great willow as the
## one focal point and the logo lockup (CapsuleTitle) on the calm sea beside it, plus
## gameplay screenshots at 1920x1080. A small_check picture shows the small capsule at the
## 120 px of the search list. Renders off screen
## in SubViewports that share the island's world, so every asset has its exact size.
## Run: tools\capsules.cmd   Files in out/store/.

const SAVE_PATH: String = "user://capsules_save.json"
const SETTINGS_PATH: String = "user://capsules_settings.cfg"
const OUT: String = "res://out/store"
const THEME: String = "res://src/ui/theme/main_theme.tres"
## Islands for the screenshots besides the showcase village: (id, seed, placements).
const VILLAGES: Array[Array] = [
	[&"willow_holm", 7, 24],
	[&"longnight", 5, 26],
	[&"saltmeadow", 3, 24],
]
## The island of the capsules: id, seed, placements of the greedy village, its season.
const STORE_ISLAND: Array = [&"willow_holm", 7, 24]
const STORE_SEASON: Seasons.Season = Seasons.Season.AUTUMN
## Store assets: name, size, logo layout ("" none), zoom, heading, hour (share of the
## afternoon from 15:00 to sunset), where the great willow lands (share of the frame).
const ASSETS: Array[Array] = [
	["header_capsule", Vector2i(920, 430), "right", 0.2, 3, 0.45, Vector2(0.26, 0.58)],
	["small_capsule", Vector2i(462, 174), "side", 0.0, 3, 0.45, Vector2(0.2, 0.5)],
	["main_capsule", Vector2i(1232, 706), "right", 0.2, 3, 0.45, Vector2(0.26, 0.58)],
	["vertical_capsule", Vector2i(748, 896), "top", 0.2, 3, 0.45, Vector2(0.5, 0.66)],
	["page_background", Vector2i(1438, 810), "", 0.5, 3, 0.8, Vector2(0.3, 0.55)],
	["library_capsule", Vector2i(600, 900), "top", 0.2, 3, 0.5, Vector2(0.5, 0.68)],
	["library_header", Vector2i(920, 430), "right", 0.22, 3, 0.55, Vector2(0.26, 0.58)],
	["library_hero", Vector2i(3840, 1240), "", 0.34, 3, 0.55, Vector2(0.36, 0.55)],
]
const NO_AIM: Vector2 = Vector2(-1.0, -1.0)
## Width of a small capsule in the store's search list, for the legibility check.
const SEARCH_WIDTH: int = 120

## Unused label from the command line (--capsules).
var argument: String = ""

var _island: IslandScene
var _theme: Theme


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().borderless = true
	get_window().position = Vector2i.ZERO
	get_window().size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for path: String in [SAVE_PATH, SETTINGS_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_language("en")
	Settings.set_quality(SettingsData.Quality.ULTRA)
	Save.use_path(SAVE_PATH)
	Platform.use_storage("user://capsules_platform.json")
	_theme = load(THEME)
	var store_id: StringName = STORE_ISLAND[0]
	var store_seed: int = STORE_ISLAND[1]
	var store_count: int = STORE_ISLAND[2]
	if not await _open(store_id, store_seed, _greedy_actions(store_id, store_seed, store_count)):
		get_tree().quit(1)
		return
	_island.world.set_season(STORE_SEASON)
	_island.clock.set_season(Seasons.look(STORE_SEASON))
	for asset: Array in ASSETS:
		await _asset(asset)
	await _logo()
	var actions: Array[Dictionary] = []
	for entry: Dictionary in Showcase.ACTIONS:
		actions.append(entry)
	if not await _open(Islands.EMBERHOLLOW, Showcase.SEED, actions):
		get_tree().quit(1)
		return
	await _screenshots_here("emberhollow", [0.2, 0.75])
	for village: Array in VILLAGES:
		var id: StringName = village[0]
		var seed_value: int = village[1]
		var count: int = village[2]
		if not await _open(id, seed_value, _greedy_actions(id, seed_value, count)):
			get_tree().quit(1)
			return
		await _screenshots_here(String(id), [0.6])
	print("CAPSULES OK: %s" % ProjectSettings.globalize_path(OUT))
	get_tree().quit(0)


## Opens an island with a saved run of these actions; false when it did not open.
func _open(id: StringName, seed_value: int, actions: Array[Dictionary]) -> bool:
	Save.data = SaveMigrations.defaults()
	Progress.unlock(Save.data, String(id))
	Progress.set_run(Save.data, String(id), seed_value, actions)
	var previous: int = _island.get_instance_id() if _island != null else 0
	IslandScene.resume_requested = true
	SceneRouter.go_to_game()
	_island = await _wait_island(previous)
	if _island == null:
		return false
	if _island.mode == IslandScene.Mode.PICK:
		_island.hud.packs.card(0).pressed.emit()
	await _wait(1.2)
	return true


## A village built by the greedy player, as saved actions.
static func _greedy_actions(id: StringName, seed_value: int, count: int) -> Array[Dictionary]:
	var run: RunState = RunState.new(Islands.by_id(id), seed_value)
	var player: GreedyPlayer = GreedyPlayer.new(seed_value)
	var placed: int = 0
	while placed < count and run.phase != RunState.Phase.ENDED:
		var action: RunAction = (
			RunAction.pick(0) if run.phase == RunState.Phase.PICK_PACK else player.best_move(run)
		)
		if not run.apply(action):
			break
		if action.type == RunAction.Type.PLACE:
			placed += 1
	var list: Array[Dictionary] = []
	for action: RunAction in run.actions:
		list.append(action.to_dict())
	return list


func _asset(asset: Array) -> void:
	var name: String = asset[0]
	var size: Vector2i = asset[1]
	var title: String = asset[2]
	var zoom: float = asset[3]
	var heading: int = asset[4]
	var share: float = asset[5]
	var focal: Vector2 = asset[6]
	_island.hud.visible = false
	_island.presenter.clear()
	_island.camera.heading = heading
	_island.camera.set_focus(_willow(), true)
	_island.camera.zoom = zoom
	_island.camera.snap()
	_set_afternoon(share)
	await _wait(0.6)
	var image: Image = await _render(size, title, focal)
	if name == "page_background":
		image = _ambient(image)
	_save(image, name)
	if name == "small_capsule":
		var check: Image = image.duplicate()
		check.resize(SEARCH_WIDTH, SEARCH_WIDTH * size.y / size.x, Image.INTERPOLATE_LANCZOS)
		_save(check, "small_check")


## The great willow of the store island, at the height of its crown's middle.
func _willow() -> Vector3:
	var recipe: IslandRecipe = _island.run().island.recipe
	var cell: Vector2i = recipe.landmark_cells[0]
	var field: Heightfield = _island.run().state.terrain.heightfield
	return Vector3(cell.x + 1.0, field.height_at(cell.x + 1.0, cell.y + 1.0) + 1.0, cell.y + 1.0)


## The hour at a share of the way from 15:00 to sunset (0: 15:00, 1: sunset).
func _set_afternoon(share: float) -> void:
	var sunset: float = _island.clock.path.sunset_hour()
	_island.clock.set_hour(lerpf(15.0, sunset - 0.15, share))


## The island's world seen by the island camera at another size, moved sideways so the
## great willow lands at focal (shares of the frame; NO_AIM keeps the island camera's view),
## with the logo over it.
func _render(size: Vector2i, title: String, focal: Vector2 = NO_AIM) -> Image:
	var view: SubViewport = SubViewport.new()
	view.size = size
	view.world_3d = get_viewport().world_3d
	view.msaa_3d = Viewport.MSAA_4X
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var source: Camera3D = _island.camera.camera
	var eye: Camera3D = Camera3D.new()
	eye.fov = source.fov
	eye.near = source.near
	eye.far = source.far
	eye.keep_aspect = Camera3D.KEEP_HEIGHT if size.x >= size.y else Camera3D.KEEP_WIDTH
	view.add_child(eye)
	eye.global_transform = source.global_transform
	eye.make_current()
	if focal != NO_AIM:
		_aim(eye, size, focal)
	if not title.is_empty():
		view.add_child(CapsuleTitle.new(size, title, _theme))
	for frame: int in 4:
		await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	view.queue_free()
	return image


## Slides the camera in its own plane (h_offset, v_offset) so the willow is seen at focal.
func _aim(eye: Camera3D, size: Vector2i, focal: Vector2) -> void:
	var target: Vector3 = _willow()
	var seen: Vector2 = eye.unproject_position(target)
	var wanted: Vector2 = Vector2(size) * focal
	var depth: float = -(eye.global_transform.affine_inverse() * target).z
	var span: float = 2.0 * depth * tan(deg_to_rad(eye.fov) * 0.5)
	var per_pixel: float = span / (size.y if eye.keep_aspect == Camera3D.KEEP_HEIGHT else size.x)
	var move: Vector2 = (seen - wanted) * per_pixel
	eye.h_offset = move.x
	eye.v_offset = -move.y


## The library logo: the title alone with a small sun mark, on a transparent background.
func _logo() -> void:
	var size: Vector2i = Vector2i(1280, 720)
	var view: SubViewport = SubViewport.new()
	view.size = size
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var frame: Control = Control.new()
	frame.size = Vector2(size)
	frame.theme = _theme
	view.add_child(frame)
	var sun: CapsuleTitle.SunMark = CapsuleTitle.SunMark.new()
	sun.position = Vector2(size.x * 0.5 - 90.0, 70.0)
	sun.size = Vector2(180.0, 180.0)
	frame.add_child(sun)
	var label: Label = Label.new()
	label.text = "Sunstead"
	label.theme_type_variation = &"TitleLabel"
	label.add_theme_font_size_override("font_size", 230)
	label.add_theme_color_override("font_shadow_color", Color(0.08, 0.05, 0.1, 0.6))
	label.add_theme_constant_override("shadow_offset_y", 6)
	label.add_theme_constant_override("shadow_outline_size", 18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(0.0, 220.0)
	label.size = Vector2(size.x, 440.0)
	frame.add_child(label)
	for frame_index: int in 4:
		await RenderingServer.frame_post_draw
	_save(view.get_texture().get_image(), "library_logo")
	view.queue_free()


## Gameplay screenshots with the HUD, a building in hand over the busiest spot, at the
## given shares of the afternoon.
func _screenshots_here(label: String, shares: Array) -> void:
	_island.hud.visible = true
	_island.camera.frame_island(_island.world.frame_points(), true)
	for share: float in shares:
		_set_afternoon(share)
		_hold_first_card()
		await _wait(0.8)
		var image: Image = await _render(Vector2i(1920, 1080), "")
		var shown: Image = _with_hud(image)
		_save(shown, "screenshot_%s_%02d" % [label, int(share * 100.0)])


func _hold_first_card() -> void:
	for id: StringName in [&"cottage", &"chapel", &"watchtower", &"windmill", &"ice_house"]:
		if _island.run().count_in_hand(id) > 0:
			_island.hud.card_chosen.emit(id)
			return


## The window's own picture (with the HUD) when the window really is 1920x1080, else the
## render of the same moment without the HUD.
func _with_hud(render: Image) -> Image:
	var window: Image = get_tree().root.get_viewport().get_texture().get_image()
	if window.get_size() == Vector2i(1920, 1080):
		return window
	return render


## A calmer copy for the page background: darker and less saturated, so the page text
## sits on it.
static func _ambient(image: Image) -> Image:
	var calm: Image = image.duplicate()
	for y: int in calm.get_height():
		for x: int in calm.get_width():
			var colour: Color = calm.get_pixel(x, y)
			var grey: float = colour.get_luminance()
			var muted: Color = Color(grey, grey, grey).lerp(colour, 0.55)
			calm.set_pixel(x, y, muted.lerp(CapsuleTitle.POOL, 0.45))
	return calm


func _save(image: Image, name: String) -> void:
	var size: Vector2i = image.get_size()
	var file: String = "%s/%s_%dx%d.png" % [OUT, name, size.x, size.y]
	var error: Error = image.save_png(ProjectSettings.globalize_path(file))
	if error != OK:
		printerr("CAPSULES: cannot save %s (%s)" % [file, error_string(error)])
		return
	print("CAPSULES wrote %s" % file)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


## The newly opened island, not the one that is being closed.
func _wait_island(previous: int) -> IslandScene:
	for attempt: int in 120:
		await _wait(0.1)
		var scene: IslandScene = get_tree().current_scene as IslandScene
		if (
			scene != null
			and scene.get_instance_id() != previous
			and scene.mode != IslandScene.Mode.LOADING
		):
			return scene
	printerr("CAPSULES: the island did not open")
	return null

extends Node
## Store art from the game itself: every Steamworks capsule size (docs/release.md, "Store
## art") rendered from a lived-in island at a golden hour of the time-lapse, with the title
## where the asset allows text, plus gameplay screenshots at 1920x1080. Renders off screen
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
## Store assets: name, size, title placement ("" none), zoom, heading, hour (share of the
## afternoon from 15:00 to sunset), focus shift in cells (x, z) from the village.
const ASSETS: Array[Array] = [
	["header_capsule", Vector2i(920, 430), "left", 0.34, 1, 0.55, Vector2(1.0, 0.0)],
	["small_capsule", Vector2i(462, 174), "fill", 0.3, 1, 0.55, Vector2(0.0, 0.0)],
	["main_capsule", Vector2i(1232, 706), "left", 0.42, 1, 0.7, Vector2(2.0, 1.0)],
	["vertical_capsule", Vector2i(748, 896), "top", 0.36, 0, 0.6, Vector2(0.0, 1.0)],
	["page_background", Vector2i(1438, 810), "", 0.62, 2, 0.85, Vector2(0.0, 0.0)],
	["library_capsule", Vector2i(600, 900), "top", 0.32, 0, 0.75, Vector2(0.0, 0.0)],
	["library_header", Vector2i(920, 430), "left", 0.34, 3, 0.5, Vector2(0.0, 0.0)],
	["library_hero", Vector2i(3840, 1240), "", 0.5, 1, 0.8, Vector2(1.0, 2.0)],
]
const VILLAGE: Vector2 = Vector2(13.0, 21.0)
const SKY_TOP: Color = Color("2a2440")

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
	var actions: Array[Dictionary] = []
	for entry: Dictionary in Showcase.ACTIONS:
		actions.append(entry)
	if not await _open(Islands.EMBERHOLLOW, Showcase.SEED, actions):
		get_tree().quit(1)
		return
	for asset: Array in ASSETS:
		await _asset(asset)
	await _logo()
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
	var shift: Vector2 = asset[6]
	_island.hud.visible = false
	_island.presenter.clear()
	_island.camera.heading = heading
	var focus: Vector2 = VILLAGE + shift
	_island.camera.set_focus(Vector3(focus.x, 0.6, focus.y), true)
	_island.camera.zoom = zoom
	_island.camera.snap()
	_set_afternoon(share)
	await _wait(0.6)
	var image: Image = await _render(size, title)
	if name == "page_background":
		image = _ambient(image)
	_save(image, name)


## The hour at a share of the way from 15:00 to sunset (0: 15:00, 1: sunset).
func _set_afternoon(share: float) -> void:
	var sunset: float = _island.clock.path.sunset_hour()
	_island.clock.set_hour(lerpf(15.0, sunset - 0.15, share))


## The island's world seen by the island camera at another size, with the title over it.
func _render(size: Vector2i, title: String) -> Image:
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
	if not title.is_empty():
		view.add_child(_title(size, title))
	for frame: int in 4:
		await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	view.queue_free()
	return image


## The title as on the main menu: the serif display face in warm white with a soft
## shadow, placed so it never covers the village.
func _title(size: Vector2i, where: String) -> Control:
	var frame: Control = Control.new()
	frame.size = Vector2(size)
	frame.theme = _theme
	var shade: TextureRect = TextureRect.new()
	shade.texture = _shade_texture(where)
	shade.size = Vector2(size)
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.add_child(shade)
	var label: Label = Label.new()
	label.text = "Sunstead"
	label.theme_type_variation = &"TitleLabel"
	label.add_theme_color_override("font_shadow_color", Color(0.08, 0.05, 0.1, 0.55))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", maxi(2, size.y / 140))
	label.add_theme_constant_override("shadow_outline_size", maxi(6, size.y / 40))
	var height: float = float(mini(size.x, size.y))
	var font_size: int = int(height * 0.22)
	match where:
		"fill":
			font_size = int(size.y * 0.52)
		"top":
			font_size = int(size.x * 0.2)
	label.add_theme_font_size_override("font_size", font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(label)
	match where:
		"left":
			label.position = Vector2(size.x * 0.05, size.y * 0.06)
			label.size = Vector2(size.x * 0.5, size.y * 0.42)
		"fill":
			label.position = Vector2.ZERO
			label.size = Vector2(size)
		"top":
			label.position = Vector2(0.0, size.y * 0.05)
			label.size = Vector2(size.x, size.y * 0.24)
	return frame


## A gradient from the sky colour where the title sits to clear, so the title reads on any
## picture.
static func _shade_texture(where: String) -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	var strength: float = 0.35 if where == "fill" else 0.55
	gradient.set_color(0, Color(SKY_TOP, strength))
	gradient.set_color(1, Color(SKY_TOP, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	match where:
		"left":
			texture.fill_from = Vector2(0.0, 0.0)
			texture.fill_to = Vector2(0.65, 0.75)
		"top":
			texture.fill_from = Vector2(0.5, 0.0)
			texture.fill_to = Vector2(0.5, 0.42)
		_:
			texture.fill_from = Vector2(0.5, 0.5)
			texture.fill_to = Vector2(0.5, 1.4)
			texture.fill = GradientTexture2D.FILL_RADIAL
	return texture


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
	var sun: SunMark = SunMark.new()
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
			calm.set_pixel(x, y, muted.lerp(SKY_TOP, 0.45))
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


## The logomark: a sun disc with short rays in the game's gold.
class SunMark:
	extends Control

	func _draw() -> void:
		var centre: Vector2 = size * 0.5
		var radius: float = size.x * 0.24
		for ray: int in 12:
			var angle: float = TAU * float(ray) / 12.0
			var way: Vector2 = Vector2(cos(angle), sin(angle))
			draw_line(
				centre + way * radius * 1.35,
				centre + way * radius * 1.85,
				Palette.ACCENT,
				10.0,
				true
			)
		draw_circle(centre, radius, Palette.ACCENT)

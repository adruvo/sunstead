extends Control
## Main menu over the living island: continue, play (the island select screen over the
## menu), endless and daily (their screen over the menu), settings, quit. Works with
## keyboard, gamepad and mouse.

const SETTINGS_SCENE: PackedScene = preload("res://src/ui/settings/settings_screen.tscn")

## Sends a daily score that did not reach its board before (Steam was offline).
var _pending_board: DailyBoard

@onready var _content: MarginContainer = %Content
@onready var _continue: Button = %Continue
@onready var _play: Button = %Play
@onready var _endless: Button = %Endless
@onready var _settings: Button = %Settings
@onready var _quit: Button = %Quit
@onready var _best_score: Label = %BestScore
@onready var _demo_badge: PanelContainer = %DemoBadge
@onready var _version: Label = %Version
@onready var _hints: HintBar = %Hints
@onready var _shade: TextureRect = %Shade


func _ready() -> void:
	_continue.pressed.connect(_on_continue)
	_play.pressed.connect(_on_play)
	_endless.pressed.connect(_on_endless)
	_settings.pressed.connect(_on_settings)
	_quit.pressed.connect(_on_quit)
	_continue.visible = Progress.has_run(Save.data)
	_play.theme_type_variation = &"" if _continue.visible else &"PrimaryButton"
	_demo_badge.visible = Platform.entitlements.is_demo()
	_endless.visible = not Platform.entitlements.is_demo()
	_send_pending_daily()
	Platform.backend.show_presence(RichPresence.menu())
	_version.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_version.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", ""))
	_hints.text_variation = &"HudSmallLabel"
	_hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_QUIT"])
	_shade.texture = _shade_texture()
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_refresh_best_score()
	Audio.play_music(&"music_menu")
	UiOverlay.focus(_continue if _continue.visible else _play)
	Juice.slide_in(_content, Vector2(-60.0, 0.0), 0.4)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_best_score()


func _unhandled_input(event: InputEvent) -> void:
	if _is_blocked():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_quit()


func _is_blocked() -> bool:
	return _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED


func _refresh_best_score() -> void:
	var id: String = Progress.last_island(Save.data)
	var best: int = Progress.best(Save.data, id)
	_best_score.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_best_score.text = (
		(
			tr("MENU_BEST_SCORE")
			. format(
				{
					"island": tr(Islands.by_id(StringName(id)).name_key()),
					"score": best,
					"suns": Progress.suns(Save.data, id),
				}
			)
		)
		if best > 0
		else ""
	)


static func _shade_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(Palette.BACKGROUND, 0.62))
	gradient.set_color(1, Color(Palette.BACKGROUND, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.0, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


func _exit_tree() -> void:
	if _pending_board != null:
		_pending_board.close()


func _send_pending_daily() -> void:
	var record: Dictionary = Progress.daily(Save.data)
	if str(record["day"]).is_empty() or record["sent"]:
		return
	_pending_board = DailyBoard.new(
		Platform.backend, Save.data, Save.save_game, StringName(str(record["day"]))
	)
	_pending_board.send_pending()


func _on_continue() -> void:
	Audio.play_ui(&"ui_confirm")
	IslandScene.resume_requested = true
	SceneRouter.go_to_game()


func _on_play() -> void:
	Audio.play_ui(&"ui_confirm")
	var screen: IslandSelect = IslandSelect.new()
	screen.island_chosen.connect(_on_island_chosen)
	screen.tree_exited.connect(_hints.set.bind(&"modulate", Color.WHITE))
	_hints.modulate = Color.TRANSPARENT
	UiOverlay.open(_content, screen, self)


func _on_endless() -> void:
	Audio.play_ui(&"ui_confirm")
	var screen: EndlessScreen = EndlessScreen.new()
	screen.island_chosen.connect(_on_island_chosen)
	screen.tree_exited.connect(_hints.set.bind(&"modulate", Color.WHITE))
	_hints.modulate = Color.TRANSPARENT
	UiOverlay.open(_content, screen, self)


## A new run replaces an open one, so that asks first. Choosing the open run continues it.
func _on_island_chosen(id: StringName) -> void:
	if not Progress.has_run(Save.data):
		_start(id)
		return
	var open_id: String = str(Progress.saved_run(Save.data)["island"])
	if open_id == String(id):
		_on_continue()
		return
	var open_island: IslandDef = Islands.by_id(StringName(open_id))
	if open_island == null:
		_start(id)
		return
	var daily_open: bool = EndlessIslands.is_daily(StringName(open_id))
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"SELECT_REPLACE_TITLE",
		tr("DAILY_REPLACE_TEXT" if daily_open else "SELECT_REPLACE_TEXT").format(
			{"island": tr(open_island.name_key())}
		),
		"SELECT_REPLACE_CONFIRM"
	)
	var screen: Control = find_child("IslandSelect", false, false)
	if screen == null:
		screen = find_child("EndlessScreen", false, false)
	UiOverlay.open(screen if screen else _content, dialog, self)
	dialog.finished.connect(_on_replace_answer.bind(id))


func _on_replace_answer(confirmed: bool, id: StringName) -> void:
	if confirmed:
		_start(id)


## Leaving an open daily try counts it; the menu sends its score the next time it opens.
func _start(id: StringName) -> void:
	IslandScene.resume_requested = false
	IslandScene.island_requested = id
	Progress.leave_run(Save.data)
	Save.save_game()
	SceneRouter.go_to_game()


func _on_settings() -> void:
	var screen: Control = SETTINGS_SCENE.instantiate()
	UiOverlay.open(_content, screen, self)


func _on_quit() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create("QUIT_TITLE", "QUIT_TEXT", "QUIT_CONFIRM")
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(_on_quit_answer)


func _on_quit_answer(confirmed: bool) -> void:
	if confirmed:
		SceneRouter.quit_game()

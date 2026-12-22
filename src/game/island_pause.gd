class_name IslandPause
extends CanvasLayer
## The pause menu over the island: stops the tree, opens the menu over the HUD and hands
## focus back when it closes. Asks the island to leave through menu_requested.

signal menu_requested

const LAYER: int = 20

var _hud: Control


func setup(hud: Control) -> void:
	name = "PauseLayer"
	layer = LAYER
	_hud = hud


## Opens the pause menu unless the game is already paused.
func open() -> void:
	if get_tree().paused:
		return
	var menu: PauseMenu = PauseMenu.new()
	get_tree().paused = true
	Events.pause_changed.emit(true)
	UiOverlay.open(_hud, menu, self)
	menu.resumed.connect(_on_resumed)
	menu.menu_requested.connect(menu_requested.emit)


func _on_resumed() -> void:
	get_tree().paused = false
	Events.pause_changed.emit(false)

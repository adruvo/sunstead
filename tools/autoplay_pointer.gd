class_name AutoplayPointer
extends RefCounted
## Points at cells for tools/autoplay.gd the way a player does: pans the view with the
## keys until the cell is clear of the HUD, turns the view when a hill or a stack hides
## it, or steps the pad cursor there.

var _do: AutoplayDriver
var _viewport: Viewport


func _init(driver: AutoplayDriver, viewport: Viewport) -> void:
	_do = driver
	_viewport = viewport


## Pans the view with the WASD keys until a cell is well inside the screen, away from the
## HUD, and returns where it is on screen.
func into_view(island: IslandScene, target: Vector2i) -> Vector2:
	var field: Heightfield = island.run().state.terrain.heightfield
	var point: Vector3 = Vector3(target.x + 0.5, 0.0, target.y + 0.5)
	point.y = field.height_at(point.x, point.z)
	var area: Rect2 = _viewport.get_visible_rect()
	var safe: Rect2 = area.grow_individual(
		-area.size.x * 0.22, -area.size.y * 0.2, -area.size.x * 0.22, -area.size.y * 0.3
	)
	for attempt: int in 30:
		await _do.wait(0.12)
		var screen: Vector2 = island.camera.camera.unproject_position(point)
		if safe.has_point(screen) and sees(island, screen, target):
			return screen
		if safe.has_point(screen):
			# A hill or a stack hides the cell: turn the view like a player would.
			await _do.key(KEY_E)
			await _do.wait(0.5)
			continue
		var keys: Array[Key] = []
		if screen.x < safe.position.x:
			keys.append(KEY_A)
		elif screen.x > safe.end.x:
			keys.append(KEY_D)
		if screen.y < safe.position.y:
			keys.append(KEY_W)
		elif screen.y > safe.end.y:
			keys.append(KEY_S)
		await _do.hold(keys, 0.15)
	return island.camera.camera.unproject_position(point)


## True when the pointer at screen lands on target (nothing in front hides it).
func sees(island: IslandScene, screen: Vector2, target: Vector2i) -> bool:
	var ground: Vector3 = island.camera.pick(screen, island.run().state.terrain.heightfield)
	return ground != Vector3.INF and Vector2i(floori(ground.x), floori(ground.z)) == target


func pad_to(island: IslandScene, target: Vector2i) -> void:
	var buttons: Dictionary[JoyButton, Vector2i] = {
		JOY_BUTTON_DPAD_UP: Vector2i(0, -1),
		JOY_BUTTON_DPAD_DOWN: Vector2i(0, 1),
		JOY_BUTTON_DPAD_LEFT: Vector2i(-1, 0),
		JOY_BUTTON_DPAD_RIGHT: Vector2i(1, 0),
	}
	for attempt: int in 60:
		var gap: Vector2i = target - island.cursor.cell
		if gap == Vector2i.ZERO:
			return
		for button: JoyButton in buttons:
			var step: Vector2i = island.camera.grid_step(buttons[button])
			if (
				(step.x != 0 and signi(step.x) == signi(gap.x))
				or (step.y != 0 and signi(step.y) == signi(gap.y))
			):
				await _do.pad(button)
				break
	_do.fail("the pad cursor did not reach %s" % str(target))

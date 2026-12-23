class_name ToolIsland
extends RefCounted
## Opens a campaign or generated island with a saved run for the look tools (capsules,
## trailer): a fresh save that holds only that run, the island scene through the router,
## and the first pack picked when the run waits for one.


## A village built by the greedy player, as saved actions: the first count placements.
static func greedy_actions(id: StringName, seed_value: int, count: int) -> Array[Dictionary]:
	var run: RunState = RunState.new(Islands.by_id(id), seed_value)
	var player: GreedyPlayer = GreedyPlayer.new(seed_value)
	var placed: int = 0
	while placed < count and run.phase != RunState.Phase.ENDED:
		var action: RunAction = (
			RunAction.pick(0) if run.phase == RunState.Phase.PICK_PACK else player.best_move(run)
		)
		if action == null or not run.apply(action):
			break
		if action.type == RunAction.Type.PLACE:
			placed += 1
	var list: Array[Dictionary] = []
	for action: RunAction in run.actions:
		list.append(action.to_dict())
	return list


## Opens the island with a saved run of these actions; null when it did not open in time.
## previous_id is the instance id of the island scene that is being closed (0 when none).
static func open(
	tree: SceneTree, id: StringName, seed_value: int, actions: Array[Dictionary], previous_id: int
) -> IslandScene:
	Save.data = SaveMigrations.defaults()
	Progress.unlock(Save.data, String(id))
	Progress.set_run(Save.data, String(id), seed_value, actions)
	IslandScene.resume_requested = true
	SceneRouter.go_to_game()
	var island: IslandScene = await _wait_island(tree, previous_id)
	if island == null:
		return null
	if island.mode == IslandScene.Mode.PICK:
		island.hud.packs.card(0).pressed.emit()
	return island


## The newly opened island, not the one that is being closed.
static func _wait_island(tree: SceneTree, previous: int) -> IslandScene:
	for attempt: int in 120:
		await tree.create_timer(0.1, true, false, true).timeout
		var scene: IslandScene = tree.current_scene as IslandScene
		if (
			scene != null
			and scene.get_instance_id() != previous
			and scene.mode != IslandScene.Mode.LOADING
		):
			return scene
	printerr("TOOL ISLAND: the island did not open")
	return null

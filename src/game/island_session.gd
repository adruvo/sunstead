class_name IslandSession
extends RefCounted
## One run as the game plays it: the RunState plus everything around the rules that must
## happen after each action: saving the action list, progress, stats, achievements and
## rich presence. The scene drives it; the rules stay in RunState.

signal applied(action: RunAction, week_before: int)

var run: RunState
var island_id: StringName
## True when the finished run set a new best on this island.
var new_best: bool = false
## The island the finished run opened in the campaign, &"" when none.
var opened: StringName = &""
var _save: Dictionary
var _backend: PlatformBackend
var _persist: Callable


## save_data is the loaded save (Save.data), persist writes it to disk (Save.save_game).
func _init(
	island_run: RunState, save_data: Dictionary, backend: PlatformBackend, persist: Callable
) -> void:
	run = island_run
	island_id = island_run.island.id
	_save = save_data
	_backend = backend
	_persist = persist
	_presence()


static func start(
	id: StringName,
	run_seed: int,
	save_data: Dictionary,
	backend: PlatformBackend,
	persist: Callable
) -> IslandSession:
	var island: IslandDef = Islands.by_id(id)
	if island == null:
		push_error("No island named %s" % id)
		return null
	var session: IslandSession = IslandSession.new(
		RunState.new(island, run_seed), save_data, backend, persist
	)
	if not island.is_generated():
		Progress.set_last_island(save_data, String(id))
	session._store_run()
	return session


## The run saved in the profile, replayed; null when there is none or it is broken.
static func resume(
	save_data: Dictionary, backend: PlatformBackend, persist: Callable
) -> IslandSession:
	var saved: Dictionary = Progress.saved_run(save_data)
	if saved.is_empty():
		return null
	var island: IslandDef = Islands.by_id(StringName(str(saved.get("island", ""))))
	if island == null:
		push_error("Saved run names an unknown island: %s" % str(saved.get("island")))
		Progress.clear_run(save_data)
		return null
	var actions: Array[RunAction] = []
	var stored: Variant = saved.get("actions", [])
	var items: Array = stored if stored is Array else []
	for item: Variant in items:
		var action: RunAction = null
		if item is Dictionary:
			var entry: Dictionary = item
			action = RunAction.from_dict(entry)
		if action == null:
			push_error("Saved run has a broken action: %s" % str(item))
			break
		actions.append(action)
	var run_seed: int = Progress.run_seed(save_data)
	var replayed: RunState = RunState.replay(island, run_seed, actions)
	return IslandSession.new(replayed, save_data, backend, persist)


func apply(action: RunAction) -> bool:
	var week_before: int = run.week
	if not run.apply(action):
		return false
	if action.type == RunAction.Type.PLACE:
		Progress.add_stat(_save, "placements", 1)
		_backend.add_stat_int(GameConfig.STAT_PLACEMENTS, 1)
		_backend.unlock_achievement(GameConfig.ACHIEVEMENT_FIRST_LIGHT)
	if run.week > week_before:
		_backend.unlock_achievement(GameConfig.ACHIEVEMENT_FIRST_WEEK)
	if run.suns() >= 1:
		_backend.unlock_achievement(GameConfig.ACHIEVEMENT_ONE_SUN)
	if run.suns() >= 3:
		_backend.unlock_achievement(GameConfig.ACHIEVEMENT_THREE_SUNS)
	if run.phase == RunState.Phase.ENDED:
		_finish()
	else:
		_store_run()
	_presence()
	_backend.store_stats()
	applied.emit(action, week_before)
	return true


## Best score to compare the run with: of this campaign island, or of endless runs that
## started in the same season.
func best() -> int:
	if run.island.mode == IslandDef.Mode.ENDLESS:
		return Progress.endless_best(_save, run.island.season)
	return Progress.best(_save, island_id)


## Counts a watched day (time-lapse) for the stats.
func watched_day() -> void:
	Progress.add_stat(_save, "days_watched", 1)
	_backend.add_stat_int(GameConfig.STAT_DAYS_WATCHED, 1)


func _finish() -> void:
	match run.island.mode:
		IslandDef.Mode.CAMPAIGN:
			var before: Array[String] = Progress.unlocked(_save)
			new_best = Progress.record_run(_save, island_id, run.score, run.suns())
			for id: String in Progress.unlocked(_save):
				if not before.has(id):
					opened = StringName(id)
		IslandDef.Mode.ENDLESS:
			new_best = Progress.record_endless(_save, run.island.season, run.score)
		IslandDef.Mode.DAILY:
			Progress.record_daily(_save, island_id, run.score)
	Progress.clear_run(_save)
	_backend.clear_rich_presence()
	_persist.call()


func _store_run() -> void:
	var list: Array[Dictionary] = []
	for action: RunAction in run.actions:
		list.append(action.to_dict())
	Progress.set_run(_save, island_id, run.seed_value, list, run.score)
	_persist.call()


func _presence() -> void:
	var where: String = String(island_id)
	match run.island.mode:
		IslandDef.Mode.ENDLESS:
			where = "endless island"
		IslandDef.Mode.DAILY:
			where = "daily island"
	_backend.set_rich_presence("status", "%s, %s week %d" % [where, _season_word(), run.week + 1])


func _season_word() -> String:
	return EndlessIslands.SEASON_WORDS[run.season()]

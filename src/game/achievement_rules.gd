class_name AchievementRules
extends RefCounted
## When the achievements of Achievements are earned. Pure: reads a run, the action just
## applied and the save, answers ids; IslandSession unlocks them on the platform. The save
## is the record, so progress() hands out again what a save already earned (a demo save
## carried into the full game, or achievements earned while Steam was not running).


## Achievements earned by the action just applied to the run (week_before: the week before
## it). Sun goals count on campaign islands only.
static func after_action(
	run: RunState, action: RunAction, week_before: int, save: Dictionary
) -> Array[String]:
	var earned: Array[String] = []
	var campaign: bool = run.island.mode == IslandDef.Mode.CAMPAIGN
	if action.type == RunAction.Type.PLACE:
		earned.append(Achievements.FIRST_LIGHT)
		earned.append_array(_placement(run))
	if run.week > week_before:
		earned.append(Achievements.FIRST_WEEK)
	if campaign and run.suns() >= 1:
		earned.append(Achievements.ONE_SUN)
	if campaign and run.suns() >= 3:
		earned.append(Achievements.THREE_SUNS)
	if not campaign and run.week + 1 >= Achievements.YEAR_WEEKS:
		earned.append(Achievements.WHOLE_YEAR)
	if run.phase == RunState.Phase.ENDED and run.island.mode == IslandDef.Mode.DAILY:
		earned.append(Achievements.DAILY)
	earned.append_array(progress(save))
	return earned


## Achievements the save's progress has earned: suns over the campaign and buildings placed.
static func progress(save: Dictionary) -> Array[String]:
	var earned: Array[String] = []
	var everything: bool = true
	var all_three: bool = true
	var season_done: Dictionary[Seasons.Season, bool] = {}
	for id: StringName in Islands.CAMPAIGN:
		var suns: int = Progress.suns(save, String(id))
		var season: Seasons.Season = Islands.by_id(id).season
		season_done[season] = season_done.get(season, true) and suns >= 1
		everything = everything and suns >= 1
		all_three = all_three and suns >= 3
		if suns >= 1:
			earned.append(Achievements.ONE_SUN)
		if suns >= 3:
			earned.append(Achievements.THREE_SUNS)
	for season: Seasons.Season in season_done:
		if season_done[season]:
			earned.append(Achievements.SEASONS[season])
	var last: StringName = Islands.CAMPAIGN[Islands.CAMPAIGN.size() - 1]
	if Progress.suns(save, String(last)) >= 1:
		earned.append(Achievements.YEAR_TURNED)
	if all_three:
		earned.append(Achievements.EVERY_SUN)
	if Progress.stat(save, "placements") >= Achievements.HUNDRED:
		earned.append(Achievements.HUNDRED_ROOFS)
	return _unique(earned)


## What the placement just committed earned: a big result, a mushroom shed in full shade
## under the summer sun, a lighthouse that counts four fishing huts.
static func _placement(run: RunState) -> Array[String]:
	var earned: Array[String] = []
	var result: PlacementPreview = run.last_preview
	if result != null and result.delta >= Achievements.BRIGHT_IDEA_POINTS:
		earned.append(Achievements.BRIGHT_IDEA)
	var placements: Array[Placement] = run.state.placements
	for index: int in placements.size():
		var kind: BuildingKind = placements[index].kind
		var points: int = run.state.points[index]
		if kind.id == Buildings.MUSHROOM_SHED and run.season() == Seasons.Season.SUMMER:
			if points >= kind.value:
				earned.append(Achievements.DEEP_SHADE)
		if kind.id == Buildings.LIGHTHOUSE:
			if points >= kind.value + kind.bonus * Achievements.HARBOUR_HUTS:
				earned.append(Achievements.HARBOUR_LIGHT)
	return _unique(earned)


static func _unique(ids: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for id: String in ids:
		if not result.has(id):
			result.append(id)
	return result

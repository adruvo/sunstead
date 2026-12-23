class_name RunState
extends RefCounted
## One run on one island over one season. apply() is the only way to change it; a run is
## fully described by its island, its seed and its action list.

enum Phase { PICK_PACK, PLACE, ENDED }
enum Ending { NONE, SEASON_DONE, HAND_EMPTY, NO_ROOM }

var island: IslandDef
var seed_value: int
var state: IslandState
var phase: Phase = Phase.PICK_PACK
var ending: Ending = Ending.NONE
var week: int = 0
var score: int = 0
## Indices into island.packs of the two packs on offer.
var offers: Vector2i = Vector2i.ZERO
## Building id -> count in the hand.
var hand: Dictionary[StringName, int] = {}
var actions: Array[RunAction] = []
## Result of the last placement, for the view (null after other actions).
var last_preview: PlacementPreview
var _deck: PackDeck
var _undo: IslandSnapshot
var _undo_score: int = 0
var _undo_building: StringName = &""
var _undo_phase: Phase = Phase.PLACE
var _undo_ending: Ending = Ending.NONE


func _init(island_def: IslandDef, run_seed: int) -> void:
	island = island_def
	seed_value = run_seed
	var terrain: IslandTerrain = IslandShape.build(island.recipe)
	state = IslandState.new(terrain, island.sun_for_week(0))
	_deck = PackDeck.new(island.packs, SimRng.new(run_seed))
	offers = _deck.draw(island.starter_packs)


static func replay(island_def: IslandDef, run_seed: int, saved: Array[RunAction]) -> RunState:
	var run: RunState = RunState.new(island_def, run_seed)
	for action: RunAction in saved:
		if not run.apply(action):
			push_error("Replay stopped: action %s does not apply" % str(action.to_dict()))
			break
	return run


## Score that ends this week, -1 in the last week.
func next_threshold() -> int:
	return island.threshold(week)


func is_last_week() -> bool:
	return island.is_last_week(week)


## The season of the current week (it turns during endless and daily runs).
func season() -> Seasons.Season:
	return island.season_of_week(week)


func previous_threshold() -> int:
	return 0 if week == 0 else island.threshold(week - 1)


func suns() -> int:
	return island.suns_for(score)


func hand_size() -> int:
	var total: int = 0
	for building: StringName in hand:
		total += hand[building]
	return total


## The first building of an order that is in the hand, &"" when the hand is empty.
func first_in_hand(order: Array[StringName]) -> StringName:
	for id: StringName in order:
		if count_in_hand(id) > 0:
			return id
	return &""


## How many place actions the log holds, undone ones included.
func place_count() -> int:
	var count: int = 0
	for action: RunAction in actions:
		if action.type == RunAction.Type.PLACE:
			count += 1
	return count


func count_in_hand(building: StringName) -> int:
	return hand.get(building, 0)


func offer(slot: int) -> PackDef:
	return island.packs[offers.x if slot == 0 else offers.y]


func can_undo() -> bool:
	return _undo != null


func preview(building: StringName, cell: Vector2i, rotation: int) -> PlacementPreview:
	var kind: BuildingKind = island.kind(building)
	if kind == null:
		return PlacementPreview.invalid(PlacementPreview.Reason.OUTSIDE)
	return state.preview(kind, cell, rotation)


## Applies an action. False (and nothing changes) when it is not allowed now.
func apply(action: RunAction) -> bool:
	var done: bool = false
	match action.type:
		RunAction.Type.PICK_PACK:
			done = _pick(action.choice)
		RunAction.Type.PLACE:
			done = _place(action.building, action.cell, action.rotation)
		RunAction.Type.UNDO:
			done = _undo_last()
	if done:
		actions.append(action)
	return done


func _pick(choice: int) -> bool:
	if phase != Phase.PICK_PACK or choice < 0 or choice > 1:
		return false
	var pack: PackDef = offer(choice)
	for building: StringName in pack.contents:
		hand[building] = count_in_hand(building) + pack.contents[building]
	phase = Phase.PLACE
	_undo = null
	last_preview = null
	_check_stuck()
	return true


func _place(building: StringName, cell: Vector2i, rotation: int) -> bool:
	if phase != Phase.PLACE or count_in_hand(building) <= 0:
		return false
	var result: PlacementPreview = preview(building, cell, rotation)
	if not result.valid:
		return false
	_undo = state.snapshot()
	_undo_score = score
	_undo_building = building
	_undo_phase = phase
	_undo_ending = ending
	state.commit(result)
	score += result.delta
	hand[building] = count_in_hand(building) - 1
	last_preview = result
	if not is_last_week() and score >= next_threshold():
		_advance_week()
	else:
		_check_stuck()
	return true


func _advance_week() -> void:
	_undo = null
	week += 1
	state.relight(island.sun_for_week(week))
	offers = _deck.draw(island.offer_pool(week))
	phase = Phase.PICK_PACK


func _check_stuck() -> void:
	if hand_size() == 0:
		_end(Ending.HAND_EMPTY)
		return
	for building: StringName in hand:
		if hand[building] > 0 and state.fits_anywhere(island.kind(building)):
			return
	_end(Ending.NO_ROOM)


## In the last week an empty hand is the natural end of the season.
func _end(why: Ending) -> void:
	phase = Phase.ENDED
	ending = Ending.SEASON_DONE if is_last_week() and why == Ending.HAND_EMPTY else why


func _undo_last() -> bool:
	if _undo == null:
		return false
	state.restore(_undo)
	score = _undo_score
	hand[_undo_building] = count_in_hand(_undo_building) + 1
	phase = _undo_phase
	ending = _undo_ending
	_undo = null
	last_preview = null
	return true

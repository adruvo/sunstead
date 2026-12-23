extends IsolatedSuite
## RunState, RunAction, PackDeck, PackDef, IslandDef and GreedyPlayer.


func _run(seed_value: int = 3) -> RunState:
	return RunState.new(AutumnIslands.emberhollow(), seed_value)


func test_a_run_starts_with_a_starter_pack_offer() -> void:
	for seed_value: int in range(1, 20):
		var run: RunState = _run(seed_value)
		assert_int(run.phase).is_equal(RunState.Phase.PICK_PACK)
		assert_int(run.offers.x).is_not_equal(run.offers.y)
		assert_bool(run.island.starter_packs.has(run.offers.x)).is_true()
		assert_bool(run.island.starter_packs.has(run.offers.y)).is_true()


func test_picking_a_pack_fills_the_hand() -> void:
	var run: RunState = _run()
	var pack: PackDef = run.offer(1)
	assert_bool(run.apply(RunAction.place(Buildings.COTTAGE, Vector2i(15, 15), 0))).is_false()
	assert_bool(run.apply(RunAction.pick(1))).is_true()
	assert_int(run.phase).is_equal(RunState.Phase.PLACE)
	assert_int(run.hand_size()).is_equal(pack.size())
	for building: StringName in pack.contents:
		assert_int(run.count_in_hand(building)).is_equal(pack.contents[building])
	assert_bool(run.apply(RunAction.pick(0))).is_false()
	assert_int(run.actions.size()).is_equal(1)


func test_placing_scores_and_undo_restores() -> void:
	var run: RunState = _run()
	run.apply(RunAction.pick(0))
	var player: GreedyPlayer = GreedyPlayer.new(4)
	var move: RunAction = player.best_move(run)
	assert_object(move).is_not_null()
	var hand_before: int = run.hand_size()
	var expected: int = run.preview(move.building, move.cell, move.rotation).delta
	assert_bool(run.apply(move)).is_true()
	assert_int(run.score).is_equal(expected)
	assert_int(run.hand_size()).is_equal(hand_before - 1)
	assert_object(run.last_preview).is_not_null()
	assert_bool(run.can_undo()).is_true()
	assert_bool(run.apply(RunAction.undo())).is_true()
	assert_int(run.score).is_equal(0)
	assert_int(run.hand_size()).is_equal(hand_before)
	assert_int(run.state.placements.size()).is_equal(0)
	assert_bool(run.apply(RunAction.undo())).is_false()


func test_thresholds_grow_and_the_last_week_has_none() -> void:
	var island: IslandDef = AutumnIslands.emberhollow()
	assert_int(island.threshold(0)).is_equal(island.first_threshold)
	assert_int(island.threshold(1)).is_equal(island.first_threshold + island.threshold_step)
	var last_gap: int = 0
	for week: int in range(1, island.weeks - 1):
		var gap: int = island.threshold(week) - island.threshold(week - 1)
		assert_int(gap).is_greater(last_gap)
		last_gap = gap
	assert_int(island.threshold(island.weeks - 1)).is_equal(-1)
	assert_int(island.suns_for(island.suns[0] - 1)).is_equal(0)
	assert_int(island.suns_for(island.suns[2])).is_equal(3)
	assert_float(island.sun_for_week(7).noon_elevation()).is_less(
		island.sun_for_week(0).noon_elevation() - 15.0
	)


func test_a_whole_run_reaches_new_weeks_and_ends_calmly() -> void:
	var run: RunState = _run(2)
	var player: GreedyPlayer = GreedyPlayer.new(26)
	player.tries_per_kind = 12
	player.play_out(run, 300)
	assert_int(run.phase).is_equal(RunState.Phase.ENDED)
	assert_int(run.week).is_greater(2)
	assert_int(run.ending).is_not_equal(RunState.Ending.NONE)
	assert_bool(run.apply(RunAction.pick(0))).is_false()


func test_replay_gives_the_same_run() -> void:
	var run: RunState = _run(9)
	var player: GreedyPlayer = GreedyPlayer.new(1)
	player.tries_per_kind = 8
	player.play_out(run, 14)
	run.apply(RunAction.undo())
	var saved: Array[RunAction] = []
	for action: RunAction in run.actions:
		var parsed: Variant = JSON.parse_string(JSON.stringify(action.to_dict()))
		assert_bool(parsed is Dictionary).is_true()
		var data: Dictionary = parsed
		saved.append(RunAction.from_dict(data))
	var again: RunState = RunState.replay(AutumnIslands.emberhollow(), 9, saved)
	assert_int(again.score).is_equal(run.score)
	assert_int(again.week).is_equal(run.week)
	assert_int(again.phase).is_equal(run.phase)
	assert_int(again.state.placements.size()).is_equal(run.state.placements.size())
	assert_array(Array(again.state.points)).is_equal(Array(run.state.points))


func test_run_actions_round_trip_and_reject_garbage() -> void:
	var place: RunAction = RunAction.place(Buildings.CHAPEL, Vector2i(3, 9), 2)
	var back: RunAction = RunAction.from_dict(place.to_dict())
	assert_int(back.type).is_equal(RunAction.Type.PLACE)
	assert_str(String(back.building)).is_equal("chapel")
	assert_vector(back.cell).is_equal(Vector2i(3, 9))
	assert_int(back.rotation).is_equal(2)
	assert_int(RunAction.from_dict(RunAction.pick(1).to_dict()).choice).is_equal(1)
	assert_int(RunAction.from_dict({"t": "undo"}).type).is_equal(RunAction.Type.UNDO)
	assert_int(RunAction.from_dict({"t": "pick", "i": 1.0}).choice).is_equal(1)
	assert_object(RunAction.from_dict({"t": "fly"})).is_null()
	assert_object(RunAction.from_dict({"t": "place", "k": 4})).is_null()
	assert_object(RunAction.from_dict({"t": 7})).is_null()


func test_pack_deck_varies_and_respects_allowed_packs() -> void:
	var packs: Array[PackDef] = AutumnIslands.emberhollow().packs
	var deck: PackDeck = PackDeck.new(packs, SimRng.new(11))
	var last: Vector2i = deck.draw()
	var seen: Dictionary[Vector2i, bool] = {}
	for _round: int in 40:
		var pair: Vector2i = deck.draw()
		assert_int(pair.x).is_less(pair.y)
		assert_bool(pair == last).is_false()
		seen[pair] = true
		last = pair
	assert_int(seen.size()).is_greater(5)
	var allowed: PackedInt32Array = PackedInt32Array([1, 4])
	assert_vector(deck.draw(allowed)).is_equal(Vector2i(1, 4))
	(
		assert_int(PackDef.new(&"x").with(Buildings.COTTAGE, 2).with(Buildings.CELLAR, 3).size())
		. is_equal(5)
	)


func test_first_in_hand_and_place_count_follow_the_log() -> void:
	var run: RunState = _run()
	assert_str(String(run.first_in_hand(Buildings.ORDER))).is_empty()
	run.apply(RunAction.pick(0))
	var first: StringName = run.first_in_hand(Buildings.ORDER)
	assert_int(run.count_in_hand(first)).is_greater(0)
	for id: StringName in Buildings.ORDER.slice(0, Buildings.ORDER.find(first)):
		assert_int(run.count_in_hand(id)).is_equal(0)
	var player: GreedyPlayer = GreedyPlayer.new(4)
	run.apply(player.best_move(run))
	assert_int(run.place_count()).is_equal(1)
	run.apply(RunAction.undo())
	assert_int(run.place_count()).is_equal(1)
	run.apply(player.best_move(run))
	assert_int(run.place_count()).is_equal(2)


func test_a_held_back_pack_waits_for_its_week() -> void:
	for island: IslandDef in [
		SpringIslands.bellrock(), SummerIslands.lark_fell(), AutumnIslands.cider_point()
	]:
		var larder: int = -1
		for index: int in island.packs.size():
			if island.packs[index].id == &"larder":
				larder = index
		assert_int(larder).is_not_equal(-1)
		assert_int(island.packs[larder].earliest_week).is_equal(2)
		for week: int in [0, 1]:
			assert_bool(island.offer_pool(week).has(larder)).is_false()
			assert_int(island.offer_pool(week).size()).is_equal(island.packs.size() - 1)
		assert_bool(island.offer_pool(2).has(larder)).is_true()
	var emberhollow: IslandDef = AutumnIslands.emberhollow()
	assert_int(emberhollow.offer_pool(0).size()).is_equal(emberhollow.packs.size())

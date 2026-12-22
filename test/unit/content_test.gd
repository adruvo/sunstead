extends GdUnitTestSuite
## Buildings and Islands: every row is valid, translated and reachable.


func test_every_building_row_is_valid() -> void:
	var kinds: Array[BuildingKind] = Buildings.all()
	assert_int(kinds.size()).is_equal(Buildings.ORDER.size())
	for index: int in kinds.size():
		var kind: BuildingKind = kinds[index]
		assert_str(String(kind.id)).is_equal(String(Buildings.ORDER[index]))
		assert_int(Buildings.index_of(kind.id)).is_equal(index)
		assert_object(Buildings.by_id(kind.id)).is_same(kind)
		assert_int(kind.boxes.size()).is_greater(0)
		for part: AABB in kind.boxes:
			assert_float(part.position.x).is_greater_equal(0.0)
			assert_float(part.position.z).is_greater_equal(0.0)
			assert_float(part.end.x).is_less_equal(float(kind.size.x))
			assert_float(part.end.z).is_less_equal(float(kind.size.y))
			assert_float(part.size.y).is_greater(0.0)
		if kind.is_landmark():
			assert_int(kind.probes.size()).is_equal(0)
			assert_int(kind.bonus).is_greater(0)
			assert_float(kind.height()).is_greater(2.5)
		else:
			assert_int(kind.probes.size()).is_greater(0)
			assert_float(kind.high).is_greater(kind.low)
			assert_float(kind.height()).is_less(1.4)
		assert_int(kind.value).is_greater(0)
		for key: String in [_name_key(kind.id), _wish_key(kind.id)]:
			assert_str(tr(key)).is_not_equal(key)
	assert_object(Buildings.by_id(&"nothing")).is_null()


func test_islands_reference_known_buildings_and_translated_packs() -> void:
	for id: StringName in Islands.ids():
		var island: IslandDef = Islands.by_id(id)
		assert_str(String(island.id)).is_equal(String(id))
		assert_str(tr("ISLAND_" + String(id).to_upper())).is_not_equal(
			"ISLAND_" + String(id).to_upper()
		)
		assert_int(island.packs.size()).is_greater(3)
		assert_int(island.starter_packs.size()).is_greater(1)
		for pack: PackDef in island.packs:
			var key: String = "PACK_" + String(pack.id).to_upper()
			assert_str(tr(key)).is_not_equal(key)
			for building: StringName in pack.contents:
				assert_object(island.kind(building)).is_not_null()
		assert_int(island.suns.size()).is_equal(3)
		assert_bool(island.suns[0] < island.suns[1] and island.suns[1] < island.suns[2]).is_true()
	assert_object(Islands.by_id(&"nowhere")).is_null()


static func _name_key(id: StringName) -> String:
	return "BUILDING_" + String(id).to_upper()


static func _wish_key(id: StringName) -> String:
	return "WISH_" + String(id).to_upper()

class_name Islands
extends RefCounted
## The hand-shaped campaign islands, in campaign order. Each is data: a shape recipe, a
## landmark, a season calendar, a pack table and sun goals (docs/gdd.md, "Campaign
## islands"). The islands themselves live in SpringIslands, SummerIslands, AutumnIslands
## and WinterIslands.

const FIRSTLIGHT_SKERRY: StringName = &"firstlight_skerry"
const WILLOW_HOLM: StringName = &"willow_holm"
const BELLROCK: StringName = &"bellrock"
const SALTMEADOW: StringName = &"saltmeadow"
const HIGHTIDE_ISLE: StringName = &"hightide_isle"
const LARK_FELL: StringName = &"lark_fell"
const EMBERHOLLOW: StringName = &"emberhollow"
const CIDER_POINT: StringName = &"cider_point"
const ROOKSTACK: StringName = &"rookstack"
const FROSTMERE: StringName = &"frostmere"
const LANTERN_KEY: StringName = &"lantern_key"
const LONGNIGHT: StringName = &"longnight"
## Campaign order: finishing one (one sun) opens the next.
const CAMPAIGN: Array[StringName] = [
	FIRSTLIGHT_SKERRY,
	WILLOW_HOLM,
	BELLROCK,
	SALTMEADOW,
	HIGHTIDE_ISLE,
	LARK_FELL,
	EMBERHOLLOW,
	CIDER_POINT,
	ROOKSTACK,
	FROSTMERE,
	LANTERN_KEY,
	LONGNIGHT,
]


## The island of an id: a campaign island, or a generated endless or daily island.
static func by_id(id: StringName) -> IslandDef:
	if EndlessIslands.is_generated(id):
		return EndlessIslands.make(id)
	match id:
		FIRSTLIGHT_SKERRY:
			return SpringIslands.firstlight_skerry()
		WILLOW_HOLM:
			return SpringIslands.willow_holm()
		BELLROCK:
			return SpringIslands.bellrock()
		SALTMEADOW:
			return SummerIslands.saltmeadow()
		HIGHTIDE_ISLE:
			return SummerIslands.hightide_isle()
		LARK_FELL:
			return SummerIslands.lark_fell()
		EMBERHOLLOW:
			return AutumnIslands.emberhollow()
		CIDER_POINT:
			return AutumnIslands.cider_point()
		ROOKSTACK:
			return AutumnIslands.rookstack()
		FROSTMERE:
			return WinterIslands.frostmere()
		LANTERN_KEY:
			return WinterIslands.lantern_key()
		LONGNIGHT:
			return WinterIslands.longnight()
	return null


## True when an id names an island, without building a generated one.
static func exists(id: StringName) -> bool:
	return CAMPAIGN.has(id) or not EndlessIslands.parse(id).is_empty()


static func ids() -> Array[StringName]:
	return CAMPAIGN.duplicate()


## True for the island whose first sun ends the campaign.
static func is_last(id: StringName) -> bool:
	return CAMPAIGN.back() == id


## The island after this one in the campaign, &"" for the last.
static func next_of(id: StringName) -> StringName:
	var at: int = CAMPAIGN.find(id)
	if at < 0 or at + 1 >= CAMPAIGN.size():
		return &""
	return CAMPAIGN[at + 1]


## The building kinds with these ids, in this order.
static func kinds_of(ids: Array[StringName]) -> Array[BuildingKind]:
	var result: Array[BuildingKind] = []
	for id: StringName in ids:
		result.append(Buildings.by_id(id))
	return result

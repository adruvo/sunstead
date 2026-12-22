class_name Seasons
extends RefCounted
## The four seasons: their names and how the island looks in each (docs/art-bible.md,
## "Seasons"). Only the view reads the look; the rules get the season's sun from the
## island's calendar.

## Winter joins with its islands (docs/plan.md, M4).
enum Season { SPRING, SUMMER, AUTUMN }

const KEYS: Dictionary[Season, String] = {
	Season.SPRING: "SEASON_SPRING",
	Season.SUMMER: "SEASON_SUMMER",
	Season.AUTUMN: "SEASON_AUTUMN",
}

## Ground: meadow colours, how much of the meadow is dry straw or russet, the litter
## under round trees (two colours) and how many wild flowers bloom.
## Trees: how far the crowns leave their baked autumn colours (0 keeps them), three crown
## colours picked per tree, and white-pink blossom on some crowns.
## Light: the sun and sky lean toward a tint by a share.
const LOOKS: Dictionary[Season, Dictionary] = {
	Season.SPRING:
	{
		"moss": Color("7a9a48"),
		"straw": Color("a7a454"),
		"lush": Color("4f7d35"),
		"dry": 0.35,
		"russet": 0.0,
		"litter_a": Color("f4e8ea"),
		"litter_b": Color("e9b3c2"),
		"flowers": 1.6,
		"crown_mix": 1.0,
		"crown_a": Color("8fb04a"),
		"crown_b": Color("a9c25a"),
		"crown_c": Color("7a9c40"),
		"blossom": 0.55,
		"sun_tint": Color("f4f6ff"),
		"sun_share": 0.35,
		"sky_tint": Color("8fc0ec"),
		"sky_share": 0.25,
	},
	Season.SUMMER:
	{
		"moss": Color("6d8c3c"),
		"straw": Color("b7a45a"),
		"lush": Color("446f2e"),
		"dry": 1.25,
		"russet": 0.15,
		"litter_a": Color("8d8a44"),
		"litter_b": Color("6f7a36"),
		"flowers": 1.2,
		"crown_mix": 1.0,
		"crown_a": Color("4f7a32"),
		"crown_b": Color("5d8a38"),
		"crown_c": Color("43692b"),
		"blossom": 0.0,
		"sun_tint": Color("fffbef"),
		"sun_share": 0.45,
		"sky_tint": Color("5aa2e6"),
		"sky_share": 0.2,
	},
	Season.AUTUMN:
	{
		"moss": Color("6f8b47"),
		"straw": Color("999447"),
		"lush": Color("4f7436"),
		"dry": 1.0,
		"russet": 0.45,
		"litter_a": Color("c8842e"),
		"litter_b": Color("a94a2a"),
		"flowers": 1.0,
		"crown_mix": 0.0,
		"crown_a": Color("d39a32"),
		"crown_b": Color("a94a2a"),
		"crown_c": Color("c8742e"),
		"blossom": 0.0,
		"sun_tint": Color("ffd99a"),
		"sun_share": 0.0,
		"sky_tint": Color("6e9bd0"),
		"sky_share": 0.0,
	},
}


static func look(season: Season) -> Dictionary:
	return LOOKS[season]


static func name_key(season: Season) -> String:
	return KEYS[season]

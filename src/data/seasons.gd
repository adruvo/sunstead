class_name Seasons
extends RefCounted
## The four seasons: their names and how the island looks in each (docs/art-bible.md,
## "Seasons"). Only the view reads the look; the rules get the season's sun from the
## island's calendar.

enum Season { SPRING, SUMMER, AUTUMN, WINTER }

const KEYS: Dictionary[Season, String] = {
	Season.SPRING: "SEASON_SPRING",
	Season.SUMMER: "SEASON_SUMMER",
	Season.AUTUMN: "SEASON_AUTUMN",
	Season.WINTER: "SEASON_WINTER",
}

## Ground: meadow colours, how much of the meadow is dry straw or russet, the litter
## under round trees (two colours), how many wild flowers bloom and how much grass stands
## up (in winter most of it is under the snow).
## Trees: how far the crowns leave their baked autumn colours (0 keeps them), three crown
## colours picked per tree, the great willow's crown (it follows every season, gold in
## autumn while the round trees keep their baked colours: its leaf clumps take the willow
## colour or the accent, amber in autumn, and willow_green of them stay summer green),
## and white-pink
## blossom on some crowns.
## Light: the sun and sky lean toward a tint by a share; shade takes a cool tint by a share
## (winter's long blue shadows); window_glow scales the lamps at dusk; lamps is how much
## the windows glow even by day (dark winter afternoons).
## Snow: how much of the ground and the up-facing surfaces of the models are under snow.
## Sound: how loud the birds, the crickets and the wind are against the other seasons.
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
		"grass": 1.0,
		"crown_mix": 1.0,
		"crown_a": Color("8fb04a"),
		"crown_b": Color("a9c25a"),
		"crown_c": Color("7a9c40"),
		"willow": Color("9bb054"),
		"willow_accent": Color("7f9a3e"),
		"willow_green": 0.0,
		"blossom": 0.55,
		"sun_tint": Color("f4f6ff"),
		"sun_share": 0.35,
		"sky_tint": Color("8fc0ec"),
		"sky_share": 0.25,
		"shade_tint": Color("6f86c8"),
		"shade_share": 0.0,
		"window_glow": 1.0,
		"lamps": 0.0,
		"snow": 0.0,
		"birds": 1.1,
		"crickets": 0.6,
		"wind": 0.9,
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
		"grass": 1.0,
		"crown_mix": 1.0,
		"crown_a": Color("4f7a32"),
		"crown_b": Color("5d8a38"),
		"crown_c": Color("43692b"),
		"willow": Color("7c9a42"),
		"willow_accent": Color("668636"),
		"willow_green": 0.0,
		"blossom": 0.0,
		"sun_tint": Color("fffbef"),
		"sun_share": 0.45,
		"sky_tint": Color("5aa2e6"),
		"sky_share": 0.2,
		"shade_tint": Color("6f86c8"),
		"shade_share": 0.0,
		"window_glow": 1.0,
		"lamps": 0.0,
		"snow": 0.0,
		"birds": 1.0,
		"crickets": 1.2,
		"wind": 0.8,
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
		"grass": 1.0,
		"crown_mix": 0.0,
		"crown_a": Color("d39a32"),
		"crown_b": Color("a94a2a"),
		"crown_c": Color("c8742e"),
		"willow": Color("c9a23e"),
		"willow_accent": Color("c4863a"),
		"willow_green": 0.14,
		"blossom": 0.0,
		"sun_tint": Color("ffd99a"),
		"sun_share": 0.0,
		"sky_tint": Color("6e9bd0"),
		"sky_share": 0.0,
		"shade_tint": Color("6f86c8"),
		"shade_share": 0.0,
		"window_glow": 1.0,
		"lamps": 0.0,
		"snow": 0.0,
		"birds": 0.8,
		"crickets": 1.0,
		"wind": 1.0,
	},
	Season.WINTER:
	{
		"moss": Color("8a8f6a"),
		"straw": Color("b5a27a"),
		"lush": Color("6c7458"),
		"dry": 1.4,
		"russet": 0.3,
		"litter_a": Color("8a6a4c"),
		"litter_b": Color("6e5644"),
		"flowers": 0.0,
		"grass": 0.3,
		"crown_mix": 1.0,
		"crown_a": Color("8c7562"),
		"crown_b": Color("9b8670"),
		"crown_c": Color("76665a"),
		"willow": Color("9b8a5a"),
		"willow_accent": Color("7e6a44"),
		"willow_green": 0.0,
		"blossom": 0.0,
		"sun_tint": Color("fff1dc"),
		"sun_share": 0.8,
		"sky_tint": Color("a6c6ee"),
		"sky_share": 0.8,
		"shade_tint": Color("4f72d0"),
		"shade_share": 0.7,
		"window_glow": 1.6,
		"lamps": 0.3,
		"snow": 1.0,
		"birds": 0.25,
		"crickets": 0.0,
		"wind": 1.35,
	},
}


static func look(season: Season) -> Dictionary:
	return LOOKS[season]


static func name_key(season: Season) -> String:
	return KEYS[season]

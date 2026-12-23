class_name RichPresence
extends RefCounted
## What friends see next to the player's name in Steam. Steam shows the localized token
## named by steam_display; its text (ci/steam/rich_presence.vdf, made by
## tools/steam_files.py from locale/strings.csv) fills in the other keys, so the line is in
## the friend's own language: "Building Emberhollow, autumn, week 3".

const DISPLAY: String = "steam_display"
const MENU: String = "#Status_Menu"
const CAMPAIGN: String = "#Status_Campaign"
const ENDLESS: String = "#Status_Endless"
const DAILY: String = "#Status_Daily"
const TOKENS: Array[String] = [MENU, CAMPAIGN, ENDLESS, DAILY]


static func menu() -> Dictionary[String, String]:
	return {DISPLAY: MENU}


## island: the island id of a campaign island (its token is #Island_<id>), season: the
## season word (#Season_<word>), week counted from 1.
static func for_run(
	mode: IslandDef.Mode, island: StringName, season: Seasons.Season, week: int
) -> Dictionary[String, String]:
	var display: String = CAMPAIGN
	match mode:
		IslandDef.Mode.ENDLESS:
			display = ENDLESS
		IslandDef.Mode.DAILY:
			display = DAILY
	var keys: Dictionary[String, String] = {
		DISPLAY: display, "season": EndlessIslands.SEASON_WORDS[season], "week": "%d" % week
	}
	if mode == IslandDef.Mode.CAMPAIGN:
		keys["island"] = String(island)
	return keys

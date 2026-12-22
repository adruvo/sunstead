class_name GameConfig
extends RefCounted
## Ids that belong to the outside world: Steam, achievements, languages.

## Used for file names and logs. Lower snake case.
const GAME_ID: String = "sunstead"

## Steam app id of the full game. 480 is Valve's public test app (Spacewar) until the own
## app exists.
const STEAM_APP_ID: int = 480

## Steam DLC app ids by the id used in game code. No DLC is planned.
const DLC_APP_IDS: Dictionary[String, int] = {}

## Achievement and stat api names exactly as created in Steamworks.
const ACHIEVEMENT_FIRST_LIGHT: String = "ACH_FIRST_LIGHT"
const ACHIEVEMENT_FIRST_WEEK: String = "ACH_FIRST_WEEK"
const ACHIEVEMENT_ONE_SUN: String = "ACH_ONE_SUN"
const ACHIEVEMENT_THREE_SUNS: String = "ACH_THREE_SUNS"
const STAT_PLACEMENTS: String = "stat_placements"
const STAT_DAYS_WATCHED: String = "stat_days_watched"

const SUPPORTED_LOCALES: PackedStringArray = ["en", "sk"]

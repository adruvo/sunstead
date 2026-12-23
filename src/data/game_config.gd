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

## Stat api names exactly as created in Steamworks (achievements: Achievements).
const STAT_PLACEMENTS: String = "stat_placements"
const STAT_DAYS_WATCHED: String = "stat_days_watched"

const SUPPORTED_LOCALES: PackedStringArray = ["en", "sk"]

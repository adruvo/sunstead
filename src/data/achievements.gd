class_name Achievements
extends RefCounted
## The sixteen Steam achievements (docs/gdd.md, "Steam"). The ids are the api names created
## in Steamworks; their names and descriptions for the Steamworks page are in
## docs/steam-integration.md. AchievementRules decides when each is earned.

const FIRST_LIGHT: String = "ACH_FIRST_LIGHT"
const FIRST_WEEK: String = "ACH_FIRST_WEEK"
const ONE_SUN: String = "ACH_ONE_SUN"
const THREE_SUNS: String = "ACH_THREE_SUNS"
const SPRING: String = "ACH_SPRING"
const SUMMER: String = "ACH_SUMMER"
const AUTUMN: String = "ACH_AUTUMN"
const WINTER: String = "ACH_WINTER"
const YEAR_TURNED: String = "ACH_YEAR_TURNED"
const EVERY_SUN: String = "ACH_EVERY_SUN"
const BRIGHT_IDEA: String = "ACH_BRIGHT_IDEA"
const DEEP_SHADE: String = "ACH_DEEP_SHADE"
const HARBOUR_LIGHT: String = "ACH_HARBOUR_LIGHT"
const HUNDRED_ROOFS: String = "ACH_HUNDRED_ROOFS"
const DAILY: String = "ACH_DAILY"
const WHOLE_YEAR: String = "ACH_WHOLE_YEAR"

const ALL: Array[String] = [
	FIRST_LIGHT,
	FIRST_WEEK,
	ONE_SUN,
	THREE_SUNS,
	SPRING,
	SUMMER,
	AUTUMN,
	WINTER,
	YEAR_TURNED,
	EVERY_SUN,
	BRIGHT_IDEA,
	DEEP_SHADE,
	HARBOUR_LIGHT,
	HUNDRED_ROOFS,
	DAILY,
	WHOLE_YEAR,
]
## The achievement for one sun on every campaign island of a season.
const SEASONS: Dictionary[Seasons.Season, String] = {
	Seasons.Season.SPRING: SPRING,
	Seasons.Season.SUMMER: SUMMER,
	Seasons.Season.AUTUMN: AUTUMN,
	Seasons.Season.WINTER: WINTER,
}
## Thresholds of the counted achievements.
const BRIGHT_IDEA_POINTS: int = 20
const HARBOUR_HUTS: int = 4
const HUNDRED: int = 100
## Weeks of an endless run that see every season once and the first come back.
const YEAR_WEEKS: int = 13

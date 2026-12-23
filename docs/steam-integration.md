# Steam integration

The game talks to Steam through the GodotSteam GDExtension. This page says what is in the
repository, what was checked against a running Steam client and what could not be checked.

## What is used

| Piece | Version | Where |
| --- | --- | --- |
| GodotSteam GDExtension | 4.24 (Steamworks SDK 1.65, Godot 4.4 or newer) | `addons/godotsteam/` |
| Steam singleton | class `Steam` | used only by `src/platform/steam_backend.gd` |

Game code never sees any of it. It asks `Platform.backend` (`PlatformBackend`).

## Binaries are fetched, not committed

`addons/godotsteam/` in git holds only `godotsteam.gdextension` (trimmed to Windows x86_64
and Linux x86_64) and GodotSteam's MIT `license.md`. The libraries are ignored by git and
downloaded by a script:

```
tools\fetch_godotsteam.cmd        Windows (also called by export.cmd and steam_check.cmd)
sh tools/fetch_godotsteam.sh      Linux, used by CI
```

Both download the release archive `godotsteam-4.24-gdextension-plugin-4.4.zip` from
https://codeberg.org/godotsteam/godotsteam/releases, compare its SHA-256 with the pinned
value and copy `win64/` and `linux64/` into `addons/godotsteam/`.

Why: GodotSteam itself is MIT and may be committed. But `steam_api64.dll` and
`libsteam_api.so` are Valve's. The Steamworks SDK Access Agreement (section 1.1 b) allows a
licensee to "reproduce and distribute" the SDK redistributables "along with the Licensee
Software in object code form". A public source repository is not a game build, so that
permission does not clearly cover it. GodotSteam does the same: its source repository holds
no Steam libraries, they ship only inside the release archives. Shipping the two files
inside an exported game is exactly what the agreement allows, and the export does that.

To update GodotSteam: change the version and checksum in both fetch scripts, run
`tools\fetch_godotsteam.cmd --force`, run `tools\steam_check.cmd`, and check the method
list at the end of this page against the new release.

A clone without the binaries still runs: Godot prints three "GDExtension dynamic library
not found" errors at start and the game uses `NullBackend`.

## How the backend is chosen

`PlatformFactory.create()` returns `SteamBackend` only when all of this holds, else
`NullBackend`:

1. the extension is loaded (class and singleton `Steam` exist);
2. the game was not started with `--no-steam` (before or after `--`) and the environment
   variable `NO_STEAM` is not `1`;
3. `Steam.steamInitEx(app_id, false)` answers status 0. With Steam not running the status
   is 2 and the log says `Steam not used: ...`.

The app id is `GameConfig.STEAM_APP_ID`. GodotSteam puts it into the process environment
itself, so no `steam_appid.txt` is needed for development runs (the file stays in
`.gitignore`; never ship one). When Steam starts the game, Steam has already set
`SteamAppId`; the backend then passes 0 so the id Steam chose is kept. That is what makes
the demo, which is a separate Steam app, work from the same code.

All `tools\*.cmd` scripts set `NO_STEAM=1` (in `tools\_godot.cmd`), so tests, screenshots
and benchmarks never touch a real Steam account. Only `tools\steam_check.cmd` turns Steam on.
A normal editor or exported run with Steam open does use Steam: with app id 480 friends see
"Spacewar" while the game runs.

## What was verified against the real Steam client

`tools\steam_check.cmd` runs the game's own `Platform` autoload headless against the running
client with app 480 (Spacewar). Result on 2026-12-12, GodotSteam 4.24, Godot 4.7.2,
Windows, for the calls this game keeps (the shared template also has lobbies, leaderboards and
an item store; the item store and lobbies were removed here, leaderboards came back in M5
for the daily island):

| Step | Calls proven |
| --- | --- |
| init | `steamInitEx(480, false)` status 0, no `steam_appid.txt` |
| identity | `getSteamID`, `getPersonaName` give values (never printed) |
| stats | `getStatInt` / `setStatInt` on `NumGames`, `getStatFloat` / `setStatFloat` on `FeetTraveled`, `storeStats`. The first run raised both and a new process read the stored values back, so write, store and reload work without any `requestCurrentStats` |
| achievement | `setAchievement`, `getAchievement`, `clearAchievement` on `ACH_WIN_ONE_GAME` (cleared again, not stored) |
| DLC | `isDLCInstalled` answers false for an id the account does not own |
| rich presence | `setRichPresence` true, `clearRichPresence`; since M6 (2026-12-23) with the game's own keys (`steam_display` = `#Status_Campaign`, `island`, `season`, `week`); app 480 has no tokens, so how the text reads in the friends list needs the own app |
| leaderboards (2026-12-23) | `findOrCreateLeaderboard("sunstead_check", 2, 1)` made the board, `uploadLeaderboardScore(1, true, [], handle)` answered success with global rank 1, `downloadLeaderboardEntries` answered the top (1 to 10, global), around the user (-2 to 2) and friends (1 to 100), each with the player's own row; names through `getFriendPersonaName` |
| shutdown | `storeStats`, `steamShutdown` |

Also run by hand: the Windows export and the demo export start with Steam
(`Platform: steam`), with `--no-steam` and with `NO_STEAM=1` (`Platform: null`), and with
`SteamAppId` preset as Steam does.

The leaderboard steps leave a score of 1 on the test board `sunstead_check` of app 480
(keep best: a later run does not change it). The real daily boards (`daily_<yyyymmdd>`)
were not created on app 480 by the check; the game creates them the same way.

Side effect of the first check run, to be honest about it: the Spacewar stats are increment
only, so `NumGames` went from 0 to 1 and `FeetTraveled` from 0 to 1.5 on the account that
ran it and Steam refused to set them back. The check now writes the current value back by
default; `tools\steam_check.cmd --write-stats` raises them on purpose.

## Steamworks setup files (M6)

Made by `python tools/steam_files.py` from `locale/strings.csv` (lint checks they are up to
date):

- `ci/steam/rich_presence.vdf`: upload in Steamworks > Community > Rich Presence. Tokens
  `#Status_Menu`, `#Status_Campaign`, `#Status_Endless`, `#Status_Daily`, `#Island_<id>`
  for the twelve islands and `#Season_<word>`, English and Slovak. The status texts nest
  tokens: "Building {#Island_%island%}, {#Season_%season%}, week %week%".
- `ci/steam/game_actions.vdf`: the Steam Input in-game actions file
  (`game_actions_<appid>.vdf`), two action sets (Menu, Island), every pad action with an
  English and Slovak name. The game reads the pad through Godot's own input (no Steam
  Input API calls), so Steam uses the gamepad template; the file names the actions for a
  bundled configuration the owner makes in the Steam Input configurator.

Achievements to create in Steamworks > Stats & Achievements (api name, English, Slovak):

| Api name | Name | Description | SK name | SK description |
| --- | --- | --- | --- | --- |
| ACH_FIRST_LIGHT | First light | Place your first building. | Prvé svetlo | Postav prvú budovu. |
| ACH_FIRST_WEEK | A week of work | Reach a new week on any island. | Týždeň práce | Dosiahni nový týždeň na ľubovoľnom ostrove. |
| ACH_ONE_SUN | One sun | Earn a sun on a campaign island. | Jedno slnko | Získaj slnko na ostrove kampane. |
| ACH_THREE_SUNS | Three suns | Earn all three suns on a campaign island. | Tri slnká | Získaj všetky tri slnká na ostrove kampane. |
| ACH_SPRING | Spring | Earn a sun on every spring island. | Jar | Získaj slnko na každom jarnom ostrove. |
| ACH_SUMMER | Summer | Earn a sun on every summer island. | Leto | Získaj slnko na každom letnom ostrove. |
| ACH_AUTUMN | Autumn | Earn a sun on every autumn island. | Jeseň | Získaj slnko na každom jesennom ostrove. |
| ACH_WINTER | Winter | Earn a sun on every winter island. | Zima | Získaj slnko na každom zimnom ostrove. |
| ACH_YEAR_TURNED | The year turns | Earn a sun on Longnight. | Rok sa obrátil | Získaj slnko na ostrove Dlhá noc. |
| ACH_EVERY_SUN | Every sun | Earn three suns on all twelve islands. | Všetky slnká | Získaj tri slnká na všetkých dvanástich ostrovoch. |
| ACH_BRIGHT_IDEA | Bright idea | Place a building worth 20 points or more at once. | Jasný nápad | Postav stavbu, ktorá naraz prinesie 20 bodov alebo viac. |
| ACH_DEEP_SHADE | Deep shade | Keep a mushroom shed at full points under the summer sun. | Hlboký tieň | Udrž hubáreň na plných bodoch pod letným slnkom. |
| ACH_HARBOUR_LIGHT | Harbour light | Build a lighthouse that counts four fishing huts. | Prístavné svetlo | Postav maják, ktorý počíta štyri rybárske chatrče. |
| ACH_HUNDRED_ROOFS | A hundred roofs | Place 100 buildings. | Sto striech | Postav 100 budov. |
| ACH_DAILY | Today's island | Finish a try on the daily island. | Dnešný ostrov | Dokonči pokus na ostrove dňa. |
| ACH_WHOLE_YEAR | A whole year | Reach week 13 of an endless or daily run. | Celý rok | Dosiahni 13. týždeň v nekonečnej hre alebo na ostrove dňa. |

On app 480 only Valve's `ACH_WIN_ONE_GAME` exists, so the game's own api names were not
unlocked against Steam; the calls are the same ones proven above.

## What could not be verified on app 480

| Not verified | Why | How to verify later |
| --- | --- | --- |
| `activateGameOverlayToStore` | The overlay exists only when Steam starts the game; in development runs the store page opens in the browser | Start the game from Steam |
| DLC owned = true, demo app id from Steam | Needs own app ids | Own app |

Everything in this table is implemented from the GodotSteam 4.24 source and class
reflection (argument order, types, signal signatures) and covered by unit tests against
`FakeSteam`, which mirrors those signatures. It is not proven against Steam.

## GodotSteam calls the adapter makes

For checking against a new GodotSteam release:

`steamInitEx(app_id, embed_callbacks) -> {status, verbal}`, `steamShutdown`, `run_callbacks`,
`getSteamID`, `getPersonaName`, `setAchievement(name)`,
`getAchievement(name) -> {ret, achieved}`, `clearAchievement(name)`, `setStatInt`, `getStatInt`,
`setStatFloat`, `getStatFloat`, `storeStats`, `isDLCInstalled(dlc_id)`, `isOverlayEnabled`,
`activateGameOverlayToStore(app_id, flag)`, `setRichPresence(key, value)`, `clearRichPresence`,
`findOrCreateLeaderboard(name, sort, display)` -> signal `leaderboard_find_result(handle,
found)`, `uploadLeaderboardScore(score, keep_best, details, handle)` -> signal
`leaderboard_score_uploaded(success, handle, {global_rank_new, ...})`,
`downloadLeaderboardEntries(start, end, type, handle)` -> signal
`leaderboard_scores_downloaded(message, handle, entries)`, property
`leaderboard_details_max`, `getFriendPersonaName(steam_id)`.

There is no `requestCurrentStats` since SDK 1.61; stats are ready after init. `steamShutdown`
is called on exit.

# Release

How Sunstead is sold and what in that process needs the owner's accounts. Nothing has been run
against an own Steamworks app yet; the adapter is checked with Valve's test app 480.

## Model

Premium game on Steam (Windows, Linux, Steam Deck), target price 9.99 USD (decision.md,
marketing.md). A free demo as a separate Steam app: three islands (gdd.md, "Demo
content"). No in-game purchases. DLC is possible, none is planned.

## Builds

```
tools\export.cmd          build\windows, build\linux          full game
tools\export.cmd demo     build\windows-demo, build\linux-demo  feature tag "demo"
```

The demo is the same project exported with `custom_features="demo"`. `is_demo()` is then
true, `is_full_game()` false and no DLC is owned. Limit content in game code by asking
`is_full_game()`; do not ship content the demo must not reveal (exclude it with the
preset's exclude filter).

Export templates for 4.7.2 must be installed (Editor > Manage Export Templates, or the
official `.tpz` from the Godot GitHub release). CI installs them itself.

## Steam

### Needs the owner

- Steamworks partner account, the app fee per game, tax and bank data.
- Creating the app, the demo app and DLC apps (each gets an app id) and their depots.
- Store pages, capsule art, age rating survey, review by Valve (allow days to weeks).
- A build machine login for SteamCMD (Steam Guard code on first login).

### GodotSteam

The GodotSteam 4.24 GDExtension is set up in `addons/godotsteam/`. Its binaries are not in
git (they contain Valve's Steamworks redistributables); `tools\fetch_godotsteam.cmd`
downloads the pinned release, and `tools\export.cmd` and CI call it. See
`docs/steam-integration.md` for the license reasoning, the verified calls and the update
steps.

To make a Steam build:

1. `tools\fetch_godotsteam.cmd` (once per clone).
2. Set `GameConfig.STEAM_APP_ID`. No `steam_appid.txt` is needed: the adapter passes the id
   to `steamInitEx`, and keeps the id Steam itself set when Steam starts the game.
3. Start the game with Steam running. The log line must say `Platform: steam`.
4. `tools\steam_check.cmd` must end with 0 failed (adjust the names at the top of
   `tools\steam_check.gd` to the game's stats, achievement first).
5. `tools\export.cmd` puts the GodotSteam library and `steam_api64.dll` /
   `libsteam_api.so` next to the executable. They must be in the depot.

If the extension is missing, Steam is not running, or the game is started with
`--no-steam` (or `NO_STEAM=1`), the game uses `NullBackend` and still works.

A demo is its own Steam app. Started from Steam it gets its app id from Steam, so the same
code serves the full game and the demo.

### Store page and rich presence

- `Platform.backend.open_store_page()` opens the game's store page in the overlay, or in
  the browser when there is no overlay. Use it for the demo's "get the full game" button
  with the full game's app id.
- Rich presence: upload `ci/steam/rich_presence.vdf` in Steamworks > Community > Rich
  Presence (the game sets `steam_display` and the keys it names, docs/steam-integration.md).

### Store art

`tools\capsules.cmd` renders every asset from the game (about a minute, a real window)
into `out/store/`; the reviewed copies are kept in `store/`. Sizes (Steamworks > Store
Assets and Library Assets): header 920x430, small 462x174, main 1232x706, vertical
748x896, page background 1438x810, library capsule 600x900, library header 920x430,
library hero 3840x1240 (no text, the logo goes on top), library logo 1280x720 (transparent
PNG), screenshots 1920x1080 (at least five). Only the title is written on the capsules,
as Valve's rules ask.

Composition (M7, studied against the real capsules of Townscaper, ISLANDERS, Dorfromantik,
Tiny Glade and Timberborn): one focal point, the great willow of Willow Holm with a village
in autumn gold at a bright mid-afternoon hour (heading with the open sea beside it); the
camera is slid in its own plane so the willow lands at a set share of the frame
(`_aim`); the logo lockup (`tools/capsule_title.gd`: gold sun mark over the serif title in
warm white with a soft dark glow and outline, on a faint pool of deep sea colour) sits on
the calm sea, never on roofs. Wide capsules: island left, logo right; tall capsules: logo
over the sea at the top; the small capsule puts the mark beside a larger title, and
`small_check_120x45.png` shows it at the 120 px of the search list, where the title still
reads.

### Demo

- Create the demo as its own app in Steamworks ("Associated Packages & DLC" > add demo).
- Upload the `demo` export with `ci/steam/app_build_demo.vdf`.
- The demo save carries over: both builds use the same user folder and file name. Set the same
  Auto-Cloud root for both apps.
- Tested (2026-12-23): `tools\export.cmd demo` builds `build\windows-demo\SunsteadDemo.exe`
  and the Linux demo; the Windows demo starts with `NO_STEAM=1` and reports
  `Platform: null, demo: true` with no errors. The island order, the closed islands, the
  "Get the full game" button and the carried save are unit tested
  (`achievements_test.gd`, `island_select_test.gd`).
- Tested (M7, 2026-12-23, version 0.9.0): both full and demo exports built; the Windows
  builds started windowed at 1280x800 with `NO_STEAM=1` and were driven by key messages
  sent to their window (no tools are in an export). The demo reports `demo: true`; its map
  shows Firstlight Skerry open, the other eleven islands locked, and a full-game island
  says "This island waits in the full game" with Set sail disabled. The full build was
  walked from the menu through the map, a pack choice and the first preview, the endless
  screen and the settings, in Slovak (the system language). The Linux builds were built,
  not started (no Linux machine here; the Deck check is an owner gate).

### DLC

- Create each DLC in Steamworks; it gets an app id. Add it to `GameConfig.DLC_APP_IDS`.
- Ownership is asked with `isDLCInstalled` through `owns_dlc(id)`.
- DLC content ships in the base depot (unlock only) or in a DLC depot (extra `.pck` loaded
  with `ProjectSettings.load_resource_pack`). Loading a pack is not built.

### Achievements and stats

- Define them in Steamworks > Stats & Achievements with the same API names as the constants
  in `GameConfig`, then publish the Steamworks changes (they are not live before that).
- Code: `Platform.backend.unlock_achievement(id)`, `set_stat_int`, `add_stat_int`,
  `set_stat_float`, then `store_stats()` at checkpoints (end of run), not every frame.
- Stats are loaded by the Steam client before the game starts; nothing has to be requested.
- A stat marked "increment only" in Steamworks refuses a lower value: `set_stat_*` then
  returns false. An int stat cannot be written as float and the other way round.

### Leaderboards

- One board per UTC day, `daily_<yyyymmdd>`, made by the game with
  `findOrCreateLeaderboard` (descending, numeric) the first time anyone sends a score; no
  Steamworks setup is needed for them. They are not trusted writes: a cheated score can be
  sent. If that matters after release, set the boards to "trusted" in Steamworks, which
  then needs a Web API publisher key and a server, so it stays as it is for 1.0.
- Code: `DailyBoard` sends the counted try and asks for the views; `NullBackend` keeps
  local boards in `user://platform_local.json` for builds without Steam.
- Checked on app 480 with `tools\steam_check.cmd` (docs/steam-integration.md).

### Cloud saves

Steam Auto-Cloud, no code: Steamworks > Cloud > enable, set quota, add a root for
Windows (`WinAppDataRoaming`, sub directory = `custom_user_dir_name`, pattern `save.json`)
and Linux (`LinuxXdgDataHome`, sub directory `godot/app_userdata/<name>` unless a custom
user dir is set; check the real path with a Linux build first). Sync `save.json` only, not
settings (they are per machine) and not `.bak` files.

### SteamPipe upload

```
tools\export.cmd
tools\export.cmd demo
steamcmd +login <build_account> +run_app_build <full path>\ci\steam\app_build.vdf +quit
steamcmd +login <build_account> +run_app_build <full path>\ci\steam\app_build_demo.vdf +quit
```

Replace the placeholder ids in `ci/steam/*.vdf` first. `SetLive` is empty on purpose: the
build is uploaded, then set live on a beta branch by hand, tested from the Steam client,
and only then moved to `default`. Automating the upload in CI needs the build account's
credentials as repository secrets (`config.vdf` / TOTP); not set up.

### Steam Deck

Test at 1280x800 with a gamepad only (`tools\autoplay.cmd 1280x800` for layout, a real
Deck for input). The Linux export is what Deck runs natively.

Deck Verified checklist (Valve, partner.steamgames.com/doc/steamdeck/compat and
/doc/steamdeck/recommendations), checked without a device on 2026-12-23:

| Item | State | How it is checked |
| --- | --- | --- |
| Input: all content playable with the Deck's controls, default configuration | Yes, without the device | Every action has a pad binding (gdd.md controls); the autoplay plays the whole loop with pad events; the action manifest names them (`ci/steam/game_actions.vdf`) |
| Input: glyphs match the Deck's controls, no keyboard or mouse glyphs while the pad is used | Yes, without the device | `InputHints` switches to pad glyphs on the first pad event (`input_hints_test.gd`); the Deck's own button names come from Steam Input on the device: owner gate |
| Input: no need to change settings for the controller to work | Yes | The pad works from the first start; nothing in Settings enables it |
| Input: on-screen keyboard for text entry | Not needed | The game has no text entry (no LineEdit or TextEdit in src) |
| Display: default resolution 1280x800 or 1280x720 | Yes | `canvas_items` stretch with `expand` fills 1280x800; the autoplay runs at 1280x800 |
| Display: smallest text at least 9 px at 1280x800 | Yes | Smallest font is 24 px on the 1920x1080 base, 16 px at 1280x800 (12.8 px at the smallest UI scale), `theme_and_locale_test.gd` |
| Seamlessness: no launcher, no unsupported compatibility warnings | Yes | The game starts in its own menu, no launcher |
| Seamlessness: suspend and resume | Yes, without the device | The run is saved after every action (`Save.save_game` in `IslandSession`) and the game pauses when the window loses focus; nothing is lost by a suspend. Not tried on a Deck: owner gate |
| Performance: default settings playable | Measured on desktop only | Deck preset at 1280x800 (testing.md), not on the device: owner gate |
| System support: Steam Cloud, graphics settings per device | Yes | Auto-Cloud syncs `save.json` only; settings stay on the machine (`DECK` preset by default when `SteamDeck=1`) |

Owner gate (needs the device): play on a Steam Deck with the Linux build, measure the
frame time on the Deck preset, check glyphs and suspend, then send the build to Valve's
Deck review.

## Before every release

- `tools\lint.cmd`, `tools\run_tests.cmd --headless`, `tools\coverage_report.cmd` green.
- `tools\screenshots.cmd` reviewed at all three sizes.
- Save from the previous public version loads (add it as a fixture).
- Version bumped in `project.godot` and in both Windows presets of `export_presets.cfg`
  (`file_version`, `product_version`; `app_icon_test.gd` compares them).
- `python tools/check_exe.py build/windows/Sunstead.exe` takes the icon, name and version out
  of the exe and compares them with ours. CI does it for the full game and the demo.
- Exported build started once by hand on each platform, with `tools\run_build.cmd` so the
  run does not write into the real user folder (testing.md, "User folders"). CI runs the
  Linux build and demo with `-- --smoke` on every push.

## AI disclosure for the Steam content survey

Steam asks for generated content that ships with the game. All of it was made with the help of
an AI model that wrote code and text; no image, sound or voice model was used:

| Content | How it is made |
| --- | --- |
| Models (buildings, trees, rocks) | Blender scripts in `art/blender/` |
| Textures | numpy script `art/textures/build_textures.py` |
| Sounds and music | numpy script `art/audio/build_audio.py`, no samples |
| Texts, English and Slovak | written with an AI model, `locale/*.csv` |
| Code and shaders | written with an AI model |

Nothing is generated while the game runs.

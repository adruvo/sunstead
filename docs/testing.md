# Testing

| Layer | Command | What it proves |
|---|---|---|
| Lint and type check | `tools\lint.cmd` | Format, style, every script compiles with unsafe code as errors, sim layer rules |
| Unit tests | `tools\run_tests.cmd --headless res://test/unit` | Sun path, heightfield, shadows, scoring, packs, run rules, save, settings, platform |
| Integration tests | `tools\run_tests.cmd --headless res://test/integration` | Golden replay, save round trip of a run, island scene flow with input events |
| Coverage report | `tools\coverage_report.cmd` | Every non-view class is named in a test |
| End to end | `tools\autoplay.cmd [WxH]` | The real game through real input: menu -> island -> pack -> place -> time-lapse -> pause -> save -> quit -> continue -> end; screenshots |
| Bot | `tools\bot.cmd` | The island can be won (suns reached) and how long a run is |
| Bench | `tools\bench.cmd` | Frame times and sim times against the budgets in architecture.md |
| Smoke run of the builds | `Sunstead.x86_64 --headless -- --smoke` (CI job "Linux build smoke run") | The exported Linux build and demo open an island headless and rendered (Vulkan on a virtual display) and quit with exit code 0 |
| Look review | `tools\review.cmd <label> [WxH]` | The showcase island from fixed views (overview, evening, preview on grass and sand, close-ups) into `out/review/<label>/`, for before and after comparisons |

## What the unit tests cover

- `SunPath`: noon elevation equals `90 - lat + decl`, sunrise azimuth east of north for
  positive declination, samples ordered by time, rounding to 1/65536.
- `Heightfield` and `IslandShape`: same recipe gives the same heights (hash), land and slope
  tests, a ray towards a hill is blocked and away from it is not.
- `ShadowSolver`: slab test edge cases (ray along a face, inside a box, behind the sun).
- `Scorer`: every rule at the edges of its curve; landmarks count only what they should.
- `IslandState`: incremental preview equals a full re-evaluation for random placements;
  undo restores exactly; occupancy and footprint rules.
- `RunState`: thresholds, week turns, pack offers from the seed, end conditions, replay
  gives the same state as live play.
- Content: every building row is valid, every key translated in EN and SK, model bounds fit
  the scoring boxes, every material name in the model files is known and every loaded model
  is baked to one surface with the model material.
- View maths (`village_test.gd`, `world_test.gd`): footpaths join near buildings only, stay
  on land and end at the doorsteps; yard props stay inside their own building's cells for
  every turn; the sea bed falls away without a step at the grid edge; dressing hides under
  buildings and paths and comes back; a sample shadow of a tall building is one outline;
  walkers follow their polyline; the chimney sits on the cottage.
- Endless and daily (`endless_test.gd`, `leaderboard_test.gd`): the generator is
  deterministic, 24 seeds pass the survey and use six or more families, every family makes
  land, ids parse and bad ids are refused, seasons turn every three weeks and the offers
  follow them, a greedy endless run reaches the next season and replays; leaderboards on
  the base, Null and Steam (FakeSteam, reachable and not) backends, `DailyBoard` sends once,
  keeps a failed send pending and answers the views; Progress keeps endless bests and
  counts a left daily try; save v2 to v3 and the v3 fixture; the endless screen from the
  menu (`menu_navigation_test.gd`).

- Isolation (`test_isolation_test.gd`, `test/fixtures/isolated_suite.gd`): every suite
  extends `IsolatedSuite`, which points Settings, Save and Platform at
  `user://tmp/sunstead_sandbox` before the first test and fails any test after which a file
  of the real user folder (outside `tmp`, `logs` and engine caches) is new, changed or
  removed (`UserFolderGuard`, MD5 per file). Multi-player boards exist only in tests
  (`test/fixtures/fixture_boards.gd`).
- Steam (`achievements_test.gd`): progress and actions earn the right achievements, endless
  runs earn no suns but the whole year, rich presence keys and every token in both
  languages of the Steamworks file, the action manifest, the demo's island order and its
  save carried into the full game.
- Steam Deck legibility (`theme_and_locale_test.gd`): the smallest font size in the theme
  and in code overrides is at least 16 px at 1280x800 and 12 px at the smallest UI scale
  (Valve's rule is 9 px).

## Golden replay

`test/unit/replay_test.gd` replays the menu's showcase run (a fixed seed and 30 placements
on Emberhollow) and checks the exact banked score and that it equals the island total; it
also round-trips the actions through JSON. If a rule changes on purpose, the expected
values (and `src/data/showcase.gd`, via `tools/make_showcase.gd`) are updated in the same
commit with a reason.

## Autoplay

`tools/autoplay.gd` attaches with `-- --autoplay=play`. It sends real key, mouse and pad
events (a GreedyPlayer only chooses the spots): menu, settings, pack choice, placing with
mouse and pad, turning, scrubbing the hour, the time-lapse, undo, pause, back to the menu,
continue, playing to the end, results. It writes PNG files named `<size>_NN_<step>.png` to
`out/autoplay/`, an 18 frame sequence of the time-lapse to `out/autoplay/<size>_timelapse/`
(`tools/contact_sheet.py` makes one picture of it) and ends with `AUTOPLAY OK` or names the
failed step. It prints the time of every screenshot, so a slow step shows in the log.
`--quality=deck` (or `low`, `high`, `ultra`) plays on that graphics preset. The play
scenario goes through the season map and starts on the tutorial island (a new profile).
`--autoplay=tour` (`tools\autoplay.cmd 1280x800 tour [island]`) opens every campaign island
from the map and plays it to its end with shots `<island>_map`, `_pack`, `_preview`,
`_busiest`, `_results`; it runs locally only (about 4 minutes per island). After the first
sun on the last island it opens the finale and shoots `finale_dusk`, `finale_night`,
`finale_sunrise` and `finale_title`, then expects the menu. Pointing is done like a
player (`tools/autoplay_pointer.gd`): pan with WASD until the cell is clear of the HUD, turn
the view with E when a hill or a stack hides it. Nothing waits for scene fades: a press
during a fade is kept and replayed by the router, and the autoplay checks that.
`test/integration/island_flow_test.gd` covers the same flow headless in CI.

CI runs the autoplay at 1280x800 on the Steam Deck preset (what a Deck owner starts with)
in its own job, and the bench on the High preset in a parallel job, both on the software
Vulkan driver. Keys and pad buttons cost two frames each (press, release), which matters
there: one software frame takes about half a second.

`--autoplay=endless` (`tools\autoplay.cmd 1280x800 endless`) opens "Endless and daily"
from the menu on a board kept in memory with five rivals, shoots the screen and the
"around you" view, rolls another island, starts an endless run in autumn, shoots the
first season turn and the results, then plays today's daily try to its end (its rank on
the board in the results) and checks that the daily cannot be played twice.

The endless run at 1920x1080 failed now and then on a busy desktop (shot
`06_island_not_open`: "Set sail" pressed, no island). The cause: the driver sent the mouse
press and the release a frame apart, and when another program's window took the focus in
between, Godot dropped the button's pressed state, so the release did nothing (a probe with
a focus out and in between press and release reproduced it: one press of two). A player's
own click cannot be split by a window that opens on its own, but the autoplay's could. The
driver now queues press and release of a click or a key tap in the same frame (pad
presses stay a few frames long: the pad cursor polls its d-pad actions). A second autoplay
defect showed in the same pass: the autoplay switched to its fresh profile after the menu
had been built from the real save, so a run in progress there added Continue and shifted
every button ("settings did not open"); it now rebuilds the menu after the switch. M7, 2026-12-23: five consecutive
passes of `tools\autoplay.cmd 1920x1080 endless` while five other Godot projects ran
benches and autoplays on the same machine. The same focus theft can fail the windowed test
run (`tools\run_tests.cmd` without `--headless`) in the menu and finale tests; use
`--headless`, as CI does, on a shared desktop.
`--autoplay=islands` opens 16 generated islands (the seasons in turn) and shoots each
whole without the HUD; `python tools/contact_sheet.py <folder> <out.png> 4` makes one
picture of them to compare with the campaign islands.

## Bot

`tools/bot.gd` plays every campaign island headless with a greedy policy (best preview
result among sampled spots) for several seeds (`tools\bot.cmd [seeds] [island]`) and prints
per island the suns reached, the score spread against the goals and the placements. It
fails when an island is never won. It proves winnability and gives a length estimate; it
does not prove fun. It also fails when a seed stalls early: the run ends in week 1 or 2
because the hand ran out or nothing fits (balance.md "Early stall"); such a seed is printed
as `BOT STALL` with its score.

`tools\bot.cmd 100 generated` plays 100 endless islands (the four first seasons in turn)
and the 30 daily islands of January 2027: each must pass `IslandSurvey` and the greedy
player must reach week 3. 2026-12-23: 130 islands, 0 failed, weeks reached min 5, median
7, max 9 (into the third season), scores min 120, median 209, max 316; all eight families
appear (10 to 23 islands each); 13 minutes. After the M6 generator (fourteen families, 36x36 grid),
2026-12-23: 130 islands, 0 failed, weeks min 5, median 7, max 9, scores min 111, median
204, max 308; all fourteen families appear (5 to 16 islands each); 9 minutes.

### Campaign length

The bot prints minutes per run and per island and the campaign total. Model: 40 s per
placement (reading the fan and the sun clock, turning, trying a few spots), 12 s per pack,
10 s per week turning, 45 s per run for loading and the results; an island takes as many
runs as the bot needs on average for its first sun. The 40 s is my own estimate from the
real-input autoplay, which moves the pointer like a person but does not think (about 4
minutes for a whole run of 30 to 40 placements): a first-time player reads every fan, so
the estimate is 6 to 10 times slower than the autoplay. 2026-12-22, 8 seeds: 5.7 hours to
one sun on all 12 islands (target 5 to 8). Not measured with a human player.

## Smoke run of the builds

Every build, the release exports included, understands `-- --smoke` (or
`-- --smoke=<island id>`): `SmokeRun` moves the save, the settings and the local platform
file to throwaway files in `user://tmp/smoke`, opens the island, prints `SMOKE OK <island>
opened in <ms> ms, user folder <path>`, clears the throwaway files (the platform file can be
written once more at exit; the next smoke run clears it first) and quits with exit code
0 (1 and `SMOKE FAIL` when the island does not open within 60 s). It never touches the
player's own files.

CI job "Linux build smoke run" (`ci/linux_smoke.sh`) downloads the builds of the check job
and runs the full game headless, the full game rendered with Vulkan (Mesa lavapipe) under
`xvfb-run` at 1280x800, and the demo rendered. Each must exit 0, print `SMOKE OK`, report
the player's user folder (`.../Sunstead`, not the development one) and print no script error.
The logs are uploaded as `linux-smoke-logs`.

## User folders: development runs and manual runs of exports

The player's saves live in the user folder `Sunstead` (`%APPDATA%\Sunstead` on Windows,
`~/.local/share/Sunstead` on Linux and the Deck). Nothing a developer runs may write there:

- Everything started from the project with the editor binary (tests, autoplay, bot, bench,
  capsules, trailer) uses `Sunstead Dev` instead. `project.godot` sets
  `application/config/custom_user_dir_name.editor="Sunstead Dev"`; the `editor` feature tag
  exists only in the editor binary, so exports keep `Sunstead`. Checked 2026-12-23:
  `OS.get_user_data_dir()` printed `.../Roaming/Sunstead Dev` from the project; the
  exported Linux build reports `.../Sunstead` in every CI smoke run (`ci/linux_smoke.sh`
  fails otherwise).
- An exported build started by hand: use `tools\run_build.cmd [demo] [-- arguments]`. It
  copies `build\windows` (or `windows-demo`) to `out\run\` and writes an `override.cfg` next
  to the executable with `application/config/custom_user_dir_name="Sunstead Build Run"`;
  Godot reads `override.cfg` beside the executable at start, so the run uses
  `%APPDATA%\Sunstead Build Run`. Godot 4.7 has no `--user-data-dir` command line flag
  (`--help` lists none); `override.cfg` is the supported way. Never put an `override.cfg`
  into `build\`: that folder is what SteamPipe uploads. Checked 2026-12-23: a copy of the
  Windows export with this file wrote its log and platform file to the separate folder and
  nothing to `%APPDATA%\Sunstead`.
- `-- --smoke` moves the save, settings and platform files to throwaway files, but Godot's
  own log still goes to the user folder's `logs`; by hand, smoke a build through
  `tools\run_build.cmd full -- --smoke`.

## Measured values

Filled by the last bench run (see below for the date and machine).

Bench, 2026-12-22 (after the M1 look review), Windows 11 desktop, RTX 3070 Ti (GPU shared
with other work while measuring, so the numbers are an upper bound), High preset, 1280x800
window, vsync off, showcase island with 30 buildings and all village life on,
`godot --resolution 1280x800 -- --bench=300`:

| What | Mean | p95 | Max |
|---|---|---|---|
| Frame, cursor sweeping a new cell every frame | 6.11 ms | 8.75 ms | 81.4 ms (first frame) |
| Frame, day time-lapse | 3.85 ms | 7.41 ms | 16.6 ms |
| Preview CPU per cell change (sim and fan) | 2.72 ms | 4.89 ms | 14.5 ms |

After M2 (2026-12-22, same command, the GPU at 99 percent from other Godot processes of
other projects, so only the draw calls and memory are comparable): 343 draw calls, video
memory 329 MB, static 120 MB, preview CPU 3.0 ms mean; frame times 11.9 to 17.7 ms mean and
island open 4.4 to 10.2 s were limited by the shared GPU, not measured clean.

After M4 (2026-12-22, High preset, default 1600x900 window, vsync off, the GPU shared with
nine Godot processes of other projects, so an upper bound), `tools\bench.cmd 300` and
`tools\bench.cmd 300 longnight` (winter: snow shaders, ice, snowfall, 37 buildings):

| Scene | Frame, cursor sweep mean / p95 / max | Frame, time-lapse mean / p95 | Preview CPU mean / p95 | Draw calls | Island open |
|---|---|---|---|---|---|
| Emberhollow showcase, 30 buildings | 7.94 / 11.67 / 46.0 ms | 6.43 / 7.14 ms | 3.11 / 5.14 ms | 340 | 2.7 s |
| Longnight, 37 buildings | 9.91 / 13.33 / 33.6 ms | 9.48 / 13.33 ms | 1.69 / 4.10 ms | 296 | 3.7 s |

Video memory 362 MB, static 127 MB. Longnight's frame is over the 8 ms High budget on this
shared GPU and its island open is over the 2 s budget; neither was measured on an idle
machine.

After M5 (2026-12-23, same setup, the GPU at 90 percent from other projects' benches, so
an upper bound): the island open was over budget because every `ModelLibrary` baked all
models again (5 to 8 s of GDScript mesh work per island; the menu had already done it).
The baked models are now kept once per process as packed scenes. The bench now also reads
the GPU render time of the window.

| Scene | Island open | Frame, sweep mean / p95 | GPU render mean / p95 | Time-lapse mean / p95 | Preview CPU mean / p95 | Draw calls |
|---|---|---|---|---|---|---|
| Longnight, 37 buildings | 1.9 s (was 3.7) | 7.44 / 10.61 ms | 5.24 / 7.37 ms | 8.92 / 13.64 ms | 1.36 / 3.46 ms | 297 |
| Emberhollow showcase | 1.2 s (was 2.7) | 9.65 / 11.90 ms | 6.76 / 8.21 ms | 10.59 / 12.96 ms | 3.03 / 5.00 ms | 341 |

Video memory 402 MB, static 132 MB. Hiding the snowfall did not lower the frame time on the
shared GPU (the noise from other processes is larger than its cost), so the snow, ice and
snowfall cost could not be separated. Not measured on an idle machine, not at 1920x1080.

Steam Deck preset (M6, 2026-12-23), 1280x800 window, `tools\bench.cmd 300 "" "" deck` and
`tools\bench.cmd 300 longnight "" deck`, desktop RTX 3070 Ti with the GPU at 99 percent
from 18 Godot processes of other projects (an upper bound, not a Deck):

| Scene | Island open | Frame, sweep mean / p95 | GPU render mean / p95 | Time-lapse mean / p95 | Preview CPU mean / p95 | Draw calls |
|---|---|---|---|---|---|---|
| Emberhollow showcase, 30 buildings | 6.3 s | 10.88 / 11.11 ms | 4.74 / 6.00 ms | 8.23 / 11.11 ms | 3.57 / 6.80 ms | 346 |
| Longnight, 37 buildings | 6.4 s | 10.73 / 12.12 ms | 5.01 / 6.09 ms | 8.50 / 12.12 ms | 1.53 / 3.45 ms | 305 |

The island open includes baking the models once (the bench opens the island straight
from start, without the menu). Not measured on a Steam Deck (owner gate).

M7 (2026-12-23), same Deck preset command, Emberhollow showcase: island open **1.45 to
1.71 s** over three runs (was 6.3 s; budget 2 s), GPU shared with other projects (19 to 87
percent busy). Profile of the open before the fix, with timers around each step: model
bake 5.16 s, plinths 0.87 s (30 x 29 ms: a StandardMaterial3D per part and a GPU read-back
of the box arrays), land mesh 0.44 s, card pictures 0.19 s, run replay 0.25 s. After: model
load 0.21 s once per process (in the menu), plinths under 0.03 s, land mesh 0.17 to 0.23 s,
replay 0.21 s; the cards render under the fade.

Island open from the menu (replay included) 1.5 s, 366 draw calls (budget 600; 797 before the
model shader and instancing), video memory 323 MB, static memory 112 MB. Before the review
round the same bench gave 7.79 / 8.42 ms mean frame times. The bench was not run at
1920x1080 nor on a Steam Deck.

Bot, 8 seeds, greedy, 2026-12-22 (spring tuning): Firstlight Skerry 8 of 8 won (all three
suns at the first guess, so they were raised to 90 / 135 / 165), mean 19 placements; Willow
Holm 5 of 8, median 126, mean 24 placements; Bellrock 7 of 8, median 290, mean 35
placements; Emberhollow 7 of 8, median 277, mean 36 placements. Summer and autumn
(M3): Saltmeadow 7 of 8, median 212; Hightide Isle 6 of 8, median 258; Lark Fell 7 of 8,
median 285; Cider Point 6 of 8, median 216; Rookstack 8 of 8, median 285 (its first pick
had offered the shade larder, which lost half the seeds in week one, so the starters are
now hearth, nets and village).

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
`_busiest`, `_results`; it runs locally only (about 4 minutes per island).
`test/integration/island_flow_test.gd` covers the same flow headless in CI.

CI runs the autoplay at 1280x800 on the Steam Deck preset (what a Deck owner starts with)
in its own job, and the bench on the High preset in a parallel job, both on the software
Vulkan driver. Keys and pad buttons cost two frames each (press, release), which matters
there: one software frame takes about half a second.

## Bot

`tools/bot.gd` plays every campaign island headless with a greedy policy (best preview
result among sampled spots) for several seeds (`tools\bot.cmd [seeds] [island]`) and prints
per island the suns reached, the score spread against the goals and the placements. It
fails when an island is never won. It proves winnability and gives a length estimate; it
does not prove fun.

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

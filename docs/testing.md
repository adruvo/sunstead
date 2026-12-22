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
  the scoring boxes.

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
failed step. `test/integration/island_flow_test.gd` covers the same flow headless in CI.

## Bot

`tools/bot.gd` plays Emberhollow headless with a greedy policy (best preview result, ties by
cell order) for 20 seeds and prints the suns reached and the number of placements. It proves
the island can be won and gives a length estimate; it does not prove fun.

## Measured values

Filled by the last bench run (see below for the date and machine).

Bench, 2026-12-22, Windows 11 desktop (GPU shared with other work while measuring, so the
numbers are an upper bound), High preset, 1280x800 window, vsync off, showcase island with
30 buildings, `tools\bench.cmd 300`:

| What | Mean | p95 | Max |
|---|---|---|---|
| Frame, cursor sweeping a new cell every frame | 7.79 ms | 9.72 ms | 65.8 ms (first frame) |
| Frame, day time-lapse | 8.42 ms | 10.61 ms | 14.5 ms |
| Preview CPU per cell change | 2.71 ms | 4.97 ms | 11.1 ms |

Island open from the menu (replay included) 2.8 s, 797 draw calls (over the 600 budget:
models are not merged yet), video memory 299 MB, static memory 104 MB. The bench was not
run at 1920x1080 nor on a Steam Deck.

Bot, 6 seeds, greedy: 5 of 6 reach one sun, mean score 245, mean 36 placements.

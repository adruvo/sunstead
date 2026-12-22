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

`test/integration/golden_run_test.gd` plays a fixed seed and action list on Emberhollow and
checks the exact banked score, the light masks of every placement and a state hash. If a rule
changes on purpose, the expected values are updated in the same commit with a reason.

## Autoplay

`tools/autoplay.gd` attaches with `-- --autoplay=smoke`. It sends real key, mouse and pad
events, waits for the expected screen, and writes PNG files to `out/autoplay/<size>/`. It
also writes a 24 frame sequence of the time-lapse to `out/autoplay/<size>/timelapse/` and a
contact sheet (`tools/contact_sheet.py`). It ends with `AUTOPLAY OK` or names the failed step.

## Bot

`tools/bot.gd` plays Emberhollow headless with a greedy policy (best preview result, ties by
cell order) for 20 seeds and prints the suns reached and the number of placements. It proves
the island can be won and gives a length estimate; it does not prove fun.

## Measured values

Filled by the last bench run (see below for the date and machine).

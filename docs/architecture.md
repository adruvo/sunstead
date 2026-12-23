# Architecture

Godot 4.7.2 standard build, GDScript only, statically typed (unsafe access is an error in
`project.godot`). Built from the shared template; template rules still hold (sim rule,
platform layer, save store). This page says what Sunstead adds and decides.

## Modules and dependencies

```
src/sim/       Rules. RefCounted only. Sun path, heightfield, volumes, light, scoring, run.
src/data/      Content tables and file formats: buildings, islands, packs, save, settings.
src/core/      Engine helpers without rules: juice, input glyphs, dev tools, frame stats.
src/platform/  PlatformBackend, NullBackend, SteamBackend, PlatformFactory.
src/autoload/  Thin singletons: Events, Settings, Platform, Save, Audio, InputHints, SceneRouter.
               SceneRouter fades between scenes; presses during a change are kept in an
               InputBuffer and replayed once the new scene's accepts_input() says yes.
src/world/     3D view: terrain (TerrainView, TerrainMesh), water, sky and sun, models
               (ModelLibrary, ModelBaker, Materials), building views, nature and dressing
               (IslandNature, GroundDressing, InstancedSet), the village (VillagePaths,
               VillageGround, YardProps), camera, thumbnails; life/ holds smoke, birds,
               walkers and the boat; preview/ holds ghost, shadow fan, sun clock, badges.
src/game/      The island scene (island.gd) and its parts: IslandSession (run + saving +
               Steam calls), IslandInput (raw input to intents), PlacementCursor, DayClock,
               PreviewPresenter, PlaceFeedback, IslandPause, Onboarding.
src/ui/        Theme, icons, menus (the main menu over a living island), HUD widgets,
               pack choice, results, settings, pause, the finale (the end of the campaign).
```

Allowed directions: `game` -> `world`, `ui`, `sim`, `data`, `autoload`, `core`.
`world` -> `sim`, `data`, `core`. `ui` -> `sim` (read only), `data`, `autoload`, `core`.
`sim` -> `sim` and plain data from `src/data` (tables are `const` dictionaries, no engine
state). `autoload` -> `core`, `data`, `platform`. Only `src/platform/steam_backend.gd` calls
Steam. A lint step (`tools/check_layers.gd`) fails when a `sim` file names a Node class,
`Input`, `Time`, an autoload, or a global random function.

## Simulation (src/sim)

| Class | Job |
|---|---|
| `SimRng` | Seeded PCG32; the only randomness (pack offers). |
| `SunPath` | Latitude + declination -> 16 sample sun directions (unit vectors, rounded to 1/65536) and the direction for any viewing hour. Pure math, NOAA equations. |
| `SeasonCalendar` | Week index -> declination and a date label key for an island's season. |
| `Heightfield` | Corner heights of the grid, bilinear height, slope check, land test, and `terrain_blocks(point, dir)`: a ray march at quarter-cell steps that stops when the ray is above the highest terrain. |
| `IslandRecipe` | The data of an island's shape: main coast circle, land blobs (centre, radii, axis as a unit vector, no trig), hills, ridges, the landmark (id, cell, quarter turns), noise. `coast_distance` and `bounding_circle` serve the sea bed and the camera. |
| `IslandShape` | Builds a `Heightfield`, trees, rocks and the landmark from an island recipe (hills, ridges, coast blobs, seeded value noise). Deterministic. |
| `IslandFeature` | A tree, rock or landmark as scoring boxes; a landmark takes every cell of its turned footprint (boxes from `Landmarks`, turned like a placement). |
| `BuildingKind` | Typed view of one row of `Buildings.TABLE`: footprint, boxes, probes, rule, window, lo, hi, value, landmark terms. |
| `Placement` | A kind at a cell with a rotation and a base height; gives world boxes, world probes, footprint cells. |
| `LightProbe` | Lit flags of one probe for the 16 samples; terrain part cached per date. |
| `ShadowSolver` | Ray vs box (slab test) and ray vs terrain. `lit_mask(point, boxes, date)` -> 16-bit mask. |
| `Scorer` | Points of one placement from its exposure or its neighbours; the rule formulas of the GDD. |
| `IslandState` | Placements, occupancy grid, per-placement light masks, live points; `preview(kind, cell, rot)` and `commit()`; `snapshot()` / `restore()` for undo. Incremental: a new building only re-tests the probes of others against its own boxes. |
| `PlacementPreview` | Result of a preview: valid, reason, own points, own mask, delta, changed neighbours. |
| `PackDeck` | Pack table + `SimRng` -> pairs of pack offers. |
| `RunState` | One run: island, seed, hand, week, thresholds, banked score, phase, action log. `apply(action)` is the only mutation; `RunState.replay(island, seed, actions)` rebuilds a run. |
| `RunAction` | The three actions: `pick_pack`, `place`, `undo`, as small typed objects with `to_dict` / `from_dict`. |
| `Thresholds` | The threshold series and the suns of an island. |
| `IslandGenerator` | Seed -> `IslandRecipe` of an endless or daily island: a family of shapes, a headland, groves, pines, rocks and one landmark; attempts until `IslandSurvey` passes. Deterministic. |
| `IslandFamilies` | The eight families of shapes (rise, spine, twin, bay, peninsula, bowl, lake, fell) as recipe parts along a main axis. |
| `IslandSurvey` | The playability check of a generated island (`fault(terrain)`): land size, edge, scattered land, cottage and fishing hut spots, landmark ground (`landmark_spot`). |

Island content lives in `src/data`: `Buildings`, `Islands` (the campaign order, `next_of`,
`by_id`; the islands themselves in `SpringIslands`, `SummerIslands`, `AutumnIslands`),
`Landmarks` (footprints and boxes of the landmark features), `Seasons` (the look table
per season: meadow, crown and sky colours, read by the terrain, model and sky views) and
`EndlessIslands` (generated ids `endless_<season>_<seed>` and `daily_<yyyymmdd>`, their
`IslandDef` with turning seasons and the pack table by season; `Islands.by_id` builds them,
`Islands.exists` checks an id without building). `IslandDef.mode` is campaign, endless or
daily; `season_of_week` and `offer_pool` turn the year for endless and daily, `weeks = 0`
means no last week. `RunState.season()` is the season of the current week.

The view never decides anything: it asks `RunState` for previews and sends actions.

## Data flow of one placement

```
mouse / pad -> GameInput (src/game) -> cursor cell, rotation, hand index
   -> RunState.preview(kind, cell, rot)            (sim, cached by key, about 2-8 ms)
   -> PreviewPresenter: fan geometry from Placement boxes + SunPath samples,
      sun clock from own mask, badges from changed neighbours      (world + ui)
click / A -> RunState.apply(RunAction.place(...))
   -> IslandState.commit, banked += delta, threshold check, maybe new week
   -> Events.placed(result) -> BuildingView rises, Audio, HUD score tick, Save.autosave
```

A new week (threshold reached): `RunState` moves the calendar, `IslandState.relight(date)`
recomputes terrain parts of all probes and all masks (budget 300 ms, done behind the
week-turn time-lapse), then the next pack offer appears.

## Sim versus view

- The scored geometry (boxes, probes, 16 sample suns) is the single truth. The preview fan is
  drawn from that geometry, so what the player sees before the click is what is scored.
- Paths, yards, props, dressing, boulders and the life around the village are view only.
  They never feed the sim, stay low or off the buildable land, and the dressing casts no
  shadow, so nothing unscored shades a spot the player could use.
- The rendered shadows (DirectionalLight3D shadow maps) are beauty only. Their quality can
  drop on Steam Deck without changing a score. A test checks that every model's mesh bounds
  are within 0.08 units of its boxes so the beauty shadow and the scored shadow agree.
- Sails, smoke, birds and leaves move only in the view and are not part of any volume.

## Determinism

- Only `+ - * /`, `sqrt` and comparisons run on the hot path; these are exactly rounded in
  IEEE 754 doubles on every platform. `sin`, `cos`, `asin`, `atan2` (which can differ by one
  ulp between C libraries) run only in `SunPath`, and their results are rounded to 1/65536,
  so a one-ulp difference cannot change a lit flag except on a rounding boundary.
- No `Dictionary` iteration order decides an outcome; placements are kept in arrays.
- A golden replay test (`test/integration/golden_run_test.gd`) plays a fixed action list and
  checks the exact score, the exact light masks and a hash of the state. CI runs it on Linux,
  the developer on Windows.

## Save format

`user://save.json`, handled by `SaveStore` (atomic write, backup, corrupt and newer-file
recovery from the template). Version 3:

```json
{
  "version": 3,
  "progress": {
    "islands": {"firstlight_skerry": {"best": 0, "suns": 0, "runs": 0}},
    "unlocked": ["firstlight_skerry"],
    "last_island": "firstlight_skerry",
    "endless": {"spring": 0, "summer": 0, "autumn": 0, "winter": 0}
  },
  "run": {"island": "emberhollow", "seed": 0, "actions": [], "score": 0},
  "daily": {"day": "", "score": 0, "sent": false},
  "hints_seen": [],
  "stats": {"placements": 0, "days_watched": 0}
}
```

- `run` is empty when no run is open. A run is stored as its seed and action list, never as
  derived state; loading replays the actions (40 placements replay in under 0.5 s).
- Migrations: `SaveMigrations.CURRENT_VERSION`, one step per version, never edited after a
  release, a fixture per version in `test/fixtures/saves/`. Version 1 is the slice shape;
  the template's v1 to v3 history was reset before any release.
- v1 -> v2 adds the campaign: `unlocked` starts with the first island and keeps every
  island that was already played or has an open run (a slice player keeps Emberhollow),
  `last_island` is the last of those. Unknown ids and junk in the list are dropped on read.
- v2 -> v3 adds endless and daily: `progress.endless` (best score of endless runs by the
  season they started in) and `daily` (the counted daily try: its island id, score and
  whether the score reached the board). `run.score` is the score after the stored actions,
  kept so an open daily try that is left counts without a replay. Generated islands never
  enter `islands`, `unlocked` or `last_island`.
- Autosave after every action and on quit. Steam Cloud through Auto-Cloud on `user://`.

## Settings

`SettingsData` (template) plus: quality preset, shadow quality, SSAO, glow, render scale,
ambience volume, cursor speed, invert orbit, colour-safe, show preview numbers. Stored in
`user://settings.cfg`. Steam Deck is detected (`SteamDeck` env var or 1280x800 with a pad) to
choose the Steam Deck preset on the first start only.

## Platform layer

`PlatformBackend` with `NullBackend` (local JSON for achievements, stats and leaderboards)
and `SteamBackend` (GodotSteam 4.24 through `Object.call`). Used features: achievements,
stats, rich presence, leaderboards (daily, 1.0), cloud through Auto-Cloud. Leaderboards:
`submit_score`, `fetch_top`, `fetch_around_player`, `fetch_friends`, answered through the
`score_submitted` and `leaderboard_received` signals as `LeaderboardEntry` rows; the base
class answers with failure, `NullBackend` keeps only the player's own best per board in
its JSON (an old file's other rows are dropped; `has_online_boards()` is false, so the
endless screen labels the board as offline and local),
`SteamBackend` runs one request at a time through a queue (Steam does not say which
request an answer belongs to) and finds or creates each board once. `DailyBoard` (in
`src/platform`) is the day's board for the game: it sends the counted try once, keeps it
pending in the save when it fails, and answers the three views. `show_presence(keys)`
replaces all rich presence keys at once; `RichPresence` (src/data) builds them
(`steam_display` names a token of `ci/steam/rich_presence.vdf`, which
`tools/steam_files.py` writes from `locale/strings.csv` together with the Steam Input
action manifest `ci/steam/game_actions.vdf`; lint fails when either is out of date).
`Achievements` (src/data) holds the 16 api names, `AchievementRules` (src/game, pure)
decides from a run, the action just applied and the save which are earned;
`IslandSession` unlocks them, and on open hands out again what the save already earned.
`Platform.use_storage(path)` points the null backend at another file (tools and tests).
The demo: `Islands.demo_only` is set from the entitlements at start; `Islands.playable()`
is then `Islands.DEMO`, and `Progress` opens and continues only islands in the build.
Removed from the
template because this game does not need them: mobile autoload and safe areas, haptics,
Play Billing, Steam Inventory store, item store, co-op lobbies and `SteamMultiplayerPeer`,
Android export and tools.

## Rendering

Forward+. One `DirectionalLight3D` sun with 4-split PSSM shadows (2 splits on Low), sky
from a `ProceduralSkyMaterial` driven by the viewing hour, SDFGI off, SSAO on (off on Low),
glow, filmic-like AgX tone mapping, volumetric fog off (depth fog only).

- Ground: `TerrainMesh` builds the island mesh (three vertices per cell, vertex colour carries
  hollows and the ground under trees) and a sea bed that falls away from the coast. One splat
  shader (`terrain.gdshader`) draws meadow, shore, slopes, the village texture and the preview
  overlays (fan, grid, footprint); see art-bible.md "Ground".
- Village: `VillagePaths` routes footpaths (spanning tree over doorsteps, A* over cells);
  `VillageGround` paints paths, yards and contact shade additively into a SubViewport texture
  the terrain shader samples. It repaints only when the buildings change.
- Preview fan: two SubViewports (additive fill of the 16 sample shadows, hour-coloured
  outlines and neighbour rings) sampled by the terrain shader (a Decal cannot take a viewport
  texture).
- Models: GLB files from Blender scripts. `ModelBaker` folds each mesh's named surfaces into
  one solid surface (vertex colour = albedo and roughness, UV2 = detail layer and flags) for
  the one shared model shader with texture arrays of the detail maps, plus one clear glass
  surface (`glass_clear`, `lantern_glass`) drawn by `glass.gdshader` (blended, fresnel alpha,
  dusk glow), so a glasshouse costs two draw calls. Snow is a uniform of the model and
  terrain shaders set by the season look; frozen lakes are an `IceView` plane over water the
  sea cannot reach; winter adds one `Snowfall` particle system. Trees, rocks, boulders, dressing,
  yard props and walkers are `MultiMesh` sets, one draw call per model.
- Water: a shader plane; real depth from the depth buffer over the sea bed gives the colour
  ramp, caustics and the ragged foam.
- Life: one `GPUParticles3D` for all chimneys, a `MultiMesh` of gulls flapping by instance
  scale, walkers as instances along the paths, one boat mesh.

## Performance budgets

Target hardware: Steam Deck (1280x800, Steam Deck preset) and a mid-range desktop.

| What | Budget | Measured by |
|---|---|---|
| Frame time on Steam Deck preset, busiest island (40 buildings, 120 trees) | 16.6 ms (60 fps), never below 30 fps | `tools/bench.gd` on a desktop with the Deck preset at 1280x800, scaled; Deck itself by hand before release |
| Frame time on High at 1920x1080, desktop mid GPU | 8 ms | `tools/bench.gd` |
| Preview after a cursor cell change | 8 ms CPU (p95) | `test/unit/island_state_perf_test.gd` and bench |
| Placement commit | 12 ms CPU | same |
| New week relight of 40 buildings | 300 ms CPU | same |
| Replay of a 40 action run on load | 500 ms | same |
| Start to main menu | 4 s | bench log |
| Menu to island | 2 s | bench log |
| Memory (static + video) | 1.2 GB | `Performance` monitors in the bench |
| Draw calls, busiest island at High | 600 | bench |

The bench prints these numbers; `docs/testing.md` keeps the last measured values.
Island open (M7 profile, Deck preset): baking the models at load took 5.1 of the 6.3 s, a
StandardMaterial3D and a GPU read-back per plinth 0.9 s, the land mesh 0.4 s, the card
pictures 0.2 s. Now the models are baked when they are built (`tools/bake_models.gd` writes
`assets/models/baked/*.scn` with named surfaces and levels of detail, stamped with the
md5 of the GLB, `Materials` and `ModelBaker`; a test fails on a stale stamp and the export
leaves the GLB files out), plinths are built from arrays, the land mesh samples the
ground once on a padded grid with tangents written directly, and the card pictures render
under the fade after the island is shown. `ModelLibrary` loads each baked file once per
process and gives the meshes their code-made materials (`ModelBaker.dress`).

## Dev tools

`DevTools` reads arguments after `--`: `--autoplay=play|menu|tour|endless|islands` (real
input events, screenshots and the time-lapse frame sequence, `tools/autoplay.gd`; the
endless and island sheet scenarios in `tools/autoplay_endless.gd`) and `--bench=N` (frame
time bench on the busiest island, `tools/bench.gd`, `--quality=deck` for a preset),
`--review=label` (fixed views, `tools/review.gd`) and `--capsules` (every Steam store
capsule and 1920x1080 screenshots rendered from the game in SubViewports of the exact
size, `tools/capsules.gd`; copies kept in `store/`). `tools/make_showcase.gd` writes the
menu's showcase run, `tools/contact_sheet.py` turns a frame sequence into one picture.

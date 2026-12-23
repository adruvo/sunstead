# Conventions for agents working in this repository

Sunstead: Godot 4.7.2 standard build (not .NET), GDScript only. Read `docs/gdd.md` and
`docs/architecture.md` first.

## Hard rules

- Static typing everywhere. `untyped_declaration`, `unsafe_property_access`,
  `unsafe_method_access`, `unsafe_cast` and `unsafe_call_argument` are errors in
  `project.godot`. Do not lower them; fix the code (typed locals, `is` checks before use).
- Game rules live only in `src/sim/` as `RefCounted` classes: no `Node`, no autoloads, no
  `Input`, no `Time`, no global `randi()` / `randf()`. Randomness through `SimRng`.
  `tools/check_layers.gd` enforces it.
- Scores come from geometry on the CPU (`ShadowSolver`), never from the renderer. The
  preview fan is drawn from the scored boxes, so what is shown is what is scored.
- Autoloads never contain game rules. Put logic in a plain class and test it.
- No platform SDK calls outside `src/platform/`. Game code asks `Platform.backend` and
  `Platform.entitlements`.
- UI text is a translation key from `locale/strings.csv` with both `en` and `sk` filled.
- Every screen must work with keyboard, gamepad and mouse: set a first focus, keep focus
  states visible, open modals with `UiOverlay.open` and close with `UiOverlay.close`.
- No screen shake, no hit-stop: this is a calm game. Feedback lives in the thing that changed.
- Never use the em dash or en dash characters anywhere. Plain hyphen only
  (`python tools/check_dashes.py`).
- No TODO, FIXME, stubs, placeholders, disabled tests or commented-out code.
- Commits: short imperative subject, no AI attribution, no Co-Authored-By lines.
- Never chain tests and `git push` in one command. Run, read the result, then push.
- Documents go in `docs/`. Update them in the same change as the code.
- No secrets, keys, personal e-mail addresses or local user paths in the repository.
  Only assets whose license allows redistribution, with the license file next to them.
- All art and sound is our own, made by scripts in `art/`.

## Commands (Windows, from the repository root)

```
tools\lint.cmd                       gdformat --check, gdlint, compile all scripts, layer rules
tools\lint.cmd --fix                 reformat first
tools\run_tests.cmd --headless       all tests, exit 0 = green (this is what CI runs)
tools\run_tests.cmd --headless res://test/unit/sun_path_test.gd
tools\coverage_report.cmd            every non-view class must be named in a test
tools\autoplay.cmd [WxH]             scripted playtest, screenshots in out\autoplay
tools\screenshots.cmd                the same at 1920x1080, 1280x800 and 2560x1080
tools\bot.cmd                        bot plays Emberhollow for several seeds
tools\bench.cmd [frames]             performance bench of the busiest island
tools\review.cmd [label] [WxH]       fixed-view look shots of the busiest island in out\review
tools\build_theme.cmd                regenerate src\ui\theme\main_theme.tres
tools\build_models.cmd               Blender scripts in art\blender to assets\models, then bakes
tools\bake_models.cmd                bake assets\models\*.glb into assets\models\baked (commit both)
tools\export.cmd [demo]              release builds in build\
tools\fetch_godotsteam.cmd           download the GodotSteam binaries (once per clone)
tools\steam_check.cmd                check the Steam adapter against the running Steam client
```

`GODOT_BIN` overrides the Godot executable, `BLENDER_BIN` the Blender executable. Lint needs
`pip install "gdtoolkit==4.5.0"`. Art scripts need `pip install numpy scipy soundfile pillow`.
Set `TEMP` and `TMP` to a folder on E: for long runs; disk C is nearly full.

## Workflow

1. Make the change with tests. New class outside the view folders: add a unit test that
   names it, or `tools\coverage_report.cmd` fails.
2. `tools\lint.cmd`, then `tools\run_tests.cmd --headless`.
3. Anything visible changed: run `tools\autoplay.cmd` and look at the PNG files yourself.
   The UI must look deliberate at 1920x1080 and at 1280x800.
4. After adding a script with `class_name`, the class cache must be refreshed
   (`godot --headless --path . --import`); the tool scripts do it for you.

## Gotchas found while building the template

- Godot's default `ui_accept` / `ui_cancel` have no gamepad button. They are overridden in
  `project.godot`; keep the override.
- `Control.set_anchors_preset` on a node that is not laid out yet gives a zero sized
  control. Use `set_anchors_and_offsets_preset`.
- Do not tween the position of a container child: the container sets it. Slide a node
  that is placed by anchors (see `Juice.slide_in`).
- A `SceneTree` script run with `-s` cannot use autoload names in `_init`. Tools that need
  autoloads work in `_process`.
- Folders `out/`, `build/` and `reports/` hold a `.gdignore` so Godot does not import
  screenshots and builds. Keep those files.
- gdUnit4 `scene_runner` scenes must not call `SceneRouter.go_to`: it would replace the
  test runner's scene. Scene changes are covered by the autoplay run.
- Typed parameters reject freed objects at the call site. Hold possibly freed nodes in a
  `Variant` and check `is_instance_valid` first.
- gdtoolkit 4.5.0 parses everything used here, including typed dictionaries. If a newer
  syntax breaks `gdformat`, avoid the syntax.

## Steam

- Read `docs/steam-integration.md` before touching `src/platform/steam_*.gd`.
- The binaries in `addons/godotsteam/win64` and `linux64` are fetched, never committed.
- Tools run with `NO_STEAM=1`. Only `tools\steam_check.cmd` uses the real Steam client; run
  it after every change to `SteamBackend` and keep `FakeSteam` equal to the
  real signatures. It must not print or store the Steam id or the player's name.
- Steam answers arrive in `tick()`. `FakeSteam` does the same; tests pump with `tick()`.

## Changing shared pieces

- Save format: bump `SaveMigrations.CURRENT_VERSION`, add one step, one fixture, one test.
  Never edit an old step.
- Theme: edit `Palette` / `ThemeBuilder`, run `tools\build_theme.cmd`, commit the `.tres`.
- New setting: field in `SettingsData` (default, read, write, reset), setter and apply in
  `Settings`, a row in `settings_screen.gd`, keys in the CSV, tests for all three.
- New platform feature: add it to `PlatformBackend` with a local `NullBackend` version and
  tests first, then to `SteamBackend` and `FakeSteam`, then document it in `docs/release.md`.
- New building: a row in `src/data/buildings.gd`, a Blender script part in `art/blender`,
  boxes that hug the model (the content test checks it), EN and SK keys, a sound.

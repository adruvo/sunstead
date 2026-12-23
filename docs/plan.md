# Plan to 1.0

Every milestone ends with: lint and all tests green, autoplay screenshots at 1920x1080 and
1280x800 reviewed against the reference games (art-bible.md), docs updated, played by hand.
Nothing is started that cannot be finished in its milestone.

## M1 - Vertical slice (Emberhollow, autumn)

One island in one season in final quality.

Definition of done:
- Main menu over the living island (camera drifts, sun moves slowly), Play / Continue /
  Settings / Quit.
- The whole loop: pack choice, hand, cursor, rotate, preview (fan, sun clock, result, badges),
  place, undo, thresholds, week turns with a lower sun, run end with suns and best score.
- 9 buildings modelled by Blender scripts, with variants, build-up animation, sound.
- Terrain, water, trees and rocks, real sun and sky for any hour, time-lapse of the day.
- Sound for every action, ambience, two music pieces.
- Settings (graphics, audio, controls with rebinding, interface), pause, save and load of a
  run, pad play, EN and SK.
- Tests: unit tests for every sim class, integration (golden replay, save round trip, scene
  flows), e2e autoplay through menu -> island -> place -> save -> load -> end.
- CI workflow for lint, tests, Windows and Linux export.
- Measured frame times in `docs/testing.md`.

### M1 review round (2026-12-22)

Before any content growth, the slice was judged against the reference games from the
screenshots (art-bible.md "Review log"). Done in this round: ground layers and village paths,
new preview fan language, depth-true sea and ragged foam, seated buildings with yard props,
village life (smoke, gulls, walkers, boat), whole-island framing, one model shader with
instancing (draw calls 797 -> 365), `island.gd` split (pause, placement feedback, grid
step). The director's remaining notes were closed in a second round (art-bible.md review
log): hints moved off the island, painterly fan strokes, larger whole-island framing, and
the CI visual job split so the autoplay and the bench run side by side. The empty meadow
of the first weeks stays by design (the island fills as the season goes on).

## M2 - Spring and the tutorial island

Firstlight Skerry with the onboarding moved there, Willow Holm, Bellrock, beehives,
glasshouse, island select screen with the season map, campaign progress in the save
(migration v1 -> v2), spring light and colours. Done: three islands winnable by the bot,
played by hand, screenshots reviewed.

Done 2026-12-22. Every island now carries a season, a landmark (beacon cairn, great willow,
bell rock: scored like terrain, modelled, on the season map) and its own coast built from
land blobs, so the shapes differ and are not recolours. Spring repaints the meadow, the tree
crowns (blossom) and the light from one look table (`Seasons`); autumn keeps the slice look.
The onboarding runs only on Firstlight Skerry. Play opens the season map; one sun opens the
next island; the results offer the next island. The bot wins all three spring islands and
Emberhollow (testing.md); `--autoplay=tour` plays each island from the map.

## M3 - Summer and autumn

Saltmeadow, Hightide Isle, Lark Fell, Cider Point, Rookstack; fishing hut, lighthouse,
sundial garden; shore placement rule. Done: same as M2 for five islands.

Done 2026-12-22. Summer has its own look (drier straw meadow, deep green crowns, a whiter
sun) and calendar (late May over midsummer, 11 days per week). The new landmarks give
each island a face: the wreck, the tide stone, the stone ring, the cider mill and two sea
stacks that stand in the sea. Fishing huts and the lighthouse must touch the sea (reason
NOT_SHORE). The campaign is nine islands; the bot wins each one (testing.md).

## M4 - Winter and the campaign end

Frostmere, Lantern Key, Longnight; ice house; snow shading of materials; campaign end scene.
Done: all 12 islands winnable, total length measured by bot and by hand play (5 to 8 h).
Status: done 2026-12-22. Bot 8 seeds: every island won a sun, 5.7 h to one sun everywhere;
the director's M2/M3 notes are fixed (input during fades, clear glass, landmark size and
framing, reach ring, badge, shared Blender helpers).

## M5 - Endless and daily

Island generator from the recipe system, season cycling, daily seed, Steam leaderboards
(NullBackend local, SteamBackend checked with `tools/steam_check.cmd`). Done: 100 generated
islands pass the playability check, leaderboard flow tested.

Done 2026-12-23. `IslandGenerator` (eight families of shapes, `IslandSurvey` as the
playability check), turning seasons for endless and daily (`EndlessIslands`), the daily
island of the UTC date with one counted try, leaderboards in `PlatformBackend`
(`NullBackend` local, `SteamBackend` proven on app 480 with `tools/steam_check.cmd`:
create, upload, top, around and friends), `DailyBoard` with a pending send when offline,
save v3, the "Endless and daily" screen. Bot: 100 endless and 30 daily islands, none
failed the survey, every run reached week 5 or later (testing.md). The director's M4
notes are fixed (ice, winter grade, ice house card, island open time, frozen falls).

## M6 - Steam and Deck

16 achievements, rich presence, Steam Input action manifest, Deck preset verified on a Deck,
demo export (3 islands), store capsule and trailer shots from the time-lapse. Done: Steam
Deck Verified checklist all yes, demo build tested.

State (2026-12-23): done without the device. 16 achievements (`Achievements`,
`AchievementRules`), rich presence with tokens in EN and SK (`ci/steam/rich_presence.vdf`),
Steam Input action manifest (`ci/steam/game_actions.vdf`), demo with its own island order
and a "Get the full game" button (export built and started), every store capsule and five
screenshots from the game (`tools\capsules.cmd`, `store/`), Deck preset measured at
1280x800 on the desktop, the Deck checklist items that need no device answered in
release.md. Director's M5 notes fixed: no invented players (offline shows only the
player's own score), tests isolated from the real user folder with a guard, fourteen
island families with bays, spits, twin isles, atolls, lakes, rivers and cliffs, the bare
winter willow, a 512 px endless picture.

**OWNER GATE**: the real Steam Deck check (play the Linux build on a Deck, frame time on
the Deck preset, glyphs, suspend and resume) and the Steamworks setup on the own app ids
(achievements, rich presence file, Steam Input configuration, store assets, demo app).

## M7 - Release candidate

Bug bash, balance pass with bot data and playtest notes, localisation review of SK by a
native speaker, performance budgets met on Deck, release builds. Done: nothing open on the
1.0 list in gdd.md.

State (2026-12-23): release candidate 0.9.0 without the owner gates. Director's M6 notes:
models baked at build time (`tools\bake_models.cmd`), island open 1.45 to 1.71 s on the
Deck preset (was 6.3 s), a bare frosted winter willow twin, every store capsule recomposed
around the sunlit island and the great tree with a 120 px search check, the daily card at
1280x800 with a large picture, the 1920x1080 endless autoplay flake found (a focus change
between press and release) and fixed with five consecutive passes. Bug bash: autoplay play,
endless and tour runs, the exported builds driven by key messages; defects fixed: the
autoplay's menu built from the real save, an endless island named like today's daily, the
colour-safe fan without a lightness ramp, no axis rebinding for the pad, no full screen
default on a Deck. Balance pass in balance.md (Willow Holm and Hightide Isle retuned,
5.6 hours to one sun everywhere). The gdd.md 1.0 list audited line by line; every
difference is fixed in code or the document says what the game does. SK strings reviewed
by the developer. Windows and Linux exports built, Windows full and demo started.
What is left is in release-checklist.md.

**OWNER GATE**: real Steam Deck, native SK review, outside playtests, Steamworks app ids and
store submission (release-checklist.md).

Release finishing round (2026-12-23): the trailer (`tools\trailer.cmd`, docs/trailer.md: 61.7 s,
1920x1080, 30 fps, H.264 and AAC, EN and SK, cut on the music's chords from a Movie Maker
recording of the real game, ending on a whole-day time-lapse and a 4 s end card) and an 8 s description loop; the store text, media order, tags,
launch plan, 20 checked press and creator contacts and the price plan in marketing.md; a
Linux CI job that smoke-runs the exported Linux build and demo headless and rendered
(`-- --smoke`, `SmokeRun`); no early stall in 200 greedy runs on any of the 12 islands
(held-back Larder, balance.md); the great willow follows autumn in gold, amber and a few green leaf clumps; the small capsule recomposed
around a large willow with the mark on the sea; development runs and manual runs of exports
use their own user folders (testing.md, "User folders").

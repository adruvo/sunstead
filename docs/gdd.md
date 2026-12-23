# Sunstead - game design document

Status: 1.0 design, 2026-12-22. Why this game and its market: [decision.md](decision.md),
[research.md](research.md). How it is built: [architecture.md](architecture.md). Look and
sound: [art-bible.md](art-bible.md). Order of work: [plan.md](plan.md).

## One sentence

A compact island builder where sunlight is the score: every building throws a real shadow,
every building wants its own share of sun or shade over one day, and the sun sinks as the
season turns.

## Pillars

1. **Light is the rule and the reward.** The beautiful thing on screen (the moving sun, the
   long evening shadow) is exactly the thing that is scored. No hidden adjacency tables: if a
   shadow falls on the vineyard, the vineyard loses, and the player can see it happen.
2. **Read it from the picture.** Before a building is placed the player sees its shadow fan
   across the whole day and the sun clock of the spot it would stand on. Numbers exist, but the
   decision can be made from the picture alone.
3. **Small, calm, deep.** No timers, no upkeep, no resources. One decision at a time: where
   does this building stand and which way does it face. Depth comes from shadows crossing.
4. **Every piece is finished.** Fewer buildings, each modelled, lit, voiced and tested.

## Reference conventions we follow (and why)

| Convention | Seen in | What we take |
|---|---|---|
| Draft one of two themed packs; a score threshold unlocks the next choice; the run ends when the hand runs out | ISLANDERS [1] | The whole run structure |
| Points shown before placing; the player moves the building to find the best spot before committing | ISLANDERS [1] | Live score preview under the cursor |
| Rotation before placing; one undo of the last placement | ISLANDERS (added June 2019) [1], Dorfromantik ("utterly essential") [6] | Rotate with R / X; one undo |
| Clear division of labour between player and algorithm, radically simple interaction | Townscaper [2][3] | Two decisions per building: spot and facing. The game builds paths, fences and detail around it |
| A placed piece fills in its detail a moment later | Townscaper [3] | Buildings rise with a short build-up animation and sound |
| Minimalism as a test for every feature; readability judged in grey first | Dorfromantik [4] | Art bible rule: value first, hue second; HUD only what decides a move |
| Controller as first-class input (the Steam Deck port first lacked it and had to be overhauled) [7] | Dorfromantik | Pad play from the first milestone, glyphs follow the device |
| Watching something being built is the pleasure; no pressure; let the player settle in [8] | Tiny Glade | No timers, no fail popups, hints only when asked or at first need |

## The loop

```
choose a pack (one of two)  ->  pick a building from the hand  ->  move it over the island
       ^                                                             |  shadow fan + sun clock
       |                                                             v
 score reaches the next      <-  score ticks, neighbours react   <-  place (or rotate first)
 threshold: a week passes,
 the sun sinks, new pack choice
```

A run is one island over one season. It ends when the last week of the season is played or
when the hand is empty below the next threshold. Length 20 to 40 minutes.

## The sun

- Each island has a latitude (default 46 degrees north) and a season calendar: a start and an
  end solar declination. The run starts on the first day; every reached threshold moves the
  calendar one week. Declination and day length follow the standard solar geometry
  (NOAA general solar position equations [9]):
  `elevation = asin(sin(lat) sin(decl) + cos(lat) cos(decl) cos(hour))`,
  azimuth from the same terms.
- The scored day is **16 sun samples**, evenly spaced in hour angle from sunrise to sunset,
  each 3 degrees above the horizon at its end. All samples weigh the same.
- Windows: `ALL` (16 samples), `MORNING` (first 8), `MIDDAY` (samples 5 to 12), `AFTERNOON`
  (last 8).
- On screen the sun stands at the **viewing hour** (default 15:00, golden afternoon), which the
  player can scrub through the day. The viewing hour never changes the score.

## Shadow and exposure

- Occluders are the island heightfield and the **volumes** of buildings, trees and rocks.
  Every volume is a small list of boxes that hug the visible mesh (a test compares box tops to
  mesh bounds).
- A building has **probes**: points that need light or shade (a door, the rows of a vineyard,
  a roof). A probe is lit for a sample when the ray from the probe to the sun leaves the island
  without passing below the terrain or through a box.
- A building's own body shades its own probes (a door that faces west gets no morning sun),
  except for open buildings whose probes sit on top of themselves (vineyard, orchard, racks,
  beehives, glasshouse, sundial garden).
- **Exposure** `E` = lit probe-samples / all probe-samples in the building's window, 0 to 1.

## Scoring

Sun lovers: `points = round(value * clamp((E - lo) / (hi - lo), 0, 1))`.
Shade lovers: `points = round(value * clamp((hi - E) / (hi - lo), 0, 1))`.
Landmarks: `points = base + bonus * count`, count as defined per landmark.

**The island score** is the sum of placement results. A placement result is the change of
the live island total (all buildings evaluated on the current date) caused by the placement:
the new building's own points plus every gain and loss it causes in others (a tower that
shades a vineyard costs the vineyard's lost points; a cottage near the chapel raises the
chapel). It can be negative; the preview shows it before the click. Earlier results are
banked: when the sun sinks, old buildings do not lose banked points, but new placements are
judged by the lower sun. That is how old placements start to shade new ground.

## Buildings

Volumes and probes are in cell units (one cell = one unit; a cottage is one cell). Heights
are above the building's base.

### In the vertical slice (9)

| Building | Cells | Height | Wants | Window | lo / hi | Value | Notes |
|---|---|---|---|---|---|---|---|
| Cottage | 1x1 | 1.25 | Sun on the door | MORNING | 0.25 / 0.75 | 6 | Door probe in front of the door; the house shades its own door, so facing matters |
| Vineyard | 2x1 | 0.35 | Sun on the rows | ALL | 0.40 / 0.90 | 10 | 4 probes along the rows; the long field is the first big shadow victim |
| Drying racks | 1x1 | 0.55 | Sun at midday | MIDDAY | 0.30 / 0.90 | 5 | 2 probes on the racks |
| Orchard | 2x2 | 0.95 | Sun on the crowns | AFTERNOON | 0.30 / 0.80 | 8 | 4 probes on the crowns; throws soft low shade |
| Cellar | 1x1 | 0.45 | Shade on the mound | ALL | 0.20 / 0.65 | 5 | Shade lover; tucks behind tall things |
| Mushroom shed | 1x1 | 0.75 | Deep shade | ALL | 0.10 / 0.45 | 7 | Needs real shade all day |
| Watchtower | 1x1 | 3.5 | Neighbours | - | - | 6 + 1 each | +1 per building within 3.5 cells; throws the longest shadow |
| Windmill | 1x1 | 3.0 (+sails) | High ground | - | - | 4 + 3 per height unit | Height of the ground under it, rounded down; sails do not count as shadow volume |
| Chapel | 2x1 | 3.2 (spire) | Cottages near | - | - | 5 + 2 each | +2 per cottage within 4 cells |

### Added for 1.0 (6)

| Building | Cells | Wants | Window | Season of first use |
|---|---|---|---|---|
| Beehives | 1x1 | Morning sun on the hives | MORNING | Spring |
| Glasshouse | 2x1 | Full sun all day (lo 0.6) | ALL | Spring |
| Sundial garden | 1x1 | Sun in all 16 samples (lo 0.85 / hi 1.0), value 12 | ALL | Summer |
| Fishing hut | 1x1, on a shore cell | Evening sun on the nets | AFTERNOON | Summer |
| Lighthouse | 1x1, on a shore cell | 5 + 2 per fishing hut within 5 cells | - | Summer |
| Ice house | 1x1 | Shade in the afternoon | AFTERNOON | Winter |

Every building has: a Blender-scripted model with a build-up animation, one placement sound
by material (timber, stone, earth, glass), a card icon rendered from the model, EN and SK name
and one-line wish ("Wants morning sun on its door").

## Placement rules

- The footprint must be on land (height above 0.12), not on a tree, rock or building, and the
  terrain under it may vary by at most 0.6 units. Shore buildings (fishing hut, lighthouse)
  need a footprint cell with open water (sea, lake or lagoon) as a side neighbour; their wish
  line always begins "Stands on the shore", and elsewhere the ghost is the grey hatched
  invalid ghost.
- The building stands at the highest corner of its footprint; a stone plinth fills the gap
  down to the terrain.
- Rotation in 90 degree steps. Rotation matters for cottages (door), chapel and multi-cell
  buildings.
- Trees and rocks are part of the island and cast shadows; they cannot be removed.

## Packs and thresholds

- A pack is a themed set of buildings. Each island has a pack table. At the start and at every
  reached threshold the player chooses one of two packs drawn from the table with the run's
  `SimRng`. The chosen pack is added to the hand. The first offer comes only from the
  island's starter packs (Emberhollow: Hearth, Harvest, Village), so a run never opens with
  a hand that can only score in shade.
  A pack can be held back until a later week (`PackDef.from_week`): on Bellrock, Lark Fell
  and Cider Point the Larder (shade lovers) is offered from the third week on, when the
  island has something to stand behind (balance.md, "Changes after M7").
- Slice pack table (Emberhollow):

| Pack | Contents |
|---|---|
| Hearth | 4 cottages, 1 chapel |
| Harvest | 2 vineyards, 2 drying racks, 1 orchard |
| Larder | 2 cellars, 2 mushroom sheds, 1 cottage |
| Heights | 1 watchtower, 1 windmill, 2 cottages |
| Orchard Row | 2 orchards, 1 vineyard, 1 cellar |
| Village | 3 cottages, 1 drying rack, 1 mushroom shed |

- Thresholds: `t(1) = 20`, `t(k) = t(k-1) + 18 + 6 * (k - 1)` (20, 38, 62, 92, 128, 170,
  218). The island's season has 8 weeks; the eighth week has no threshold: it lasts until
  the hand is empty, so a strong season is never cut short.
  Islands may set their own curve where the default stalls the first week (`first / step /
  growth`): Firstlight Skerry 14 / 12 / 4, Hightide Isle 16 / 16 / 5, Rookstack 14 / 14 / 5,
  Willow Holm, Saltmeadow and Frostmere first 16, Longnight first 14 (balance.md). Island latitudes run from 45 (Bellrock) to 56 (Longnight);
  generated islands use 48.
- **Suns**: an island gives 1, 2 or 3 suns at three totals set per island (Emberhollow:
  150, 230, 300, tuned with the bot so one sun takes a decent run and three suns a very good
  one). One sun completes the island in the campaign.
- The run ends when the hand is empty below the next threshold, when no building in the hand
  fits anywhere, or when the last week's hand is placed. The end is a calm summary, never a
  "game over".

## Seasons (1.0)

| Season | Declination over the run | Feel | New in this season |
|---|---|---|---|
| Spring | -4 to +16 (sun climbs) | Shadows shorten: ground opens up | Beehives, glasshouse |
| Summer | +20 to +23 to +14 | High sun, short shadows, shade is rare | Sundial garden, fishing hut, lighthouse |
| Autumn | 0 to -20 (sun sinks) | Long golden shadows grow every week | Orchard, cellar, mushroom shed at their best |
| Winter | -20 to -23 to -16 | Low sun, everything shades; snow | Ice house |

## Campaign islands (1.0)

12 hand-shaped islands, 3 per season. Each island is data: a heightfield recipe (hills,
ridges, coast), trees and rocks, latitude, calendar, pack table, sun totals.

| # | Season | Island | Shape and lesson |
|---|---|---|---|
| 1 | Spring | Firstlight Skerry | Flat and small. Tutorial: cottages and the door |
| 2 | Spring | Willow Holm | A wooded rise in the middle shades the north |
| 3 | Spring | Bellrock | A rock spine east to west, south slopes are gold |
| 4 | Summer | Saltmeadow | Long flat shore, fishing huts |
| 5 | Summer | Hightide Isle | Two halves joined by a sand bar |
| 6 | Summer | Lark Fell | A tall hill; windmills want it, shade lovers hide behind it |
| 7 | Autumn | Emberhollow | A bowl valley under a western ridge (vertical slice island) |
| 8 | Autumn | Cider Point | A peninsula of orchards, little room |
| 9 | Autumn | Rookstack | Cliffs and sea stacks that throw long shade |
| 10 | Winter | Frostmere | A frozen lake in the middle, a frozen waterfall on the west ridge |
| 11 | Winter | Lantern Key | Thin island ring around a frozen lagoon, a lantern arch |
| 12 | Winter | Longnight | The lowest sun of the year, a crowded hilltop under the yule fir |

Spring tuning (bot, 8 seeds, greedy): Firstlight Skerry 5 weeks, goals 90 / 135 / 165 (first sun kept low: the autoplay player, which turns and moves like a person, scored 93 and 112);
Willow Holm 7 weeks, 110 / 195 / 250; Bellrock 8 weeks, 160 / 250 / 335. The spring
calendar starts on 10 March with 7 days per week, so the sun climbs every week.
Summer (from 20 May, 11 days per week): Saltmeadow 7 weeks, 140 / 205 / 260; Hightide Isle
8 weeks, 160 / 240 / 300; Lark Fell 8 weeks, 170 / 260 / 330. Autumn (from 22 September,
9 days per week): Emberhollow 150 / 230 / 300; Cider Point 7 weeks, 140 / 210 / 270;
Rookstack 8 weeks, starting two weeks later in the year, 200 / 270 / 300.
Winter (from 24 November, 9 days per week, running over the new year; Longnight from
6 December with 6 days per week, so it holds the solstice): Frostmere 7 weeks, 235 / 290 /
320; Lantern Key 8 weeks, starting one week later, 240 / 295 / 335; Longnight 8 weeks, 220 / 280 / 330. Winter has
no vineyard, orchard, beehives, glasshouse or sundial: the low sun cannot feed them. The
first Frostmere run tuning showed why goals alone are not enough: with an Ice harvest pack
of 2 ice houses and 2 cottages, 5 of 8 greedy runs stalled in the first week (score 12 to
26), because an ice house wants shade and an empty island has none. The pack now brings 3
cottages and a watchtower, the shade the ice houses need, and Frostmere's first week asks
16 instead of 20; then every seed won a sun, and the goals went up so one sun is a decent
run and three a very good one (bot: Frostmere 8 of 8 won a sun, 2 of 8 three suns;
Lantern Key 8 of 8, 2 of 8; Longnight 7 of 8, 0 of 8 - the last island is the hardest).
A content test now plays every starter pack alone with three greedy players and demands the
first week: it caught Saltmeadow's Harbour pack and Longnight's shade packs falling short
(the autoplay got stuck at 18 of 20 on Longnight), so Saltmeadow's first week asks 16 and
Longnight's 14.

Islands unlock in order; finishing an island (one sun) opens the next. Seasons unlock
together with their first island. Length: 12 islands x 20 to 40 minutes, with retries,
**5 to 8 hours** to see every island with one sun; 3 suns everywhere takes longer.
Measured (`tools\bot.cmd 8`, length model in docs/testing.md): 5.7 hours to one sun
everywhere, 16 to 33 minutes per island (Firstlight Skerry shortest; Hightide Isle,
Emberhollow and Longnight longest).

### The end of the campaign

The first sun on Longnight ends the year. The results' lead button becomes "The longest
night" and opens the finale: the player's own Longnight village from the yule fir outward,
the afternoon sinking to dusk while the windows and lanterns light, snow, the long blue
night, a bell, and the first sunrise of the new year; then the title, "The year has turned",
what the year held (islands with a sun, suns, buildings placed) and the credits, over its
own music. Any press skips to the title, the next returns to the menu. The campaign stays
open: every island can be replayed for more suns.

## Endless and daily (1.0)

- **Endless**: a generated island (same recipe system, seeded), the season cycles through
  the year (spring, summer, autumn, winter, spring...), thresholds keep growing, packs from the
  full table. Ends when stuck. Local best per season start.
- **Daily**: Endless with the seed of the UTC date, one counted attempt per day, Steam
  leaderboard per day (`findOrCreateLeaderboard`), friends and global views. Without Steam
  the board shows only the player's own score, labelled as offline and local (M6: never
  sample players a person could take for real ones).

How it plays (M5):

- **The island.** `IslandGenerator` shapes a 36x36 island from a seed with the campaign's
  recipe parts and four more (M6): bites (coves, bays and the pinch of a tombolo),
  channels (a river or a strait that cuts the land), a cliff side (a narrow shore ramp on
  one side) and a shore width. Each seed picks one of fourteen families: a wooded rise, a
  spine, twin isles, a tombolo (two isles on a sand bar), a bay, a spit, headlands
  (fingers of land), an atoll with its lagoon, a lake island, a river island, a cliff
  island, a bowl under a ridge, a tall fell and a main island with islets. Every family
  has its own size range, coves and a headland come by chance, the shore is wide or
  narrow, and the dressing is bare, open or wooded. Groves go on the gentle middle
  ground, pines on the heights, rocks on steep ground and the shore, and one landmark that
  suits the family stands where its ground is (`IslandSurvey.GROUNDS`: the cairn and the
  bell rock high, the stone ring and the cider mill flat, the willow on the meadow, the
  tide stone, the arch and the wreck on the shore); a second one (wreck, cairn, stone ring
  or tide stone) comes on 45 percent of the islands. `IslandSurvey` rejects a shape that
  would play badly: too little or too much land (300 to 560 cells), land at the map edge,
  scattered land (more than four real pieces, the largest under 45 percent, or scrap
  pieces under 8 cells over 4 percent of the land), fewer than 230 cottage spots, fewer
  than 14 fishing hut spots, no landmark spot, a landmark that blocks the land. The next
  attempt reshapes; the 24th is a plain rise. The camera starts facing the landmark,
  never into the sun unless clearly better. Names come from a list of 32 (`GEN_NAME_01`
  to `_32`).
- **The year.** A run starts in the chosen season at its equinox or solstice (latitude 48);
  every week is 30 days, every three weeks the season turns. The island changes with it:
  meadow, crowns, snow, ice on lakes, falling snow, light and window lamps, the cards'
  pictures. A banner names the new season and what it means for the light.
- **Packs.** The 13 packs of the full table, offered by season: vines and orchards spring
  to autumn, hives and glass spring and summer, the sundial garden summer, the ice house
  winter only. The first offer comes from four starters of the first season.
- **The end.** No last week: the run goes on until no building of the hand fits or the hand
  runs out below the next threshold. The results show the season and week reached and the
  best of runs that started in the same season. "New island" sails to a new island in the
  same first season.
- **Daily.** The island of the UTC day (`daily_yyyymmdd`, seed from the date, first season
  from the month in the north). One counted try: it counts when it ends, and also when the
  player starts another run while it is open (with the score it had). The score goes to
  the day's board once; when Steam cannot be reached it stays pending in the save and the
  menu sends it later. The endless screen shows the board in three views (top, around you,
  friends) and the time to the next island.
- **Where.** Main menu, "Endless and daily" (not in the demo): today's island on the left
  with its board, endless on the right with the four first seasons, each with its best,
  the island that will be built, "Another island" and "Set sail".

## Onboarding

No text walls. A hint is one short line with a glyph, shown in one fixed place (a small
panel at the bottom left, beside the hand, so the eye learns where to look), and it
disappears when the player does it. Each hint shows once per profile.

1. Pack choice: "Pick a pack. Its buildings join your hand."
2. First move: "Move to choose a spot. The fan on the ground is this building's shadow over
   the whole day."
3. Sun clock, after the player has moved the cursor a while: "Bright marks: hours in sun.
   Blue marks: hours in shade."
4. Rotate: shown when a cottage door faces away from morning: "Turn it with [R]."
5. After the third placement: "Watch a whole day with [Space]."
6. At the first threshold: "A week passes. The sun sits lower now."
7. First placement that cost a neighbour sun: "A cloud means a building would lose sun
   here." It shows after the click, when the loss badge is on screen, and the next
   placement closes it.

They live on Firstlight Skerry, the tutorial island; on every other island no hint shows.
Firstlight Skerry is a spring island, so the week hint speaks of spring: "The sun climbs
higher and the shadows grow shorter."

## Island select

Play opens a sea chart of the campaign: every island is a miniature painted from its real
heightfield with its landmark as a gold dot, under a soft wash of its season colour and the
season name, linked by a dotted route in campaign order. Closed islands carry a padlock
and cannot start. Arrows, the pad and the mouse move along the route; the page beside the
map shows the season and length, the island's lesson, its sun goals and the best result.
Starting an island while another run is open asks first. The map opens on the last island
played; the results screen of a won island offers "Next island".

## Landmarks

Each campaign island has one landmark: a hand-made feature that scores like terrain (it
casts shade and takes cells) and gives the island a face. Spring: the beacon cairn on
Firstlight Skerry (1x1), the great willow on Willow Holm (2x2, a big shade crown), the
bell rock on Bellrock (2x2, a crag on the spine). Summer: an old wreck on the south
beach of Saltmeadow (3x1), the tide stone on Hightide Isle's sand bar (1x1), a stone ring
on the top of Lark Fell (3x3). Autumn: the cider mill at the root of Cider Point (2x2) and
two sea stacks off Rookstack's western cliffs (a tall one, 1x1, and a rookery, 2x2), which
stand in the sea and throw long evening shade over the island. Emberhollow has none; its
ridge and pines are its face. Winter: the frozen falls on Frostmere's west ridge (3x2), the
lantern arch on Lantern Key's south shore (3x1, a shadow with a hole in it) and the yule
fir on top of Longnight's hill (1x1, the tallest thing on the island, so the hilltop is
crowded and shaded at once).

## UX and controls

| Action | Mouse and keyboard | Pad (Xbox names, Steam Input glyphs follow the device) |
|---|---|---|
| Move the cursor | Mouse over the island | Left stick (cell steps with acceleration) |
| Place | Left click | A |
| Rotate building | R or mouse wheel with Shift | X |
| Next / previous building in hand | Tab / Shift+Tab, or click a card | RB / LB |
| Scrub the viewing hour | , and . | LT / RT |
| Play the day (time-lapse) | Space | Y |
| Undo last placement | Ctrl+Z | View button |
| Orbit camera | Q / E, right drag | Right stick left and right |
| Zoom | Wheel | Right stick up and down |
| Pan | WASD, middle drag | Left stick pushes the view at the edge |
| Pause | Esc | Start / Menu |

- The camera is a three-quarter orbit around the island, 4 fixed headings with smooth easing
  between them, zoom between whole-island and close-up. North is marked on the island edge
  so morning and evening can be read.
- The HUD: score and the next threshold as a sun gauge (top centre), the week and date (top
  left), the hand as cards (bottom), the viewing hour as a small sun arc (bottom right), hints
  (bottom left), the selected building's name and wish above the hand, and a small glyph
  legend for rotate, day, undo and pause. Nothing else.
- The preview: shadow fan on the ground and on buildings (morning blue to evening amber), the
  sun clock ring around the cursor (16 marks, bright for lit, dim for shaded, marks outside the
  building's window faded), a floating result ("+7"), and red or gold badges over buildings the
  placement would change.
- Invalid spot: the ghost turns grey with a hatch pattern, a soft wooden tap on click, no popup.
- All menus work with mouse, keyboard and pad; focus always visible; every prompt shows the
  glyph of the last used device.

## Accessibility

- Colour-safe mode: the fan uses a lightness ramp (dark blue morning to pale evening); gains and losses also differ by icon (sun,
  cloud) and shape, never by red and green alone (on by default for shapes; colours switch to
  a blue/orange set).
- UI scale 80 to 150 percent; at the default 100 percent the smallest text is 26 px at
  1080p and 19 px at 800p (at 80 percent 21 px and 15 px) (Deck requirement:
  9 px, recommended 12 px [10]).
- Reduced effects: no camera easing, no build-up bounce, no sparkles, time-lapse runs only when
  asked, no automatic day replay at a new week.
- Full key and pad rebinding (pad: any button, stick direction or trigger); no time pressure; no hold inputs; one undo.
- No speech in the game, so subtitles are not needed; every important sound also has a
  visual event.

## Audio

- Music: four calm pieces (menu, island day, season end, and the finale: slower, with a
  bell on every chord), acoustic-like tones made by code.
- Ambience: sea on the shore, wind rising with zoom-out, birds by day, crickets at dusk during
  the time-lapse. Each season scales birds, crickets and wind (winter: few birds, no
  crickets, more wind).
- SFX for every action: cursor step (very soft), pick a card, rotate, place (by material: timber, stone, earth, cloth, leaves, hives, glass, ice - boots in
  snow, a stone thud and sawn ice blocks knocking),
  invalid, score tick (pitch follows the result), loss tick, threshold bell (it is also
  the week turn sound), pack open, undo, time-lapse start and end, UI hover, click, back.

## Settings

Graphics (quality preset Low, Steam Deck, High, Ultra; window mode; vsync; render scale; shadow
quality; SSAO; glow), audio (master, music, effects, ambience), controls (rebinding for keys and
pad, cursor speed, invert orbit), interface (language, UI scale, hint reset, show numbers on
preview, colour-safe, reduced effects). Defaults on Steam Deck: Steam Deck preset, full screen at the native 1280x800.

## Steam

- Achievements (16, M6, `Achievements` and `AchievementRules`): First light (place a
  building), A week of work (reach a new week), One sun and Three suns (on a campaign
  island), Spring, Summer, Autumn and Winter (one sun on every island of that season), The
  year turns (one sun on Longnight), Every sun (three suns on all twelve islands), Bright
  idea (one placement worth +20 or more), Deep shade (a mushroom shed with full points in
  summer), Harbour light (a lighthouse that counts four fishing huts), A hundred roofs (100
  buildings placed), Today's island (finish a daily try), A whole year (week 13 of an
  endless or daily run). The save is the record: a save that earned one while Steam was
  not running, or a demo save carried over, hands them out at the next start.
- Rich presence (M6, `RichPresence`, `ci/steam/rich_presence.vdf`): "At the harbour,
  choosing an island", "Building Emberhollow, autumn, week 3", "Building an endless
  island, winter, week 9", "Building today's island, summer, week 2", in English and Slovak.
- Steam Cloud through Auto-Cloud on the save folder.
- Steam Input: the pad actions above are Godot actions; the action manifest
  `ci/steam/game_actions.vdf` (two action sets, Menu and Island) names them for the Steam
  Input configurator, and the Deck uses the gamepad template mapped to them.

## Demo content

Firstlight Skerry, Willow Holm and Emberhollow (the hook shot season), no endless, no daily.
Saves carry into the full game. In the demo (M6, `Islands.DEMO`, `Islands.demo_only`) the
three islands follow each other (a sun on Willow Holm opens Emberhollow), the other nine
show "In the full game" on the map, and after Emberhollow the results offer "Get the full
game", which opens the store page in the overlay.

## What is NOT in 1.0

Multiplayer, level editor, mod tools, sandbox mode, building upgrades, resources or economy,
people walking around, weather that changes scoring, mobile and macOS builds, voice acting,
photo mode (the time-lapse is the photo moment; a screenshot key uses Steam's own).

## Sources

1. ISLANDERS, Wikipedia: https://en.wikipedia.org/wiki/Islanders_(video_game)
2. PC Gamer, Townscaper's developer on its radically casual design:
   https://www.pcgamer.com/townscapers-developer-on-how-its-radically-casual-design-is-inspiring-a-new-wave-of-low-stress-builders-to-adapt-the-blueprint
3. Game Developer, How Townscaper works:
   https://www.gamedeveloper.com/game-platforms/how-townscaper-works-a-story-four-games-in-the-making
4. 80.lv, How Dorfromantik expands its cozy world through minimalist design:
   https://80.lv/articles/how-dorfromantik-expands-its-cozy-world-through-minimalist-design
5. Shacknews, Dorfromantik review (scoring of matched edges, quests refill the stack):
   https://www.shacknews.com/article/130138/dorfromantik-review-peaceful-puzzler-that-makes-you-feel-right-at-home
6. Film Stories, Dorfromantik review (undo):
   https://filmstories.co.uk/reviews/dorfromantik-review-tile-based-relaxation-game-really-pops/
7. GamingOnLinux, Dorfromantik controller upgrades for the Steam Deck:
   https://www.gamingonlinux.com/2022/03/dorfromantik-gets-controller-upgrades-for-the-steam-deck/
8. 80.lv, Tiny Glade developers interview:
   https://80.lv/articles/exclusive-tiny-glade-developers-discuss-bevy-proceduralism-publishers-cozy-games
9. NOAA, General solar position calculations: https://gml.noaa.gov/grad/solcalc/solareqns.PDF
10. Steamworks, Steam Deck compatibility review: https://partner.steamgames.com/doc/steamdeck/compat

# Art bible

The look sells the game: a tiny island in real light, where a shadow is something you want
to watch. Everything is our own, made by Blender scripts (`art/blender`), texture and sound
scripts (`art/textures`, `art/audio`) and shaders. No asset from another game or pack.

## The picture in one line

A warm, hand-made model village on a small island, seen in late afternoon sun: chalky walls,
terracotta and slate roofs, deep blue sea, long violet shadows, gold rim light.

## Palette

Value first (the scene must read in grey), hue second (Dorfromantik's rule, see gdd.md [4]).

| Name | Hex | Use |
|---|---|---|
| Lime wash | `#F3E9D6` | House walls, UI paper |
| Sun gold | `#F2B33D` | Sun, score, focus, lit marks |
| Ember | `#E0743A` | Evening fan, warm accents, chapel roof trim |
| Terracotta | `#B9573A` | Roof tiles |
| Slate | `#4E5866` | Slate roofs, tower cap |
| Oak | `#8A5A36` | Timber, racks, sails |
| Stone | `#B3A796` | Plinths, tower, rocks |
| Moss | `#6F8B47` | Grass in light |
| Olive shade | `#3F5634` | Grass in shade, tree crowns dark side |
| Vine | `#7B8F3A` / grape `#5A2E4E` | Vineyard rows |
| Autumn leaf | `#C8842E` / `#A94A2A` | Autumn crowns |
| Sand | `#DCC79A` | Beach |
| Shallow sea | `#3E9C98` | Water near shore |
| Deep sea | `#17485A` | Open water |
| Shade blue | `#41557F` | Shadow tint, morning fan, cool UI accents |
| Dusk violet | `#5A4775` | Long shadows at dusk, sky at the horizon |
| Ink | `#2A221E` | UI text, outlines on cards |
| Loss | `#C2433A` + cloud icon | Losses in preview (always with icon) |
| Gain | `#E9B640` + sun icon | Gains in preview (always with icon) |

Colour-safe mode swaps loss to `#3F6FD8` and gain to `#F09A2E` and keeps the icons.

## Shape language

- Soft boxes: every edge bevelled (0.02 to 0.04 units), nothing razor sharp. Roofs overhang.
- Tall and thin is special: only landmarks are tall. Everything else stays under 1.3 units, so a
  tall silhouette always means "long shadow".
- Silhouettes differ by type at whole-island zoom: cottage (gable, chimney), vineyard (striped
  rows), racks (A-frames with cloth), orchard (four round crowns), cellar (grass mound with a
  stone arch), mushroom shed (low dark hut with a round door), watchtower (square stone shaft,
  wooden crown), windmill (white tapered body, four sails), chapel (nave and spire).
- Each type has 2 to 3 variants chosen by cell hash (roof colour, chimney side, window count),
  never a pure recolour of the same mesh.

## Lighting by time of day (autumn, the slice season)

| Viewing hour | Sun elevation (week 1) | Sun colour | Sky top / horizon | Ambient | Notes |
|---|---|---|---|---|---|
| Sunrise | 3 degrees | `#FFB36B` | `#6F87B8` / `#F4B27C` | cool, 0.35 | Long blue shadows, mist on water |
| Morning | 20 degrees | `#FFE1B0` | `#7CA6D8` / `#E9D6BC` | 0.45 | |
| Noon | 44 degrees | `#FFF3DE` | `#6EA2DA` / `#D8E3EA` | 0.55 | Shortest shadows, flattest picture |
| 15:00 (default) | 33 degrees | `#FFD99A` | `#6E9BD0` / `#F0D2A6` | 0.5 | The hero light |
| Evening | 10 degrees | `#FF9F5A` | `#5D74A8` / `#F29B66` | 0.4 | Gold rims, violet shadows |
| Sunset | 3 degrees | `#FF7B45` | `#4A5888` / `#E77B55` | 0.3 | Windows glow warm |

Seasons shift the same table: spring greener and cooler, summer whiter sun and short shadows,
autumn gold crowns and warmer light, winter pale sun, snow on roofs, blue ambient. The
default hour is 15:00 unless the sun sets early: then it is 55 percent of the way from noon
to sunset (a December island rests near 14:00 in low gold light, not in its sunset).

### Season looks (`src/data/seasons.gd`)

One table drives the meadow (moss, straw, lush and dry grass, russet and litter, wild
flowers), the tree crowns (repaint mix and three crown colours, blossom specks) and the
light (sun tint and share, sky tint and share, both fading out towards sunrise and sunset
so dawn stays warm in every season).

| Season | Meadow | Crowns | Light |
|---|---|---|---|
| Spring | Fresh moss green, little straw, no russet, many white and pink flowers | Fresh green, about one tree in three in white or pink blossom | Sun a little cooler, sky a little cleaner blue |
| Summer | Drier: more straw, a touch of russet, olive litter | Deep green, no blossom | A whiter sun, a deeper blue sky |
| Autumn | The slice look: straw, russet and leaf litter | Gold, red and orange as modelled | The slice look |
| Winter (the great willow wears its bare twin, `landmark_great_willow_winter`: limbs, arching frosted branches and a curtain of ochre and rimed twigs, swapped by `IslandNature`) | Snow over everything that faces up (drifts, grass tips through it, less under pines, glints), frozen lakes | Bare brown-grey crowns, pines dark under snow | Low warm sun, long blue shadows (shade lit by a cool blue instead of only the sky), windows glow 1.6x at dusk, snowfall |

The table also carries the shade tint and share, the window glow scale, the snow amount and
the ambience (birds, crickets, wind). Snow is a view effect only: the model shader lays it
on faces whose world normal points up (never on glass), the terrain shader by slope above
the tide line, and the ice view puts a sheet with cracks and drift over water the sea
cannot reach (`IceView.lake_cells`).

### Winter buildings and landmarks

Ice house: three ways to keep lake ice into summer - a turf dome over a buried chamber
with a stone portal, a corbelled beehive dome of stone courses with a thatched cap, and a
stone ice barn with a louvred vent. Every variant has sawn ice blocks (`ice_block`) by the
door, one a sled, one an ice saw. Landmarks: the frozen falls on Frostmere (a layered
crag with a curtain of icicles and a frozen pool), the lantern arch on Lantern Key (a rock
span on two piers hung with five iron lanterns whose lit lenses glow at dusk) and the yule
fir on Longnight (a great fir in seven tiers with small lanterns at the bough tips and a
gold star).

### Summer and autumn buildings and landmarks

Fishing hut: a tarred plank hut with a painted door, nets on a rack, floats, pots or an
upturned boat. Lighthouse: banded or plain stone tower, iron gallery, a lantern room of
`lantern_glass` that glows at dusk. Sundial garden: clipped hedges, gravel, flower beds,
a bronze dial on a baluster. Landmarks: the half-sunk wreck (wet wood, ribs, broken mast),
the tide stone with its mooring ring, the stone ring of six menhirs and a cairn, the round
cider mill with a thatched cone, and two sea stacks with guano ledges, one with rooks'
nests. The stacks stand on the sea bed.

### Spring buildings and landmarks

Beehives: straw skeps or painted box hives on a trestle with flower clumps. Glasshouse:
clear glass (`glass_clear`, catches the evening glow) on a low brick or stone wall with
plants against the panes; one variant has a potting shed. The landmarks are the
islands' faces: a dry-stone beacon cairn with an ember basket, a great willow with
hanging strands and a swing, a weathered bell rock with a timber bell frame and steps.

## Materials

- Walls: lime wash with low-frequency dirt at the base, roughness 0.85.
- Roof tiles: terracotta with tile rows in the mesh (not a flat texture), roughness 0.7.
- Slate: dark blue grey, slightly glossy (0.55).
- Timber: oak with grain texture, roughness 0.75.
- Stone: plinths and the tower with block geometry, roughness 0.9.
- Ground: see "Ground" below.
- Textures are 512 px tiling maps from `art/textures/build_textures.py` (value noise and
  shapes), committed as PNG with their generating script.
- All models (buildings, trees, rocks, props, villagers, the boat) share one shader
  (`src/world/shaders/model.gdshader`): each named material becomes vertex colour (albedo,
  roughness) and a detail layer in a texture array, so a model is one draw call. Window glass
  and foliage are flags on the vertices (lamp glow at dusk, rim and back light on leaves).
  Clear glass (`glass_clear`, `lantern_glass`) is the exception: a second surface with
  `glass.gdshader`, see-through in the middle of a pane and bright at grazing angles.

## Ground

The island must look hand-made at every zoom, never a flat lawn. Layers in
`src/world/shaders/terrain.gdshader`, bottom to top:

- Meadow: moss grass, straw-gold dry patches (more on high ground), lush green in hollows,
  russet autumn patches, wild flower specks in meadow patches, fallen leaves under the round
  trees and needles under the pines.
- Shore: a beach whose width wanders, shingle where it is narrow, a drift line, a darker grass
  lip where the turf meets the sand, wet sand at the water. The sea bed falls away from the
  coast (view only), so the water runs from clear shallows to deep blue.
- Slopes: bare earth on the shoulder, layered rock where it is steep.
- Village: the game treads footpaths between the buildings (a tree of links from doorstep to
  doorstep, routed around buildings, trees and slopes), trodden yards around each building and
  soft contact shade at the walls and tree trunks. The player only picks spot and facing; the
  village grows the rest (Townscaper's rule, gdd.md).
- Dressing (instanced, no shadows): grass tufts, wild flowers in patches, bushes near trees and
  on slopes, pebbles on slopes, near rocks and on the beach, driftwood on the sand, low boulders
  half in the water along the coast. Dressing under a building or on a path disappears and
  comes back on undo.

Rule for everything above: it is view only and never scored, so it stays low or lies on
sea cells, and it casts no shadow; nothing unscored may shade a spot the player can build on.

## Seating the buildings

A building never stands on a bare slab. Where the ground falls away it stands on a coursed
stone foundation that hugs its footprint; fields (vineyard, orchard, racks) stand on a
terrace with a stone wall and a turf top. Around it the ground is trodden, with contact shade
at the walls. Yard props stand in the margin of the building's own cells, never on a
neighbour's spot: laundry lines, woodpiles, vegetable beds, picket fences, barrels, benches,
sacks (`src/world/yard_props.gd`, models in `art/blender/props.py`).

## Water

A plane shader. The colour follows the real depth over the sea bed: clear and pale over the
sand (the bed shows through, caustic light plays on it), teal over the shelf, deep blue
further out. Shore foam is a ragged band whose width wanders along the coast, with wave lines
that run in and fade, broken up by noise so no stretch of shore looks like the next. Small
normal ripples, sun glitter, reflection of the sky colour. The sea must catch the sun path in
the evening.

## VFX

- Build-up: a building rises from the plinth with a short ease (0.35 s), dust puffs at the base.
- Score: small gold sparks rise from probes that are lit when the result is positive.
- Loss: a small grey cloud puff over a building that loses points.
- Week turn: the day plays in 3 s (time-lapse), leaves drift (autumn).
- Ambient: thin smoke from every cottage chimney (one particle system), gulls circling the
  tallest landmark with a wing beat now and then, villagers walking the footpaths and resting
  at the doors, a fishing boat sailing slow rounds off the coast, windmill sails turning, sea
  foam and caustics.
- All of it off with "Reduced effects" (the boat stays moored) and off on the Low preset.

## Preview fan (the hook)

The fan is the game's signature and must read at a glance on grass, sand and rock, at
1280x800 too, and must never look like fog or a rendering fault. It is drawn from the scored
boxes, so it shows exactly what the score uses (`src/world/preview/shadow_fan.gd`).

- Fill: every ground point the building would shade at any of the 16 sun samples takes a cool
  shade-blue tint (`#6B80D1` multiply), deeper with the number of samples: the darkest ground
  is in shade all day.
- Outlines: every second sample's shadow is outlined in its hour's colour, morning blue
  `#4F86FF` through midday gold `#FFD84A` to evening ember `#FF5A2A`, leaned 6 percent
  toward warm paper so they read as paint. Each outline is a soft brush stroke: a dark
  wash under it (so it separates from any ground), a faint glow of its own colour and a
  core with soft edges, round joins and round caps (`Line2D` with an alpha profile across
  the width, drawn at 1024 px over the 26-unit fan area). A touch of emission keeps it
  readable in shade and at dusk; never a hard neon line.
- Neighbours: every building the placement changes gets a ring on the ground in gain gold or
  loss red (colour-safe palette applies) and its badge with sun or cloud icon and the points.

## Camera

The default view and the results view frame the whole island as large as it fits between the
HUD margins (top margin leaves the score card free), centred in the free band. The fit uses
the real outline of the land (hull of the land cells plus a little foam), not a circle, and
the pitch runs from 33 degrees close up to 42 degrees at the whole-island view: a lower far
pitch makes the island taller on screen, so it fits larger and facades read. The player
zooms from there.

## Typography

- Headings: **Young Serif** (SIL OFL 1.1), a warm old-style serif for titles and big numbers.
- Text and UI: **Figtree** (SIL OFL 1.1), clean and friendly, readable at 16 px on 800p.
- License files next to the fonts in `assets/fonts/`.
- Smallest size: 24 px at 1080p (16 px at 800p).

## UI style and motion

- Paper cards: lime wash panels with soft shadow, 14 px radius, ink text, gold focus ring.
- HUD floats over the world; no full-width bars. Large calm margins.
- Motion: cards slide up 0.25 s ease-out, focus scales 1.04, score number rolls, threshold
  gauge fills like light. Everything respects reduced motion.
- Icons drawn by code (sun, moon, cloud, building silhouettes rendered from the models).

## Audio direction

Warm and close: wood, stone, cloth, bells, sea. Score sounds are pitched to a pentatonic
scale so many placements in a row sound like a melody. Music is sparse plucked strings and
soft pads made by code (`art/audio/build_audio.py`). Ambience follows the camera and the
time of day.

## Reference games for screenshot review

| Game | Compare |
|---|---|
| ISLANDERS | HUD density (how little), readability of building types at whole-island zoom, placement preview clarity |
| Townscaper | Water and shore colour, soft bevelled shapes, charm of small buildings |
| Dorfromantik | Value structure in grey, how the main menu shows the world, card and pack UI |
| Tiny Glade | Light: warm sun, bounce, shadow softness, satisfaction of a piece being built |

## Screenshot checklist

Judge each at 1920x1080 and 1280x800:

1. Grey test: convert to greyscale; can you tell the building types and the shadows apart?
2. Does the light have a direction and a colour? Are the shadows tinted, not black?
3. Is the water alive (depth gradient, foam, glitter)?
4. Is every UI element there for a decision? Anything overlapping or clipped at 800p?
5. Is the preview readable without the numbers?
6. Text 16 px or bigger at 800p, focus visible, glyphs right for the device.
7. Would this stop someone scrolling past 50 capsules? Name the weakest part, fix it.

## Review log

### 2026-12-22, M1 self-review against ISLANDERS, Townscaper, Tiny Glade, Dorfromantik

Shots of the same moments before and after: `tools\review.cmd <label> [WxH]` writes the
showcase island from fixed views to `out/review/<label>/` (overview, evening, preview on grass
and on sand, close-up, east coast close-up).

| Finding | Fix |
|---|---|
| Island read as a flat green disc with uniform lawn | Ground layers above, paths, yards, dressing, boulders, lower camera pitch |
| Shadow fan looked like pale fog stripes | New fan language: shade fill, hour-coloured outlines, neighbour rings |
| Foam one white band of constant width | Depth-true sea bed, wandering ragged foam, wave lines, caustics |
| Boxy dark plinths | Coursed stone foundations hugging the footprint, turf terraces, yards, props |
| No life | Chimney smoke, gulls, villagers on paths, a boat, laundry |
| Camera too close, island cut off | Fit-the-island framing for the default and results views |
| 797 draw calls | One model shader, instanced nature and props: 365 with all of the above |

Still weakest after the round: buildings are small at whole-island zoom on 1280x800 (the
island is 30 cells), the first weeks show a mostly empty meadow by design, and the HUD hint
banner covers the island's lower middle while it is shown.

### 2026-12-22, director's notes on the slice

| Finding | Fix |
|---|---|
| The hint banner covered the lower middle of the island | Hints sit in the bottom-left corner above the control glyphs, where the sea is at the framed view; they wrap at 500 px and fade while the pointer is over them |
| Fan outlines were thin neon lines that read like a debug tool | Soft brush strokes: dark wash, faint glow, soft-edged core with round joins, paint-leaning colours, less emission |
| Buildings small at whole-island zoom on 1280x800 | Framing fits the land outline instead of a padded circle and the far pitch dropped from 50 to 42 degrees: the island is about 20 percent larger on screen |

### 2026-12-22, M2 spring islands (tour shots at 1280x800)

| Finding | Fix or status |
|---|---|
| The menu's own hint bar showed through under the season map | Hidden while the map is open |
| Spring islands bunched at the left edge and the route crossed a marker | Spread along a zigzag; the summer column stays free for M3 |
| The three spring islands must not read as recolours | Firstlight is a low skerry with a beach tail, Willow Holm a round wooded rise with a wide sand rim, Bellrock a long east-west spine; each has its own landmark |
| Landmarks read small at whole-island zoom (the cairn most) | Fixed in M4 step 0: the beacon cairn and the rookery were enlarged together with their scoring boxes |
| Glass reads opaque (the model shader has no transparency) | Fixed in M4 step 0: clear glass is its own surface with a glass shader (fresnel alpha, low roughness, glows at dusk) |

### 2026-12-22, director's notes on M2 and M3

| Finding | Fix |
|---|---|
| A press during a scene fade was dropped | The router buffers presses while a scene loads and replays them once the new screen accepts input (`InputBuffer`, `accepts_input()`); the autoplay no longer waits for fades |
| Glass is opaque | `ModelBaker` splits each model into a solid surface and a clear glass surface (`glass_clear`, `lantern_glass`) drawn with `glass.gdshader`; the lighthouse lamp has a brass pedestal and a ribbed lit lens inside |
| Landmarks small at whole-island zoom | Beacon cairn taller and wider with a burning ember basket that smokes; rookery stack reshaped as a tall stack with a cap and nests instead of a flat table, boxes resized with them |
| Rookstack's stacks at the screen edge | The camera frames every corner of every landmark box with room around it, foot in the sea included, not only the top centre |
| Huge yellow placement ellipse on Rookstack | The floating reach torus is gone; reach shows as a dashed gold circle painted on the ground under the fan |
| "+7" floating beside the score panel | A tall building's own result badge sits at most 1.5 above its base, below the top of the screen |
| `summer_buildings.py` copied `tile_roof` | Shared from `building_parts.py` (with a thickness parameter); `ring` is shared from `kit.py` by every script |

### 2026-12-22, M4 winter (tour shots at 1280x800 and 1920x1080)

| Finding | Fix or status |
|---|---|
| Winter read pink and lavender, not white: the view rested at 15:00, which on a December island is the sunset | The resting hour is mid-afternoon but at most 55 percent of the way from noon to sunset, so winter islands rest in low gold light; sun tint gold, shade a stronger blue |
| Grass tufts and 3D flowers poked dark specks through the snow everywhere | The season look carries a grass share (winter 0.3) and no flowers stand in winter |
| The yule fir sat under the score card | Framing keeps every landmark point out from under the score card (`CameraRig.keep_clear`); a test checks it on Longnight |
| Map miniatures of the winter islands were green | Miniatures take the season's snow and show frozen lakes |
| The frozen falls on the north crag were hidden behind the card and read as a white blob | Moved to the west ridge facing the camera; still small at whole-island zoom (open) |
| Yule fir lights did not read at night | Bigger lit lenses on the bough tips and a bigger star |
| Lantern Key's lagoon freezes, the lesson said "open to the sea" | The lesson names a frozen lagoon; the east cove stays open sea |

### 2026-12-23, director's notes on M4 and M5 generated islands (1280x800)

| Finding | Fix or status |
|---|---|
| Frostmere's lake read as a blue camouflage blotch | The ice sheet knows each point's distance to the bank (`IceView.bank_distances`): pale milky ice and snow drifted at the bank, dark clear ice in the middle with main and hair cracks, bubbles near the bank, wind-combed snow streaks, a polished sheen and glints of the low sun. Reads as ice at play zoom; at whole-island zoom the middle is still darker than real ice (open) |
| Longnight at rest looked lavender | Daylight is relative to the day's own noon height (`SkyRig.FULL_DAY_SHARE`), so a December noon is full day; winter sun and sky tints are stronger and windows keep a lamp glow by day. Snow reads white with blue shadows |
| The ice house card showed green turf | Thumbnails are rendered per season (one pass for all buildings) and turf (`mound`, `roof_moss`) holds snow on steep sides, so the dome is white in the world and on its card |
| Frozen falls small at whole-island zoom | Rebuilt three cells wide and 2.8 high with a 17-icicle curtain, a second fringe and pillars; footprint 3x2 |
| Great willow green in the snow (generated winter islands) | The willow follows the season in one colour (`Materials.PLAIN_CROWNS`): bare in winter, never in blossom |
| Autumn willow read as one flat gold mass (director, 2026-12-23) | The willow's crown is shaded as leaf clumps (cellular noise in world space, `model.gdshader` `willow_clumps`): each clump mixes the season's willow colour and accent, with its own brightness and darker creases; in autumn gold and amber with about one clump in seven still green (`willow_green` in seasons.gd) |
| Generated islands: round blobs, round ponds with a sand ring, a knife-edge ridge | More relief on every family, lakes from two hollows (a waist), wider and lower ridges. Still mostly rounded outlines with wide beaches; they stand next to the campaign islands but are plainer (open) |

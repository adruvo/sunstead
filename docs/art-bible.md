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
autumn gold crowns and warmer light, winter pale sun, snow on roofs, blue ambient.

## Materials

- Walls: lime wash with low-frequency dirt at the base, roughness 0.85.
- Roof tiles: terracotta with tile rows in the mesh (not a flat texture), roughness 0.7.
- Slate: dark blue grey, slightly glossy (0.55).
- Timber: oak with grain texture, roughness 0.75.
- Stone: plinths and the tower with block geometry, roughness 0.9.
- Grass: terrain splat with moss in light and olive in shade, grass detail noise; sand on the
  shore band; rock on slopes over 35 degrees.
- Textures are 512 px tiling maps from `art/textures/build_textures.py` (value noise and
  shapes), committed as PNG with their generating script.

## Water

A plane shader: depth from the baked island distance field gives shallow teal to deep blue,
soft shore foam lines that move in and out, small normal ripples, sun glitter (specular
sharpened), reflection of the sky colour. The sea must catch the sun path in the evening.

## VFX

- Build-up: a building rises from the plinth with a short ease (0.35 s), dust puffs at the base.
- Score: small gold sparks rise from probes that are lit when the result is positive.
- Loss: a small grey cloud puff over a building that loses points.
- Week turn: the day plays in 3 s (time-lapse), leaves drift (autumn).
- Ambient: smoke from chimneys, birds circling the tower, windmill sails turning, sea foam.
- All of it off or reduced with "Reduced effects".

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

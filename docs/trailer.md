# Trailer

The store trailer and the description loop are cut from real gameplay, recorded by the game
itself, so they can be made again after any change to the look.

## Make it

```
tools\trailer.cmd          record the shots with Movie Maker, then cut
tools\trailer.cmd cut      cut again from the last recording (out\trailer\raw.avi)
```

Needs ffmpeg with libx264, libvpx-vp9 and drawtext (any full build; `FFMPEG_BIN` points to
the executable when it is not on PATH) and `pip install pillow`. Recording takes about four
minutes in a window; nothing in it is real time, so a busy machine only makes it slower.

1. `tools/trailer.gd` (`-- --trailer`) runs under Godot's Movie Maker
   (`--write-movie out/trailer/raw.avi --fixed-fps 30`, MJPEG quality 0.95 from
   `project.godot`). It opens islands with saved greedy villages (`ToolIsland`), drives the
   real game (real mouse and key events through `AutoplayDriver` for placements) and writes
   `out/trailer/shots.json` with the first and last frame of each shot. The music bus is
   muted; the recording keeps the game's own sound effects and ambience.
2. `tools/trailer.py` cuts the film from those frames with one ffmpeg filter graph: shots
   trimmed to whole chords of `music_island` (70 beats a minute, a chord is 3.43 s) so every
   cut lands on a chord change, 0.3 s cross fades, the title cards, the end card, the island
   music under the game sound, and a limiter.

## Shots and cards

| Film time | Shot | Card (EN / SK) |
| --- | --- | --- |
| 0:00 | Emberhollow's showcase village with the HUD and a cottage in hand, then the day's time-lapse: shadows sweep the houses | "Sunlight is the score." / "Body ti dáva slnko."; "Every building casts a real shadow." / "Každá stavba vrhá skutočný tieň." |
| 0:10 | Willow Holm: three placements made by pointer and click, the fan following the pointer | "Cottages want sun. Cellars want shade." / "Chalupy chcú slnko. Pivnice chcú tieň."; "Read the shadow before you build." / "Najprv si prečítaj tieň, potom stavaj." |
| 0:21 | Lark Fell: the placement that ends a week, the bell, the banner and the new week's short day | "Every week, the sun moves." / "Každý týždeň sa slnko posunie." |
| 0:27 | Bellrock, Saltmeadow, Cider Point, Longnight: one village per season, the camera turning, hours passing | "Four seasons. Twelve islands." / "Štyri ročné obdobia. Dvanásť ostrovov."; "In winter the sun barely clears the hills." / "V zime sa slnko sotva vyšplhá nad kopce." |
| 0:41 | Lantern Key at dusk, the lamps coming on | none |
| 0:44 | A generated summer island with the HUD | "Endless islands. A new island every day." / "Nekonečné ostrovy. Každý deň nový ostrov." |
| 0:48 | Hightide Isle finished, seen whole while one day runs from sunrise to sunset | "From sunrise to sunset, every shadow counts." / "Od východu do západu slnka sa ráta každý tieň." |
| 0:55 | Willow Holm in autumn under the great willow (gold and amber leaf clumps), the camera easing back | End card for the last 4 s, from 0:57.7: logo, "Wishlist now on Steam" / "Pridaj si hru do zoznamu želaní na Steame", "Windows, Linux and Steam Deck" / "Windows, Linux a Steam Deck" |

The Slovak variant shows every English card with its Slovak line under it in gold; the end
card is in Slovak. `sunstead_trailer_sk.srt` holds the Slovak lines for an upload that takes
a subtitle file.

## Steam's guidance and how the cut meets it

From Steamworks "Trailers" (checked 2026-12-23): upload up to 1920x1080, 16:9, H.264 with
AAC, 30 or 60 fps, at least 5,000 kbps, 44.1 or 48 kHz stereo; viewers may have less than
10 seconds and may watch muted; the first trailer should be mostly gameplay seen by the
player with the HUD; Steam builds a 6 s micro trailer from the opening of the first trailer.

- The film opens on gameplay with the HUD in its first frame; no logo before the end card.
- Every card is text over the picture, so the film reads muted. The cards sit at 58 % of the
  height on a soft dark stripe, above the HUD's building line and hand bar.
- `tools/trailer.py` checks its own output with ffprobe and fails when the film is not
  1920x1080, 30 fps, 60 to 90 s, at least 5,000 kbps, and 48 kHz stereo AAC.

## Output

| File | What |
| --- | --- |
| `out/trailer/sunstead_trailer_en.mp4` | The trailer, English cards |
| `out/trailer/sunstead_trailer_sk.mp4` | The same with Slovak lines |
| `out/trailer/sunstead_trailer_sk.srt` | Slovak lines as subtitles |
| `out/trailer/sunstead_loop.webm` | 8 s seamless loop of the hook shot, 616 px wide (the store description column), 24 fps VP9 |
| `out/trailer/sunstead_loop.gif` | The same loop as a GIF, 480 px wide at 12 fps, so it stays a few megabytes |
| `out/trailer/contact_en.png` | A frame every two seconds of the EN trailer, for review |

`out/` is not in git. The recording and the cut are reproducible from the repository.

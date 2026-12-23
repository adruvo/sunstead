"""Cuts the Sunstead trailer from the Movie Maker recording (docs/trailer.md).

Input: out/trailer/raw.avi and out/trailer/shots.json, written by tools/trailer.gd.
Output in out/trailer/:
  sunstead_trailer_en.mp4   1920x1080, 30 fps, H.264 high, AAC 48 kHz stereo, EN cards
  sunstead_trailer_sk.mp4   the same with Slovak subtitles under every card
  sunstead_trailer_sk.srt   the Slovak lines as a subtitle file (for uploads that take one)
  sunstead_loop.webm        8 s seamless loop for the store description (616 px wide)
  sunstead_loop.gif         the same loop as an animated GIF
  contact_en.png            one frame every two seconds of the EN trailer, for review

The cut follows the island music: every shot lasts a whole number of chords of
music_island (70 beats a minute, four beats a chord), so the cuts land on chord changes.
Run: python tools/trailer.py (tools\\trailer.cmd records first). FFMPEG_BIN overrides
the ffmpeg executable; ffprobe is looked up next to it.
"""

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "out" / "trailer"
RAW = OUT / "raw.avi"
SHOTS = OUT / "shots.json"
FPS = 30
WIDTH, HEIGHT = 1920, 1080
CHORD = 4 * 60.0 / 70.0
FADE = 0.3
MUSIC = ROOT / "assets" / "audio" / "music_island.ogg"
TITLE_FONT = "assets/fonts/YoungSerif-Regular.ttf"
TEXT_FONT = "assets/fonts/Figtree-Variable.ttf"
LOGO = ROOT / "store" / "library_logo_1280x720.png"

# Shot name, seconds skipped at its start, length in chords.
CUT = [
    ("hook_day", 0.0, 3),
    ("placements", 0.0, 3),
    ("week_turn", 1.4, 2),
    ("season_bellrock", 0.3, 1),
    ("season_saltmeadow", 0.3, 1),
    ("season_cider_point", 0.3, 1),
    ("season_longnight", 0.3, 1),
    ("evening", 0.6, 1),
    ("endless", 0.3, 1),
    ("timelapse", 0.2, 2),
    ("final", 0.0, 2),
]

# Cards: start and end in seconds of the finished film, the English line, the Slovak line.
CARDS = [
    (0.6, 4.6, "Sunlight is the score.", "Body ti dáva slnko."),
    (5.2, 10.0, "Every building casts a real shadow.", "Každá stavba vrhá skutočný tieň."),
    (10.6, 15.4, "Cottages want sun. Cellars want shade.", "Chalupy chcú slnko. Pivnice chcú tieň."),
    (15.8, 20.4, "Read the shadow before you build.", "Najprv si prečítaj tieň, potom stavaj."),
    (21.0, 27.0, "Every week, the sun moves.", "Každý týždeň sa slnko posunie."),
    (27.8, 34.0, "Four seasons. Twelve islands.", "Štyri ročné obdobia. Dvanásť ostrovov."),
    (
        37.8,
        41.0,
        "In winter the sun barely clears the hills.",
        "V zime sa slnko sotva vyšplhá nad kopce.",
    ),
    (44.8, 47.9, "Endless islands. A new island every day.", "Nekonečné ostrovy. Každý deň nový ostrov."),
    (48.6, 54.2, "From sunrise to sunset, every shadow counts.", "Od východu do západu slnka sa ráta každý tieň."),
]
# The end card over the last four seconds of the closing shot: the logo, the call and the
# platforms.
END_FROM = 57.7
END_LINES = ("Wishlist now on Steam", "Windows, Linux and Steam Deck")
END_LINES_SK = ("Pridaj si hru do zoznamu želaní na Steame", "Windows, Linux a Steam Deck")
LOOP_SHOT = ("hook_day", 3.0, 8.0)
LOOP_WIDTH = 616
# The cards sit above the HUD's building line and hand bar (from 0.76 of the height down).
CARD_Y = 0.58
BAND_HEIGHT = 300


def tool(name):
    """ffmpeg or ffprobe: FFMPEG_BIN (and its folder), else PATH."""
    custom = os.environ.get("FFMPEG_BIN", "")
    if custom:
        path = Path(custom) if name == "ffmpeg" else Path(custom).with_name(name + Path(custom).suffix)
        if path.exists():
            return str(path)
    found = shutil.which(name)
    if not found:
        sys.exit(f"TRAILER: {name} not found; set FFMPEG_BIN to the ffmpeg executable")
    return found


def run(arguments):
    print("TRAILER ffmpeg:", " ".join(str(a) for a in arguments[:6]), "...")
    result = subprocess.run([str(a) for a in arguments], cwd=ROOT)
    if result.returncode != 0:
        sys.exit(f"TRAILER: ffmpeg failed with exit code {result.returncode}")


def shots():
    data = json.loads(SHOTS.read_text(encoding="utf-8"))
    return {shot["name"]: (shot["start"] / FPS, shot["end"] / FPS) for shot in data["shots"]}


def segments():
    """(start, end) in the recording of every piece of the cut; each has FADE extra at the
    end for the cross fade into the next one, except the last."""
    found = shots()
    pieces = []
    for index, (name, skip, chords) in enumerate(CUT):
        if name not in found:
            sys.exit(f"TRAILER: shot {name} is not in shots.json")
        start, end = found[name]
        length = chords * CHORD + (FADE if index < len(CUT) - 1 else 0.0)
        begin = start + skip
        if begin + length > end + 0.05:
            sys.exit(f"TRAILER: shot {name} is {end - begin:.2f} s, the cut wants {length:.2f} s")
        pieces.append((begin, begin + length))
    return pieces


def film_length():
    return sum(chords for _, _, chords in CUT) * CHORD


def band():
    """A soft dark stripe behind the cards, above the HUD's hand bar, so they read on any
    picture: darkest in the middle, fading out above and below."""
    path = OUT / "band.png"
    image = Image.new("RGBA", (WIDTH, BAND_HEIGHT), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    for y in range(BAND_HEIGHT):
        share = abs(y / (BAND_HEIGHT - 1) - 0.5) * 2.0
        alpha = int(120 * (1.0 - share * share))
        draw.line([(0, y), (WIDTH, y)], fill=(8, 14, 22, alpha))
    image.save(path)
    return path


def text_file(name, text):
    folder = OUT / "text"
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / f"{name}.txt"
    path.write_text(text, encoding="utf-8")
    return path.relative_to(ROOT).as_posix()


def fade(start, end):
    return (
        f"if(lt(t,{start:.2f}),0,if(lt(t,{start + 0.4:.2f}),(t-{start:.2f})/0.4,"
        f"if(lt(t,{end - 0.4:.2f}),1,if(lt(t,{end:.2f}),({end:.2f}-t)/0.4,0))))"
    )


def drawtext(file, font, size, y, start, end, colour="0xfbf3e4"):
    return (
        f"drawtext=fontfile={font}:textfile={file}:fontsize={size}:fontcolor={colour}"
        f":x=(w-text_w)/2:y={y}:shadowcolor=0x0a0f16@0.7:shadowx=0:shadowy=3"
        f":borderw=2:bordercolor=0x0a0f16@0.45:alpha='{fade(start, end)}'"
        f":enable='between(t,{start:.2f},{end:.2f})'"
    )


def graph(pieces, slovak):
    """The whole edit as one filter graph: trims, cross fades, cards, end card, sound."""
    lines = []
    for index, (start, end) in enumerate(pieces):
        lines.append(
            f"[0:v]trim=start={start:.4f}:end={end:.4f},setpts=PTS-STARTPTS,fps={FPS},"
            f"format=yuv420p[v{index}]"
        )
        lines.append(
            f"[0:a]atrim=start={start:.4f}:end={end:.4f},asetpts=PTS-STARTPTS,"
            f"aresample=48000[a{index}]"
        )
    video = "v0"
    audio = "a0"
    at = 0.0
    for index in range(1, len(pieces)):
        at += CUT[index - 1][2] * CHORD
        lines.append(
            f"[{video}][v{index}]xfade=transition=fade:duration={FADE}:offset={at:.4f}[vx{index}]"
        )
        lines.append(f"[{audio}][a{index}]acrossfade=d={FADE}:c1=tri:c2=tri[ax{index}]")
        video = f"vx{index}"
        audio = f"ax{index}"
    total = film_length()
    filters = []
    for number, (start, end, english, slovak_line) in enumerate(CARDS):
        file = text_file(f"card_{number}_en", english)
        filters.append(drawtext(file, TITLE_FONT, 64, f"h*{CARD_Y}", start, end))
        if slovak:
            file = text_file(f"card_{number}_sk", slovak_line)
            filters.append(
                drawtext(file, TEXT_FONT, 40, f"h*{CARD_Y}+86", start, end, "0xf2d48a")
            )
    card_times = "+".join(f"between(t,{s - 0.2:.2f},{e + 0.2:.2f})" for s, e, _, _ in CARDS)
    lines.append(f"[1:v]format=rgba[band]")
    lines.append(
        f"[{video}][band]overlay=x=0:y=H*{CARD_Y}-{BAND_HEIGHT // 2 - 60}"
        f":enable='{card_times}'[banded]"
    )
    lines.append(f"[banded]{','.join(filters)}[carded]")
    # End card: the picture darkens, the logo and two lines fade in.
    lines.append(
        f"[carded]drawbox=x=0:y=0:w=iw:h=ih:color=0x0a121c@0.45:t=fill"
        f":enable='gte(t,{END_FROM:.2f})'[dim]"
    )
    lines.append(
        f"[2:v]format=rgba,scale=1000:-1,fade=t=in:st={END_FROM:.2f}:d=0.8:alpha=1[logo]"
    )
    lines.append(f"[dim][logo]overlay=x=(W-w)/2:y=H*0.06:enable='gte(t,{END_FROM:.2f})'[logoed]")
    end_lines = END_LINES_SK if slovak else END_LINES
    first = text_file("end_call_sk" if slovak else "end_call", end_lines[0])
    second = text_file("end_platforms_sk" if slovak else "end_platforms", end_lines[1])
    lines.append(
        f"[logoed]{drawtext(first, TITLE_FONT, 72, 'h*0.66', END_FROM + 0.5, total + 1.0)},"
        f"{drawtext(second, TEXT_FONT, 40, 'h*0.66+104', END_FROM + 0.9, total + 1.0)},"
        f"fade=t=out:st={total - 0.6:.2f}:d=0.6[vout]"
    )
    # Sound: the island music under everything, the game's own sounds on top.
    lines.append(
        f"[3:a]atrim=0:{total:.3f},asetpts=PTS-STARTPTS,aresample=48000,"
        f"afade=t=in:d=0.4,afade=t=out:st={total - 3.0:.2f}:d=3.0,volume=0.9[music]"
    )
    lines.append(f"[{audio}]volume=0.8,afade=t=out:st={total - 2.0:.2f}:d=2.0[game]")
    lines.append(
        "[music][game]amix=inputs=2:duration=first:normalize=0,"
        "alimiter=limit=0.89,aformat=channel_layouts=stereo[aout]"
    )
    return ";\n".join(lines)


def cut(slovak):
    pieces = segments()
    script = OUT / ("graph_sk.txt" if slovak else "graph_en.txt")
    script.write_text(graph(pieces, slovak), encoding="utf-8")
    target = OUT / ("sunstead_trailer_sk.mp4" if slovak else "sunstead_trailer_en.mp4")
    run(
        [
            tool("ffmpeg"), "-y", "-v", "error",
            "-i", RAW,
            "-loop", "1", "-framerate", FPS, "-i", band(),
            "-loop", "1", "-framerate", FPS, "-i", LOGO,
            "-i", MUSIC,
            "-/filter_complex", script,
            "-map", "[vout]", "-map", "[aout]",
            "-t", f"{film_length():.3f}",
            "-c:v", "libx264", "-preset", "slow", "-crf", "16", "-profile:v", "high",
            "-pix_fmt", "yuv420p", "-r", FPS, "-g", FPS * 2,
            "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2",
            "-movflags", "+faststart",
            target,
        ]
    )
    return target


def subtitles():
    def stamp(seconds):
        whole = int(seconds)
        return f"{whole // 3600:02d}:{whole % 3600 // 60:02d}:{whole % 60:02d},{int((seconds - whole) * 1000):03d}"

    entries = [(s, e, sk) for s, e, _, sk in CARDS]
    entries.append((END_FROM + 0.5, film_length(), "\n".join(END_LINES_SK)))
    blocks = [f"{n}\n{stamp(s)} --> {stamp(e)}\n{text}\n" for n, (s, e, text) in enumerate(entries, 1)]
    (OUT / "sunstead_trailer_sk.srt").write_text("\n".join(blocks), encoding="utf-8")


def loop():
    """A seamless loop: the clip from LOOP start, its last second blended into its first."""
    name, skip, length = LOOP_SHOT
    start = shots()[name][0] + skip
    blend = 1.0
    height = LOOP_WIDTH * 9 // 16
    clip = (
        f"[0:v]trim=start={start:.3f}:end={start + length + blend:.3f},setpts=PTS-STARTPTS,"
        f"scale={LOOP_WIDTH}:{height}:flags=lanczos,split[body][head];"
        f"[head]trim=0:{blend},setpts=PTS-STARTPTS[first];"
        f"[body]trim={blend}:{length + blend},setpts=PTS-STARTPTS[rest];"
        f"[rest][first]xfade=transition=fade:duration={blend}:offset={length - blend:.3f},fps=24"
    )
    run(
        [
            tool("ffmpeg"), "-y", "-v", "error", "-i", RAW,
            "-filter_complex", clip + "[loop]", "-map", "[loop]", "-an",
            "-c:v", "libvpx-vp9", "-b:v", "0", "-crf", "30", "-row-mt", "1",
            "-pix_fmt", "yuv420p", OUT / "sunstead_loop.webm",
        ]
    )
    run(
        [
            tool("ffmpeg"), "-y", "-v", "error", "-i", OUT / "sunstead_loop.webm",
            "-filter_complex",
            "fps=12,scale=480:-1:flags=lanczos,split[a][b];"
            "[a]palettegen=max_colors=128:stats_mode=diff[p];"
            "[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle",
            "-loop", "0", OUT / "sunstead_loop.gif",
        ]
    )


def contact_sheet(film):
    run(
        [
            tool("ffmpeg"), "-y", "-v", "error", "-i", film,
            "-vf", "fps=0.5,scale=480:-1,tile=6x6:padding=4:color=0x101820",
            "-frames:v", "1", OUT / "contact_en.png",
        ]
    )


def check(film):
    probe = subprocess.run(
        [
            tool("ffprobe"), "-v", "error", "-show_entries",
            "stream=codec_name,width,height,r_frame_rate,sample_rate,channels:format=duration,bit_rate",
            "-of", "json", str(film),
        ],
        capture_output=True, text=True, check=True,
    )
    info = json.loads(probe.stdout)
    video = next(s for s in info["streams"] if s["codec_name"] == "h264")
    audio = next(s for s in info["streams"] if s["codec_name"] == "aac")
    duration = float(info["format"]["duration"])
    rate = int(info["format"]["bit_rate"]) // 1000
    problems = []
    if (video["width"], video["height"]) != (WIDTH, HEIGHT):
        problems.append("not 1920x1080")
    if video["r_frame_rate"] != f"{FPS}/1":
        problems.append(f"frame rate {video['r_frame_rate']}")
    if not 60.0 <= duration <= 90.0:
        problems.append(f"length {duration:.1f} s")
    if rate < 5000:
        problems.append(f"bit rate {rate} kbps")
    if audio["sample_rate"] != "48000" or audio["channels"] != 2:
        problems.append("audio not 48 kHz stereo")
    print(f"TRAILER {film.name}: {duration:.1f} s, {rate} kbps, {video['width']}x{video['height']}")
    return problems


def main():
    if not RAW.exists() or not SHOTS.exists():
        sys.exit("TRAILER: record first (tools\\trailer.cmd)")
    films = [cut(False), cut(True)]
    subtitles()
    loop()
    contact_sheet(films[0])
    problems = [f"{film.name}: {p}" for film in films for p in check(film)]
    if problems:
        sys.exit("TRAILER: " + "; ".join(problems))
    print("TRAILER OK:", ", ".join(str(f) for f in films))


if __name__ == "__main__":
    main()

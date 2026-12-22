"""Puts a folder of frames (out/autoplay/<size>_timelapse) into one picture to judge motion.

Usage: python tools/contact_sheet.py FOLDER OUT.png [columns]
"""

import os
import sys

from PIL import Image


def main():
    folder, out = sys.argv[1], sys.argv[2]
    columns = int(sys.argv[3]) if len(sys.argv) > 3 else 6
    names = sorted(n for n in os.listdir(folder) if n.endswith(".png"))
    if not names:
        raise SystemExit("no frames in " + folder)
    frames = [Image.open(os.path.join(folder, n)).convert("RGB") for n in names]
    width, height = frames[0].size
    scale = min(1.0, 2400 / (columns * width))
    tile = (int(width * scale), int(height * scale))
    rows = (len(frames) + columns - 1) // columns
    sheet = Image.new("RGB", (tile[0] * columns, tile[1] * rows), (20, 20, 20))
    for index, frame in enumerate(frames):
        sheet.paste(frame.resize(tile), ((index % columns) * tile[0], (index // columns) * tile[1]))
    sheet.save(out)
    print("contact sheet:", out, len(frames), "frames")


if __name__ == "__main__":
    main()

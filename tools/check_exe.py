"""Takes the icon and the version text out of an exported Windows build and compares them
with ours, so the logo of the engine never ships.

    python tools/check_exe.py build/windows/Sunstead.exe [where to save the icon.png]

Needs: pip install pefile pillow
"""

import io
import re
import struct
import sys
from pathlib import Path

import pefile
from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parent.parent
ICON = ROOT / "assets" / "icon" / "icon.png"
SIDES = (16, 32, 256)
# Mean difference of a colour channel, 0 to 255. Another picture is far above it.
CLOSE = 6.0


def resources(exe, kind):
    """All resources of a kind by their id."""
    result = {}
    for entry in exe.DIRECTORY_ENTRY_RESOURCE.entries:
        if entry.id != pefile.RESOURCE_TYPE[kind]:
            continue
        for item in entry.directory.entries:
            data = item.directory.entries[0].data.struct
            result[item.id] = exe.get_data(data.OffsetToData, data.Size)
    return result


def icons(exe):
    """Pictures of the first icon group by side."""
    images = resources(exe, "RT_ICON")
    group = next(iter(resources(exe, "RT_GROUP_ICON").values()))
    result = {}
    for index in range(struct.unpack_from("<H", group, 4)[0]):
        row = struct.unpack_from("<BBBBHHIH", group, 6 + index * 14)
        data = images[row[7]]
        head = struct.pack("<HHH", 0, 1, 1) + struct.pack("<BBBBHHII", *row[:7], 22)
        picture = Image.open(io.BytesIO(head + data)).convert("RGBA")
        result[picture.width] = picture
    return result


def difference(picture, side):
    """Both on black, so what is see-through does not count."""
    ours = Image.open(ICON).convert("RGBA").resize((side, side), Image.Resampling.LANCZOS)
    black = Image.new("RGBA", (side, side), (0, 0, 0, 255))
    pair = [Image.alpha_composite(black, one).convert("RGB") for one in (picture, ours)]
    return sum(ImageStat.Stat(ImageChops.difference(*pair)).mean) / 3


def texts(exe):
    result = {}
    for table in exe.FileInfo[0]:
        for block in getattr(table, "StringTable", []):
            for key, value in block.entries.items():
                result[key.decode()] = value.decode()
    return result


def main():
    exe = pefile.PE(sys.argv[1])
    problems = []
    found = icons(exe)
    for side in SIDES:
        if side not in found:
            problems.append(f"no icon of {side} pixels, only {sorted(found)}")
        elif difference(found[side], side) > CLOSE:
            problems.append(f"the icon of {side} pixels is not ours")
    if len(sys.argv) > 2 and found:
        found[max(found)].save(sys.argv[2])
    version = re.search(r'config/version="(.+)"', (ROOT / "project.godot").read_text("utf-8"))
    says = texts(exe)
    if not says.get("ProductName", "").startswith("Sunstead"):
        problems.append(f"product name is {says.get('ProductName')}")
    if not says.get("FileVersion", "").startswith(version.group(1)):
        problems.append(f"file version is {says.get('FileVersion')}, not {version.group(1)}")
    print(f"{sys.argv[1]}: icons {sorted(found)}, {says.get('ProductName')} {says.get('FileVersion')}")
    for problem in problems:
        print("EXE CHECK FAIL:", problem)
    sys.exit(1 if problems else 0)


main()

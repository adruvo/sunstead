"""Builds the landmarks of the winter islands into assets/models/winter_landmarks.glb.

Usage: blender -b --factory-startup -P art/blender/winter_landmarks.py -- assets/models

Each landmark is one object named landmark_<id> with its origin in the middle of its
footprint on the ground (src/data/landmarks.gd). The scored boxes there hug these shapes.
Snow is laid on by the model shader.
"""

import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import kit  # noqa: E402
from kit import Part, ring  # noqa: E402


def crag(part):
    """A broad crag of dark rock in layers, three cells wide, with a capstone set back from
    its south face. Big enough to read at whole-island zoom."""
    layers = [(0.25, 1.36, 0.8, 0.0), (0.66, 1.28, 0.76, 0.05), (1.06, 1.17, 0.71, -0.04), (1.46, 1.02, 0.65, 0.06),
              (1.86, 0.84, 0.56, -0.03)]
    for i, (y, rx, rz, shift) in enumerate(layers):
        name = "stone_dark" if i % 2 else "rock"
        part.blob((shift, y, -0.04), (rx, 0.34, rz), name, rings=6, sides=13, seed=i * 5 + 1, rough=0.15)
    for k, x, z, _ in ring(9, 1.0, phase=0.2):
        if z < 0.3:
            part.blob((x * 1.2, 0.75, z * 0.75), (0.26, 0.7, 0.2), "rock", rings=5, sides=8, seed=k + 9, rough=0.2)
    part.blob((0.05, 2.28, -0.2), (0.68, 0.4, 0.44), "rock", rings=6, sides=11, seed=17, rough=0.15)
    part.blob((0.15, 2.58, -0.24), (0.36, 0.18, 0.28), "stone_dark", rings=5, sides=9, seed=18, rough=0.12)


def icicle(part, x, z, top, length, radius):
    part.lathe([(radius, top), (radius * 0.8, top - length * 0.35), (radius * 0.35, top - length * 0.8),
                (0.0, top - length)], (x, z), "ice_block", sides=8)


def ice_fall(part):
    """The frozen waterfall: a wide curtain of icicles poured over the south face of the
    crag from its lip, a second fringe hanging from the ledge below, and pillars of ice
    swelling into a frozen pool at its foot."""
    for i in range(17):
        x = -0.8 + i * 0.1
        length = 0.8 + 0.55 * abs(math.sin(i * 1.7))
        top = 2.08 - 0.1 * abs(i - 8) / 8
        icicle(part, x, 0.74 + 0.03 * math.sin(i * 2.3), top, length, 0.06 + 0.025 * (i % 3) / 2)
    for i in range(11):
        x = -0.6 + i * 0.12
        icicle(part, x, 0.86, 1.12 + 0.05 * math.sin(i), 0.5 + 0.3 * abs(math.cos(i * 1.3)), 0.05)
    for i in range(9):
        x = -0.48 + i * 0.12
        part.blob((x, 0.62 + 0.3 * math.sin(i * 1.1) ** 2, 0.84), (0.08, 0.6, 0.07), "ice_block", rings=6,
                  sides=8, seed=i, rough=0.12)
    part.blob((0.0, 0.0, 0.78), (0.9, 0.07, 0.2), "ice_block", rings=4, sides=16, seed=4, rough=0.08)
    for i, x in enumerate((-0.55, -0.15, 0.25, 0.6)):
        part.blob((x, 0.1, 0.86), (0.13, 0.17, 0.1), "ice_block", rings=5, sides=8, seed=i + 30, rough=0.15)


def frozen_falls():
    part = Part("landmark_frozen_falls")
    crag(part)
    ice_fall(part)
    for i, (x, z) in enumerate(((-1.3, 0.62), (1.33, 0.55), (1.18, -0.8), (-1.2, -0.75))):
        part.blob((x, 0.07, z), (0.13, 0.11, 0.11), "rock", rings=4, sides=7, seed=i + 40, rough=0.2)
    return part.done()


def pier(part, cx, seed):
    """A column of weathered rock that leans a little into the arch."""
    for i in range(5):
        y = 0.1 + i * 0.26
        lean = (0.03 * i) * (1 if cx < 0 else -1)
        part.blob((cx + lean, y, 0.0), (0.3 - 0.015 * i, 0.2, 0.34 - 0.02 * i), "rock" if i % 2 else "stone_dark",
                  rings=5, sides=9, seed=seed + i, rough=0.18)


def lintel(part):
    """The span: a bridge of rock, thicker at the piers and thinnest over the middle."""
    for i in range(9):
        x = -1.2 + i * 0.3
        thick = 0.2 - 0.06 * math.cos((x / 1.2) * math.pi / 2) ** 2
        y = 1.48 + 0.05 * math.cos((x / 1.2) * math.pi / 2)
        part.blob((x, y, 0.0), (0.24, thick, 0.3), "rock" if i % 2 else "stone_dark", rings=5, sides=9,
                  seed=i + 50, rough=0.15)
    part.blob((0.0, 1.66, 0.0), (0.5, 0.07, 0.24), "moss", rings=4, sides=10, seed=61, rough=0.2)


def hanging_lantern(part, x, top, drop):
    """An iron lantern on a chain: a glass case with a lit lens inside and a little roof."""
    part.box((x - 0.006, top - drop, -0.006), (x + 0.006, top, 0.006), "iron", bevel=0.0)
    y = top - drop
    part.lathe([(0.045, y - 0.12), (0.045, y - 0.115), (0.0, y - 0.11)], (x, 0.0), "iron", sides=6)
    part.lathe([(0.026, y - 0.105), (0.034, y - 0.07), (0.0, y - 0.035)], (x, 0.0), "lamp_lens", sides=8)
    part.lathe([(0.04, y - 0.115), (0.04, y - 0.03)], (x, 0.0), "lantern_glass", sides=6)
    for i, lx, lz, _ in ring(6, 0.04, (x, 0.0)):
        part.box((lx - 0.004, y - 0.115, lz - 0.004), (lx + 0.004, y - 0.03, lz + 0.004), "iron", bevel=0.0)
    part.lathe([(0.05, y - 0.03), (0.0, y)], (x, 0.0), "iron", sides=6)


def lantern_arch():
    part = Part("landmark_lantern_arch")
    pier(part, -1.12, 1)
    pier(part, 1.12, 7)
    lintel(part)
    for x, drop in ((-0.45, 0.3), (0.0, 0.2), (0.45, 0.32)):
        hanging_lantern(part, x, 1.34, drop)
    for side in (-1, 1):
        x = side * 1.12
        part.lathe([(0.03, 1.2), (0.03, 1.3)], (x, 0.34), "iron", sides=6)
        hanging_lantern(part, x, 1.3, 0.02)
    for i, (x, z) in enumerate(((-1.3, 0.3), (1.35, -0.25), (0.6, 0.32))):
        part.blob((x, 0.04, z), (0.08, 0.06, 0.07), "rock", rings=4, sides=6, seed=i + 70, rough=0.2)
    return part.done()


def fir_tiers(part):
    """A great fir: tiers of drooping boughs that narrow to a spire."""
    tiers = [(0.35, 0.47, 0.78), (0.82, 0.41, 0.74), (1.28, 0.35, 0.7), (1.72, 0.3, 0.62), (2.12, 0.24, 0.56),
             (2.48, 0.16, 0.5), (2.8, 0.1, 0.42)]
    for index, (low, radius, height) in enumerate(tiers):
        profile = [(0.0, low - 0.03), (radius, low), (radius * 0.86, low + 0.06), (radius * 0.45, low + height * 0.55),
                   (0.0, low + height)]
        part.lathe(profile, (0.0, 0.0), "pine_needles", sides=14 + index, smooth=True)
    return tiers


def fir_lights(part, tiers):
    """Small lanterns hung along the bough tips, and a star of gold on the spire."""
    for index, (low, radius, _height) in enumerate(tiers[:-1]):
        count = max(3, int(radius * 14))
        for i, x, z, _ in ring(count, radius * 0.92, phase=index * 0.7):
            part.blob((x, low - 0.04, z), (0.048, 0.055, 0.048), "lamp_lens", rings=4, sides=7, seed=i, rough=0.0)
    top = tiers[-1][0] + tiers[-1][2]
    for k in range(5):
        angle = k * 72
        part.box((-0.012, top, -0.012), (0.012, top + 0.12, 0.012), "gold", bevel=0.004, turn=angle, tilt=72,
                 pivot=(0.0, top + 0.06, 0.0))
    part.blob((0.0, top + 0.06, 0.0), (0.075, 0.075, 0.075), "lamp_lens", rings=4, sides=8, seed=1, rough=0.0)


def yule_fir():
    part = Part("landmark_yule_fir")
    part.lathe([(0.11, 0.0), (0.09, 0.2), (0.075, 0.45)], (0.0, 0.0), "bark", sides=10)
    tiers = fir_tiers(part)
    fir_lights(part, tiers)
    for i, x, z, _ in ring(5, 0.36, phase=0.9):
        part.box((x - 0.05, 0.0, z - 0.03), (x + 0.05, 0.045, z + 0.03), "timber_dark", bevel=0.01, turn=i * 37)
    return part.done()


def main():
    kit.begin()
    for index, builder in enumerate([frozen_falls, lantern_arch, yule_fir]):
        obj = builder()
        obj.location = (index * 4.0, 0, 0)
    kit.export("winter_landmarks")


main()

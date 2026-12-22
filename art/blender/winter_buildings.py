"""Builds the winter building, the ice house (3 variants), into
assets/models/winter_buildings.glb.

Usage: blender -b --factory-startup -P art/blender/winter_buildings.py -- assets/models

Same local frame as art/blender/buildings.py: footprint from (0, 0) to (1, 1), front
facing +z (south). The scored boxes in src/data/buildings.gd hug these shapes: a mound
up to 0.38, the dome or roof up to 0.62 within 0.22..0.78, the vent up to 0.76.
Snow is not modelled: the model shader lays it on whatever faces up.
"""

import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import kit  # noqa: E402
from kit import Part, ring  # noqa: E402


def ice_blocks(part, x, z, rows):
    """Sawn lake ice stacked by the door, each block a little askew."""
    for row, count in enumerate(rows):
        for i in range(count):
            bx = x + i * 0.075 + row * 0.03
            y = row * 0.055
            part.box((bx, y, z), (bx + 0.068, y + 0.052, z + 0.07), "ice_block", bevel=0.008,
                     turn=(i * 7 + row * 11) % 13 - 6)


def sled(part, x, z):
    """A hand sled for hauling ice: two curled runners and a slatted bed."""
    for side in (0.0, 0.09):
        part.box((x, 0.0, z + side), (x + 0.2, 0.016, z + side + 0.014), "timber_dark", bevel=0.004)
        part.box((x + 0.19, 0.0, z + side), (x + 0.215, 0.05, z + side + 0.014), "timber_dark", bevel=0.004,
                 tilt=0.0, turn=0.0)
    for i in range(4):
        part.box((x + 0.02 + i * 0.045, 0.016, z - 0.005), (x + 0.055 + i * 0.045, 0.03, z + 0.11), "timber",
                 bevel=0.003)


def portal(part, door):
    """Stone jambs, a lintel and a low plank door in the south face of the mound."""
    for x in (0.38, 0.6):
        part.box((x, 0.0, 0.76), (x + 0.05, 0.27, 0.88), "stone", bevel=0.012)
    part.box((0.35, 0.26, 0.75), (0.68, 0.33, 0.89), "stone_dark", bevel=0.015)
    part.box((0.43, 0.0, 0.8), (0.6, 0.25, 0.82), door, bevel=0.006)
    part.box((0.56, 0.12, 0.818), (0.575, 0.135, 0.83), "iron", bevel=0.0)
    for y in (0.06, 0.18):
        part.box((0.44, y, 0.818), (0.59, y + 0.016, 0.826), "iron", bevel=0.0)


def turf_mound(part):
    """One smooth turf dome over the buried ice chamber."""
    profile = [(0.4, 0.0), (0.39, 0.1), (0.35, 0.25), (0.29, 0.38), (0.21, 0.49), (0.12, 0.57), (0.0, 0.6)]
    part.lathe(profile, (0.5, 0.5), "mound", sides=20)
    for i, x, z, _ in ring(7, 0.33, (0.5, 0.5), phase=0.4):
        if z < 0.7:
            part.blob((x, 0.05, z), (0.045, 0.035, 0.04), "rock", rings=4, sides=6, seed=i, rough=0.2)


def vent(part, cap):
    part.lathe([(0.075, 0.56), (0.07, 0.68), (0.09, 0.69), (0.09, 0.71)], (0.5, 0.5), "stone", sides=10)
    part.lathe([(0.1, 0.71), (0.0, 0.76)], (0.5, 0.5), cap, sides=10)


def beehive_dome(part):
    """Corbelled stone courses closing into a dome, each course a step in."""
    courses = 9
    for c in range(courses):
        y0 = c * 0.068
        share = c / courses
        r = 0.37 * (1.0 - share ** 1.8)
        r1 = 0.37 * (1.0 - ((c + 1) / courses) ** 1.8)
        stone = "stone" if c % 2 else "stone_warm"
        part.lathe([(r, y0), (max(r1, 0.08), y0 + 0.07)], (0.5, 0.5), stone, sides=18, smooth=False)


def ice_barn(part):
    part.box((0.16, 0.0, 0.16), (0.84, 0.36, 0.84), "stone_warm", bevel=0.02)
    for x in (0.16, 0.79):
        part.box((x, 0.0, 0.16), (x + 0.05, 0.37, 0.84), "stone_dark", bevel=0.012)
    part.lathe([(0.47, 0.35), (0.46, 0.37), (0.0, 0.62)], (0.5, 0.5), "roof_slate", sides=4, smooth=False, start=45)
    part.box((0.42, 0.55, 0.42), (0.58, 0.7, 0.58), "timber_dark", bevel=0.01)
    for y in (0.58, 0.62, 0.66):
        part.box((0.41, y, 0.41), (0.59, y + 0.012, 0.59), "timber", bevel=0.0)
    part.box((0.4, 0.7, 0.4), (0.6, 0.76, 0.6), "roof_slate", bevel=0.01)
    for i, (x, z) in enumerate(((0.14, 0.3), (0.86, 0.62), (0.3, 0.14))):
        part.blob((x, 0.06, z), (0.07, 0.12, 0.1), "mound", rings=5, sides=8, seed=i, rough=0.1)


def ice_saw(part):
    part.box((0.73, 0.0, 0.84), (0.75, 0.3, 0.86), "iron", bevel=0.0, tilt=-12, pivot=(0.74, 0.0, 0.85))
    part.box((0.7, 0.28, 0.83), (0.78, 0.31, 0.87), "timber", bevel=0.004, tilt=-12, pivot=(0.74, 0.0, 0.85))


def straw(part, x, z):
    part.box((x, 0.0, z), (x + 0.16, 0.09, z + 0.1), "roof_thatch", bevel=0.02)
    part.box((x + 0.02, 0.09, z + 0.01), (x + 0.14, 0.16, z + 0.09), "roof_thatch", bevel=0.02)


def ice_house(variant):
    part = Part("ice_house_%d" % variant)
    if variant == 0:
        turf_mound(part)
        portal(part, "door_dark")
        vent(part, "stone_dark")
        ice_blocks(part, 0.12, 0.76, (3, 2, 1))
        sled(part, 0.66, 0.84)
    elif variant == 1:
        part.blob((0.5, 0.0, 0.5), (0.4, 0.2, 0.4), "mound", rings=6, sides=16, seed=5, rough=0.06)
        beehive_dome(part)
        portal(part, "paint_blue")
        part.lathe([(0.13, 0.58), (0.0, 0.76)], (0.5, 0.5), "roof_thatch", sides=12)
        straw(part, 0.12, 0.12)
        ice_blocks(part, 0.66, 0.74, (2, 1))
    else:
        ice_barn(part)
        part.box((0.42, 0.0, 0.84), (0.6, 0.27, 0.86), "door", bevel=0.006)
        part.box((0.4, 0.26, 0.835), (0.62, 0.3, 0.87), "timber_dark", bevel=0.006)
        ice_blocks(part, 0.13, 0.86, (3, 2))
        ice_saw(part)
    return part.done()


def main():
    kit.begin()
    for variant in range(3):
        obj = ice_house(variant)
        obj.location = (variant * 2.0, 0, 0)
    kit.export("winter_buildings")


main()

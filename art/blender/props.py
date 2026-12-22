"""Builds the village life and yard props into assets/models/props.glb.

Usage: blender -b --factory-startup -P art/blender/props.py -- assets/models

None of these is scored: yard props stand inside the margin of their own building's cell
(src/world/building_props.gd places them), the boat sails on open water and the villagers
walk the paths. Origins sit on the ground; one unit is one cell.
"""

import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import kit  # noqa: E402
from kit import Part  # noqa: E402


def fence(variant):
    """A low picket fence one cell long along x, from x = 0 to 1 at z = 0."""
    part = Part("fence_%d" % variant)
    wood = ["timber", "paint_white_wood", "timber_dark"][variant]
    for i in range(7):
        x = 0.03 + i * 0.157
        part.box((x - 0.011, 0.0, -0.011), (x + 0.011, 0.13 + 0.01 * (i % 2), 0.011), wood, bevel=0.003)
    for y in (0.05, 0.1):
        part.box((0.0, y - 0.008, -0.006), (1.0, y + 0.008, 0.006), wood, bevel=0.002)
    return part.done()


def woodpile(variant):
    """Split logs stacked under a little lean-to roof, long along z."""
    part = Part("woodpile_%d" % variant)
    for row in range(3):
        for i in range(3 - (row % 2)):
            z = -0.075 + i * 0.075 + (row % 2) * 0.037
            y = 0.024 + row * 0.04
            part.box((-0.045, y - 0.02, z - 0.02), (0.045, y + 0.02, z + 0.02), "bark", bevel=0.012)
    part.box((-0.06, 0.0, -0.13), (0.06, 0.005, 0.13), "planks_dark", bevel=0.002)
    for x in (-0.05, 0.05):
        for z in (-0.12, 0.12):
            part.box((x - 0.008, 0.0, z - 0.008), (x + 0.008, 0.17 - 0.02 * (x > 0), z + 0.008), "timber_dark",
                     bevel=0.002)
    part.box((-0.075, 0.15, -0.145), (0.075, 0.17, 0.145), "roof_slate" if variant else "roof_thatch",
             bevel=0.004, tilt=0, turn=0)
    return part.done()


def laundry(variant):
    """Two posts and a line along x with cloths hanging, 0.6 long."""
    part = Part("laundry_%d" % variant)
    cloths = [["sail", "cloth_red", "paint_blue_cloth", "sail"], ["cloth_ochre", "sail", "cloth_red", "sail"],
              ["paint_blue_cloth", "sail", "cloth_ochre", "sail"]][variant]
    for x in (-0.3, 0.3):
        part.box((x - 0.01, 0.0, -0.01), (x + 0.01, 0.24, 0.01), "timber", bevel=0.003)
    part.box((-0.3, 0.225, -0.003), (0.3, 0.231, 0.003), "rope", bevel=0.0)
    for i, cloth in enumerate(cloths):
        x = -0.21 + i * 0.14
        w = 0.05 if i % 2 else 0.042
        h = 0.11 if cloth == "sail" else 0.085
        part.box((x - w, 0.228 - h, -0.004), (x + w, 0.228, 0.004), cloth, bevel=0.002,
                 tilt=6 if i % 2 else -5, pivot=(x, 0.228, 0.0))
    return part.done()


def barrels(variant):
    part = Part("barrels_%d" % variant)
    spots = [((0.0, 0.0), 0.1), ((0.08, 0.05), 0.085), ((-0.02, 0.09), 0.07)][: 2 + variant % 2]
    for (x, z), h in spots:
        part.lathe([(0.032, 0.0), (0.04, h * 0.5), (0.032, h)], (x, z), "timber", sides=10)
        for y in (h * 0.2, h * 0.8):
            part.lathe([(0.039, y - 0.006), (0.04, y), (0.039, y + 0.006)], (x, z), "iron", sides=10,
                       smooth=False)
    part.box((-0.09, 0.0, 0.02), (-0.03, 0.06, 0.08), "planks_dark", bevel=0.004, turn=12)
    return part.done()


def garden(variant):
    """A raised vegetable bed, 0.3 long along z, with rows of greens."""
    part = Part("garden_%d" % variant)
    part.box((-0.055, 0.0, -0.16), (0.055, 0.035, 0.16), "planks_dark", bevel=0.004)
    part.box((-0.048, 0.03, -0.152), (0.048, 0.04, 0.152), "soil", bevel=0.002)
    crops = ["herbs", "leaf_green", "peppers"]
    for i in range(6):
        for side in (-1, 1):
            crop = crops[(i + variant + (side > 0)) % 3]
            part.blob((side * 0.024, 0.055, -0.13 + i * 0.052), (0.022, 0.02, 0.022), crop, rings=4, sides=6,
                      seed=i * 3 + side + variant, rough=0.25)
    return part.done()


def bench(variant):
    part = Part("bench_%d" % variant)
    wood = ["timber", "paint_green", "timber_dark"][variant]
    part.box((-0.1, 0.045, -0.025), (0.1, 0.055, 0.025), wood, bevel=0.003)
    part.box((-0.1, 0.06, -0.03), (0.1, 0.1, -0.022), wood, bevel=0.003)
    for x in (-0.085, 0.085):
        part.box((x - 0.008, 0.0, -0.025), (x + 0.008, 0.05, 0.025), "iron", bevel=0.002)
    return part.done()


def sacks(variant):
    part = Part("sacks_%d" % variant)
    for i in range(3 + variant % 2):
        angle = i * 2.1 + variant
        x = 0.045 * math.cos(angle)
        z = 0.045 * math.sin(angle)
        part.blob((x, 0.04, z), (0.035, 0.045, 0.03), "sail", rings=5, sides=8, seed=i + variant * 5, rough=0.12)
        part.box((x - 0.01, 0.08, z - 0.01), (x + 0.01, 0.095, z + 0.01), "rope", bevel=0.002)
    return part.done()


def boat(variant):
    """A small fishing boat with one sail, bow toward -z, waterline at y = 0."""
    part = Part("boat_%d" % variant)
    hull = ["paint_blue", "paint_red", "paint_green"][variant]
    sides = 14
    profile = []
    for i in range(sides + 1):
        t = i / sides
        z = -0.45 + 0.9 * t
        width = 0.15 * math.sin(math.pi * min(1.0, t * 1.15)) ** 0.7 + 0.01
        profile.append((z, width))
    for (z0, w0), (z1, w1) in zip(profile, profile[1:]):
        w = (w0 + w1) / 2
        part.box((-w, -0.05, z0), (w, 0.07, z1), hull, bevel=0.0)
        part.box((-w - 0.006, 0.07, z0), (w + 0.006, 0.09, z1), "timber", bevel=0.0)
    part.box((-0.12, 0.02, -0.2), (0.12, 0.075, 0.28), "planks_dark", bevel=0.004)
    part.box((-0.13, 0.05, 0.05), (0.13, 0.07, 0.1), "timber", bevel=0.003)
    part.lathe([(0.013, 0.05), (0.01, 0.82)], (0.0, -0.08), "timber_dark", sides=6)
    part.box((-0.006, 0.18, -0.07), (0.006, 0.78, 0.3), "sail", bevel=0.0, tilt=0)
    part.box((-0.004, 0.17, -0.08), (0.004, 0.19, 0.32), "timber_dark", bevel=0.0)
    part.blob((0.05, 0.12, 0.16), (0.03, 0.025, 0.04), "basket", rings=4, sides=6, seed=variant)
    return part.done()


def villager(variant):
    """A villager about 0.2 tall: coat, head, hat or scarf by variant. Faces +z."""
    part = Part("villager_%d" % variant)
    coat = ["paint_blue", "cloth_red", "paint_green"][variant]
    for side in (-1, 1):
        part.box((side * 0.022 - 0.012, 0.0, -0.012), (side * 0.022 + 0.012, 0.06, 0.012), "timber_dark",
                 bevel=0.004)
    part.lathe([(0.042, 0.05), (0.036, 0.1), (0.03, 0.135), (0.0, 0.14)], (0.0, 0.0), coat, sides=10)
    part.blob((0.0, 0.16, 0.0), (0.025, 0.026, 0.025), "skin", rings=5, sides=8, seed=variant, rough=0.02)
    if variant == 0:
        part.lathe([(0.042, 0.172), (0.042, 0.178), (0.022, 0.18), (0.02, 0.205), (0.0, 0.206)], (0.0, 0.0),
                   "roof_thatch", sides=12, smooth=False)
    elif variant == 1:
        part.blob((0.0, 0.172, -0.004), (0.028, 0.02, 0.028), "cloth_ochre", rings=4, sides=8, seed=3, rough=0.05)
    else:
        part.lathe([(0.03, 0.17), (0.028, 0.19), (0.0, 0.196)], (0.0, 0.0), "timber_dark", sides=10)
    part.blob((0.0, 0.11, -0.035), (0.03, 0.035, 0.018), "basket", rings=4, sides=7, seed=variant + 4)
    return part.done()


def main():
    kit.begin()
    builders = [fence, woodpile, laundry, barrels, garden, bench, sacks, boat, villager]
    for index, builder in enumerate(builders):
        for variant in range(3):
            obj = builder(variant)
            obj.location = (index * 2.0, variant * 2.0, 0)
    kit.export("props")


main()

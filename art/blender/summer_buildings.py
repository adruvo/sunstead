"""Builds the summer buildings into assets/models/summer_buildings.glb.

Usage: blender -b --factory-startup -P art/blender/summer_buildings.py -- assets/models

Each building has variants named <id>_<n> at the top level, in the same local frame as
art/blender/buildings.py: footprint from (0, 0) to its size, front facing +z (south).
The scored boxes in src/data/buildings.gd hug these shapes.
"""

import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import kit  # noqa: E402
from kit import Part  # noqa: E402


def tile_roof(part, x0, x1, z0, z1, eave, ridge, tile, rows=5, overhang=0.03, thick=0.014):
    """Rows of courses on both slopes of a gable along x, plus a ridge cap."""
    mid = (z0 + z1) / 2
    run = mid - z0
    rise = ridge - eave
    angle = math.degrees(math.atan2(rise, run))
    length = math.hypot(run, rise)
    for side in (-1, 1):
        for row in range(rows):
            share = (row + 0.5) / rows
            z = mid + side * run * (1 - share)
            y = eave + rise * share + 0.018
            half = length / rows * 0.62
            part.box((x0 - overhang, y - thick, z - half), (x1 + overhang, y + thick, z + half), tile,
                     bevel=min(0.008, thick * 0.6), tilt=angle * side)
    part.box((x0 - overhang, ridge - 0.01, mid - 0.035), (x1 + overhang, ridge + 0.035, mid + 0.035), tile,
             bevel=0.012)


def ring(count, radius, centre=(0.0, 0.0), phase=0.0):
    """Points around a centre in game (x, z), with their angle in degrees."""
    for i in range(count):
        angle = phase + 2 * math.pi * i / count
        yield i, centre[0] + radius * math.cos(angle), centre[1] + radius * math.sin(angle), math.degrees(angle)


def hut_body(part, door):
    """Tarred board walls on a stone footing, a painted plank door and a small side window."""
    part.box((0.18, 0.0, 0.2), (0.82, 0.06, 0.72), "stone_dark", bevel=0.015)
    for i in range(8):
        x = 0.2 + i * 0.075
        part.box((x, 0.05, 0.22), (x + 0.074, 0.5, 0.7), "planks_dark", bevel=0.005)
    part.gable(0.2, 0.8, 0.22, 0.7, 0.5, 0.7, "planks_dark", bevel=0.0)
    part.box((0.41, 0.04, 0.7), (0.59, 0.38, 0.725), door, bevel=0.008)
    part.box((0.39, 0.39, 0.7), (0.61, 0.42, 0.73), "timber", bevel=0.006)
    part.box((0.55, 0.2, 0.72), (0.565, 0.22, 0.735), "iron", bevel=0.0)
    part.box((0.8, 0.27, 0.38), (0.815, 0.4, 0.54), "timber", bevel=0.004)
    part.box((0.81, 0.29, 0.4), (0.822, 0.38, 0.52), "glass", bevel=0.0)
    part.lathe([(0.016, 0.55), (0.016, 0.78), (0.026, 0.79), (0.0, 0.8)], (0.3, 0.32), "iron", sides=6)


def hut_roof(part, variant):
    if variant == 0:
        tile_roof(part, 0.17, 0.83, 0.16, 0.76, 0.5, 0.73, "roof_slate", rows=5)
    elif variant == 1:
        slope = math.hypot(0.3, 0.2)
        for side in (-1, 1):
            z_eave = 0.76 if side == 1 else 0.16
            z_top = z_eave - side * slope
            part.box((0.15, 0.48, min(z_eave, z_top)), (0.85, 0.56, max(z_eave, z_top)), "roof_thatch",
                     bevel=0.035, tilt=math.degrees(math.atan2(0.2, 0.3)) * side, pivot=(0.5, 0.5, z_eave))
        part.box((0.14, 0.68, 0.41), (0.86, 0.76, 0.51), "roof_thatch", bevel=0.035)
        for x in (0.22, 0.42, 0.62, 0.8):
            part.box((x - 0.008, 0.72, 0.4), (x + 0.008, 0.77, 0.52), "rope", bevel=0.0)
    else:
        tile_roof(part, 0.17, 0.83, 0.16, 0.76, 0.5, 0.73, "planks_dark", rows=4, thick=0.012)


def net_drape(part, x0, x1, top, z, drop, seed):
    """A net hung over a rail: overlapping folds of uneven length, floats along the hem."""
    count = max(3, int((x1 - x0) / 0.055))
    width = (x1 - x0) / count
    for i in range(count):
        x = x0 + i * width
        length = drop * (0.7 + 0.3 * abs(math.sin(i * 1.9 + seed)))
        lean = 7 * math.sin(i * 2.3 + seed)
        depth = 0.006 if i % 2 else -0.004
        part.box((x - 0.006, top - length, z + depth - 0.006), (x + width + 0.006, top + 0.012, z + depth + 0.006),
                 "net", bevel=0.003, tilt=lean, pivot=(x, top, z))
        if i % 2 == 0:
            float_colour = "paint_red" if (i // 2 + seed) % 2 == 0 else "cloth_ochre"
            part.blob((x + width / 2, top - length + 0.015, z + 0.016), (0.017, 0.015, 0.017), float_colour, rings=3,
                      sides=6, seed=i + seed, rough=0.05)


def straight_rack(part):
    for x in (0.12, 0.5, 0.88):
        part.box((x - 0.016, 0.0, 0.82), (x + 0.016, 0.42, 0.852), "driftwood", bevel=0.005)
    part.box((0.1, 0.38, 0.825), (0.9, 0.41, 0.85), "driftwood", bevel=0.006)
    net_drape(part, 0.14, 0.48, 0.38, 0.86, 0.26, 0)
    net_drape(part, 0.52, 0.86, 0.38, 0.86, 0.2, 3)


def a_frame_rack(part):
    for x in (0.13, 0.87):
        for lean in (-12, 12):
            part.box((x - 0.014, 0.0, 0.83), (x + 0.014, 0.42, 0.856), "timber", bevel=0.004, tilt=lean,
                     pivot=(x, 0.4, 0.843))
    part.box((0.1, 0.38, 0.83), (0.9, 0.41, 0.856), "timber", bevel=0.006)
    net_drape(part, 0.16, 0.84, 0.38, 0.85, 0.3, 1)


def lobster_pot(part, x, z, y=0.0):
    part.box((x - 0.05, y, z - 0.035), (x + 0.05, y + 0.012, z + 0.035), "timber", bevel=0.003)
    part.lathe([(0.04, y + 0.01), (0.042, y + 0.04), (0.03, y + 0.07), (0.0, y + 0.078)], (x, z), "basket",
               sides=8)
    part.lathe([(0.016, y + 0.07), (0.016, y + 0.08)], (x, z), "net", sides=6)


def oars(part):
    for i, x in enumerate((0.86, 0.9)):
        part.box((x - 0.008, 0.0, 0.5), (x + 0.008, 0.48, 0.516), "timber", bevel=0.003, tilt=-14 + 4 * i,
                 pivot=(x, 0.0, 0.55))
        part.box((x - 0.006, 0.0, 0.49), (x + 0.006, 0.13, 0.53), "timber", bevel=0.003, tilt=-14 + 4 * i,
                 pivot=(x, 0.0, 0.55))


def crate(part, x, z, size=0.08):
    part.box((x - size / 2, 0.0, z - size / 2), (x + size / 2, size * 0.8, z + size / 2), "timber", bevel=0.006)
    part.box((x - size / 2 - 0.003, size * 0.35, z - size / 2 - 0.003),
             (x + size / 2 + 0.003, size * 0.45, z + size / 2 + 0.003), "timber_dark", bevel=0.0)


def upturned_boat(part):
    """A small rowing boat keel up on two trestles, with its painted strake showing."""
    for x in (0.25, 0.75):
        part.box((x - 0.02, 0.0, 0.79), (x + 0.02, 0.12, 0.89), "timber_dark", bevel=0.005)
    layers = [(0.12, 0.88, 0.056, "paint_white_wood"), (0.13, 0.87, 0.055, "paint_blue"),
              (0.15, 0.85, 0.05, "paint_blue"), (0.19, 0.81, 0.042, "paint_blue"), (0.25, 0.75, 0.03, "paint_blue")]
    for row, (xa, xb, w, paint) in enumerate(layers):
        y = 0.12 + row * 0.022
        part.box((xa, y, 0.84 - w), (xb, y + 0.026, 0.84 + w), paint, bevel=0.009)
    part.box((0.2, 0.226, 0.834), (0.8, 0.244, 0.846), "timber_dark", bevel=0.005)
    for x in (0.12, 0.88):
        part.box((x - 0.012, 0.12, 0.832), (x + 0.012, 0.2, 0.848), "timber_dark", bevel=0.004)


def fishing_hut(variant):
    part = Part("fishing_hut_%d" % variant)
    hut_body(part, ["paint_blue", "paint_green", "paint_red"][variant])
    hut_roof(part, variant)
    if variant == 0:
        straight_rack(part)
        lobster_pot(part, 0.88, 0.3)
        lobster_pot(part, 0.88, 0.42)
        lobster_pot(part, 0.88, 0.36, y=0.08)
        crate(part, 0.12, 0.3)
    elif variant == 1:
        a_frame_rack(part)
        oars(part)
        crate(part, 0.12, 0.62)
        crate(part, 0.12, 0.62 - 0.09, size=0.07)
    else:
        upturned_boat(part)
        net_drape(part, 0.2, 0.39, 0.46, 0.735, 0.24, 2)
        net_drape(part, 0.62, 0.78, 0.46, 0.735, 0.18, 5)
        lobster_pot(part, 0.12, 0.32)
        lobster_pot(part, 0.12, 0.46)
    return part.done()


def banded_tower(part, colours, courses=None):
    """The tapered round shaft, in alternating bands (or stone courses)."""
    bands = courses or 6
    low, high = 0.35, 2.6
    for i in range(bands):
        y0 = low + (high - low) * i / bands
        y1 = low + (high - low) * (i + 1) / bands
        r0 = 0.255 - 0.06 * (y0 - low) / (high - low)
        r1 = 0.255 - 0.06 * (y1 - low) / (high - low)
        inset = 0.004 if courses and i % 2 else 0.0
        part.lathe([(r0 - inset, y0), (r1 - inset, y1 + 0.002)], (0.5, 0.5), colours[i % len(colours)], sides=18)


def lighthouse_base(part, stone):
    part.lathe([(0.34, 0.0), (0.34, 0.3), (0.32, 0.33), (0.29, 0.35), (0.0, 0.36)], (0.5, 0.5), stone, sides=8,
               smooth=False, start=22.5)
    part.box((0.42, 0.0, 0.8), (0.58, 0.05, 0.86), "stone", bevel=0.01)
    part.box((0.43, 0.04, 0.77), (0.57, 0.3, 0.815), "door", bevel=0.008)
    part.box((0.41, 0.29, 0.77), (0.59, 0.33, 0.82), "stone_dark", bevel=0.008)


def tower_windows(part, ys):
    for i, y in enumerate(ys):
        z_face = 0.5 + 0.255 - 0.06 * (y - 0.35) / 2.25
        facing = 1 if i % 2 == 0 else -1
        z = 0.5 + (z_face - 0.5) * facing
        part.box((0.465, y, z - 0.012), (0.535, y + 0.12, z + 0.012), "timber_dark", bevel=0.004)
        part.box((0.475, y + 0.01, z - 0.016), (0.525, y + 0.11, z + 0.016), "glass", bevel=0.0)


def gallery(part):
    """Corbelled walkway with an iron railing."""
    part.lathe([(0.2, 2.52), (0.27, 2.6), (0.315, 2.6), (0.315, 2.65), (0.0, 2.65)], (0.5, 0.5), "stone", sides=18)
    for i, x, z, _ in ring(16, 0.3, (0.5, 0.5)):
        part.box((x - 0.006, 2.65, z - 0.006), (x + 0.006, 2.75, z + 0.006), "iron", bevel=0.0)
    for i, x, z, angle in ring(16, 0.3 * math.cos(math.pi / 16), (0.5, 0.5), phase=math.pi / 16):
        half = 0.3 * math.sin(math.pi / 16) + 0.006
        for y in (2.7, 2.745):
            part.box((x - 0.006, y - 0.006, z - half), (x + 0.006, y + 0.006, z + half), "iron", bevel=0.0,
                     turn=angle, pivot=(x, y, z))


def lantern(part, cap, cap_bands):
    """Glazed lantern room with mullions, a domed cap, a ball and a vane."""
    part.lathe([(0.2, 2.65), (0.2, 2.78), (0.0, 2.79)], (0.5, 0.5), "wall_white", sides=12)
    part.lathe([(0.18, 2.78), (0.18, 3.1)], (0.5, 0.5), "lantern_glass", sides=12)
    for i, x, z, _ in ring(12, 0.182, (0.5, 0.5)):
        part.box((x - 0.008, 2.78, z - 0.008), (x + 0.008, 3.1, z + 0.008), "iron", bevel=0.0)
    part.lathe([(0.205, 3.09), (0.205, 3.13)], (0.5, 0.5), "iron", sides=12)
    profile = [(0.2, 3.13), (0.17, 3.2), (0.11, 3.28), (0.05, 3.33), (0.0, 3.35)]
    part.lathe(profile, (0.5, 0.5), cap, sides=12)
    for k in range(cap_bands):
        part.box((0.494, 3.13, 0.3), (0.506, 3.2, 0.7), cap, bevel=0.0, turn=k * 180 / cap_bands,
                 pivot=(0.5, 3.15, 0.5))
    part.blob((0.5, 3.37, 0.5), (0.025, 0.025, 0.025), "gold", rings=4, sides=8, seed=0, rough=0.0)
    part.box((0.497, 3.37, 0.497), (0.503, 3.47, 0.503), "iron", bevel=0.0)
    part.box((0.5, 3.43, 0.497), (0.6, 3.46, 0.503), "iron", bevel=0.0)


def keeper_annex(part):
    """A little lean-to store against the base, on the east side."""
    part.box((0.62, 0.0, 0.2), (0.84, 0.26, 0.42), "wall_white", bevel=0.01)
    part.box((0.6, 0.24, 0.18), (0.86, 0.3, 0.44), "paint_red", bevel=0.012)
    part.box((0.7, 0.02, 0.418), (0.78, 0.2, 0.432), "door", bevel=0.004)


def lighthouse(variant):
    part = Part("lighthouse_%d" % variant)
    if variant == 0:
        lighthouse_base(part, "stone")
        banded_tower(part, ["wall_white", "paint_red"])
        cap = "verdigris"
    elif variant == 1:
        lighthouse_base(part, "stone_dark")
        banded_tower(part, ["wall_white", "iron"])
        cap = "roof_slate"
    else:
        lighthouse_base(part, "stone_dark")
        banded_tower(part, ["stone_warm", "stone"], courses=12)
        keeper_annex(part)
        cap = "paint_red"
    tower_windows(part, (0.95, 1.55, 2.15))
    gallery(part)
    lantern(part, cap, 4 if variant != 2 else 0)
    return part.done()


def hedge(part, low, high):
    part.box(low, high, "leaf_green", bevel=0.025)


def gravel(part, low, high):
    part.box(low, high, "stone_warm", bevel=0.004)


def flower_bed_square(part, x0, z0, x1, z1, colours, seed):
    part.box((x0, 0.0, z0), (x1, 0.035, z1), "soil", bevel=0.008)
    count = 0
    for i in range(3):
        for k in range(3):
            x = x0 + (x1 - x0) * (i + 0.5) / 3
            z = z0 + (z1 - z0) * (k + 0.5) / 3
            colour = colours[(i + k + seed) % len(colours)]
            part.blob((x, 0.06, z), (0.035, 0.03, 0.035), "leaf_green", rings=3, sides=6, seed=count + seed,
                      rough=0.2)
            part.blob((x, 0.085, z), (0.028, 0.018, 0.028), colour, rings=3, sides=6, seed=count, rough=0.25)
            count += 1


def flower_bed_round(part, x, z, radius, colours, seed):
    part.lathe([(radius, 0.0), (radius, 0.03), (0.0, 0.04)], (x, z), "soil", sides=14)
    part.blob((x, 0.07, z), (0.04, 0.06, 0.04), "leaf_green", rings=4, sides=7, seed=seed, rough=0.15)
    for i, fx, fz, _ in ring(6, radius * 0.62, (x, z), phase=seed):
        part.blob((fx, 0.06, fz), (0.028, 0.026, 0.028), colours[i % len(colours)], rings=3, sides=6,
                  seed=i + seed, rough=0.2)


def sundial(part):
    """Baluster pedestal with a bronze dial plate and a triangular gnomon."""
    part.box((0.4, 0.0, 0.4), (0.6, 0.05, 0.6), "stone", bevel=0.012)
    part.lathe([(0.06, 0.05), (0.07, 0.1), (0.045, 0.2), (0.055, 0.3), (0.08, 0.36), (0.085, 0.38),
                (0.0, 0.39)], (0.5, 0.5), "stone", sides=12)
    part.lathe([(0.075, 0.385), (0.075, 0.4), (0.0, 0.402)], (0.5, 0.5), "bronze", sides=16)
    for i, x, z, angle in ring(12, 0.062, (0.5, 0.5)):
        part.box((x - 0.002, 0.4, z - 0.008), (x + 0.002, 0.405, z + 0.008), "timber_dark", bevel=0.0, turn=angle,
                 pivot=(x, 0.4, z))
    part.gable(0.497, 0.503, 0.44, 0.56, 0.4, 0.47, "bronze", bevel=0.0)


def garden_bench(part):
    part.box((0.3, 0.1, 0.13), (0.7, 0.13, 0.2), "timber", bevel=0.008)
    part.box((0.3, 0.13, 0.12), (0.7, 0.24, 0.14), "timber", bevel=0.006)
    for x in (0.33, 0.67):
        part.box((x - 0.015, 0.0, 0.135), (x + 0.015, 0.1, 0.195), "iron", bevel=0.004)


def topiary(part, x, z):
    part.lathe([(0.03, 0.0), (0.03, 0.04)], (x, z), "roof_terracotta", sides=8)
    part.lathe([(0.0, 0.03), (0.04, 0.06), (0.03, 0.15), (0.0, 0.2)], (x, z), "leaf_green", sides=8)


def sundial_garden(variant):
    part = Part("sundial_garden_%d" % variant)
    gravel(part, (0.1, 0.0, 0.1), (0.9, 0.012, 0.9))
    for low, high in (((0.08, 0.0, 0.08), (0.42, 0.11, 0.14)), ((0.58, 0.0, 0.08), (0.92, 0.11, 0.14)),
                      ((0.08, 0.0, 0.86), (0.42, 0.11, 0.92)), ((0.58, 0.0, 0.86), (0.92, 0.11, 0.92)),
                      ((0.08, 0.0, 0.14), (0.14, 0.11, 0.42)), ((0.08, 0.0, 0.58), (0.14, 0.11, 0.86)),
                      ((0.86, 0.0, 0.14), (0.92, 0.11, 0.42)), ((0.86, 0.0, 0.58), (0.92, 0.11, 0.86))):
        hedge(part, low, high)
    for x in (0.08, 0.92):
        for z in (0.08, 0.92):
            part.blob((x + (0.03 if x < 0.5 else -0.03), 0.13, z + (0.03 if z < 0.5 else -0.03)),
                      (0.05, 0.05, 0.05), "leaf_green", rings=5, sides=8, seed=int(x * 10 + z), rough=0.05)
    if variant == 0:
        colours = ["flower_red", "flower_white"]
        for i, (x0, z0) in enumerate(((0.18, 0.18), (0.56, 0.18), (0.18, 0.56), (0.56, 0.56))):
            flower_bed_square(part, x0, z0, x0 + 0.26, z0 + 0.26, colours, i)
    elif variant == 1:
        colours = ["flower_violet", "flower_white", "fruit_gold"]
        part.lathe([(0.17, 0.0), (0.17, 0.016), (0.0, 0.016)], (0.5, 0.5), "stone", sides=20)
        for i, (x, z) in enumerate(((0.27, 0.27), (0.73, 0.27), (0.27, 0.73), (0.73, 0.73))):
            flower_bed_round(part, x, z, 0.1, colours, i * 2)
        for i, x, z, _ in ring(4, 0.3, (0.5, 0.5)):
            part.blob((x, 0.05, z), (0.04, 0.05, 0.04), "leaf_green", rings=4, sides=7, seed=i, rough=0.08)
    else:
        colours = ["flower_red", "fruit_gold", "flower_violet"]
        for i, (x0, z0) in enumerate(((0.18, 0.56), (0.56, 0.56))):
            flower_bed_square(part, x0, z0, x0 + 0.26, z0 + 0.26, colours, i)
        part.box((0.18, 0.0, 0.3), (0.38, 0.03, 0.44), "soil", bevel=0.008)
        part.box((0.62, 0.0, 0.3), (0.82, 0.03, 0.44), "soil", bevel=0.008)
        for x in (0.24, 0.32, 0.68, 0.76):
            part.blob((x, 0.06, 0.37), (0.035, 0.04, 0.035), "herbs", rings=4, sides=6, seed=int(x * 100),
                      rough=0.2)
        garden_bench(part)
        topiary(part, 0.2, 0.22)
        topiary(part, 0.8, 0.22)
    sundial(part)
    return part.done()


def main():
    kit.begin()
    builders = [fishing_hut, lighthouse, sundial_garden]
    for index, builder in enumerate(builders):
        for variant in range(3):
            obj = builder(variant)
            obj.location = (index * 3.0, variant * 3.0, 0)
    kit.export("summer_buildings")


main()

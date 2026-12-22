"""Builds every building of the game into assets/models/buildings.glb.

Usage: blender -b --factory-startup -P art/blender/buildings.py -- assets/models

Each building has variants named <id>_<n> at the top level. The windmill's sails are a
child named windmill_<n>_sails with its origin on the hub, so the game can turn them.
All numbers are game units (one cell); the scored boxes in src/data/buildings.gd hug
these shapes (test/unit/models_test.gd checks the bounds).
"""

import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import kit  # noqa: E402
from kit import Part, g  # noqa: E402


def tile_roof(part, x0, x1, z0, z1, eave, ridge, tile, rows=6, overhang=0.04):
    """Rows of tile courses on both slopes of a gable, plus a ridge cap."""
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
            part.box((x0 - overhang, y - 0.014, z - half), (x1 + overhang, y + 0.014, z + half),
                     tile, bevel=0.008, tilt=angle * side)
    part.box((x0 - overhang, ridge - 0.01, mid - 0.035), (x1 + overhang, ridge + 0.035, mid + 0.035),
             tile, bevel=0.012)


def window(part, x, y, z_face, facing, glass="glass", frame="timber_dark", shutter=None, w=0.11, h=0.13):
    """A window on a wall that faces +z (facing=1) or -z (facing=-1) at depth z_face."""
    out = 0.012 * facing
    part.box((x - w / 2 - 0.015, y - h / 2 - 0.015, z_face - 0.006), (x + w / 2 + 0.015, y + h / 2 + 0.015, z_face + out),
             frame, bevel=0.004)
    part.box((x - w / 2, y - h / 2, z_face), (x + w / 2, y + h / 2, z_face + out * 1.3), glass, bevel=0.0)
    part.box((x - 0.006, y - h / 2, z_face), (x + 0.006, y + h / 2, z_face + out * 1.6), frame, bevel=0.0)
    if shutter:
        for side in (-1, 1):
            sx = x + side * (w / 2 + 0.04)
            part.box((sx - 0.03, y - h / 2 - 0.01, z_face), (sx + 0.03, y + h / 2 + 0.01, z_face + out * 1.4),
                     shutter, bevel=0.004)


def side_window(part, z, y, x_face, facing, glass="glass", frame="timber_dark", w=0.11, h=0.13):
    out = 0.012 * facing
    part.box((x_face - 0.006, y - h / 2 - 0.015, z - w / 2 - 0.015), (x_face + out, y + h / 2 + 0.015, z + w / 2 + 0.015),
             frame, bevel=0.004)
    part.box((x_face, y - h / 2, z - w / 2), (x_face + out * 1.3, y + h / 2, z + w / 2), glass, bevel=0.0)


def cottage(variant):
    walls = ["wall_lime", "wall_ochre", "wall_lime"][variant]
    roof = ["roof_terracotta", "roof_terracotta_dark", "roof_slate"][variant]
    shutter = ["paint_blue", "paint_green", "paint_red"][variant]
    part = Part("cottage_%d" % variant)
    part.box((0.13, 0.0, 0.19), (0.87, 0.1, 0.81), "stone", bevel=0.02)
    part.box((0.14, 0.08, 0.2), (0.86, 0.6, 0.8), walls, bevel=0.012)
    part.box((0.135, 0.56, 0.195), (0.865, 0.62, 0.805), "timber_dark", bevel=0.008)
    for x in (0.145, 0.855):
        for z in (0.205, 0.795):
            part.box((x - 0.018, 0.08, z - 0.018), (x + 0.018, 0.6, z + 0.018), "timber_dark", bevel=0.006)
    part.gable(0.15, 0.85, 0.2, 0.8, 0.62, 1.05, walls, bevel=0.0)
    tile_roof(part, 0.12, 0.88, 0.14, 0.86, 0.62, 1.12, roof)
    # Door and step on the front (south, +z).
    part.box((0.4, 0.0, 0.8), (0.6, 0.38, 0.83), "stone", bevel=0.01)
    part.box((0.42, 0.04, 0.81), (0.58, 0.35, 0.845), "door", bevel=0.008)
    part.box((0.545, 0.17, 0.84), (0.56, 0.19, 0.855), "brass", bevel=0.0)
    part.box((0.38, 0.0, 0.82), (0.62, 0.04, 0.88), "stone", bevel=0.01)
    window(part, 0.26, 0.36, 0.8, 1, shutter=shutter)
    window(part, 0.74, 0.36, 0.8, 1, shutter=shutter)
    window(part, 0.5, 0.36, 0.2, -1)
    side_window(part, 0.5, 0.36, 0.86, 1)
    side_window(part, 0.5, 0.36, 0.14, -1)
    # Flower box under the left window.
    part.box((0.18, 0.25, 0.8), (0.34, 0.29, 0.86), "timber", bevel=0.006)
    for i, x in enumerate((0.2, 0.235, 0.27, 0.305)):
        part.blob((x, 0.305, 0.835), (0.022, 0.022, 0.022), "flower_red" if i % 2 == 0 else "leaf_green",
                  rings=4, sides=6, seed=i, rough=0.2)
    # Chimney.
    part.box((0.66, 0.84, 0.36), (0.8, 1.26, 0.5), "stone", bevel=0.012)
    part.box((0.65, 1.24, 0.35), (0.81, 1.3, 0.51), "stone_dark", bevel=0.01)
    return part.done()


def vineyard(variant):
    part = Part("vineyard_%d" % variant)
    part.box((0.04, 0.0, 0.04), (1.96, 0.03, 0.96), "soil", bevel=0.01)
    grapes = ["grape_dark", "grape_gold", "grape_dark"][variant]
    seed = variant * 31
    for row in (0.18, 0.5, 0.82):
        for x in (0.12, 0.55, 1.0, 1.45, 1.88):
            part.box((x - 0.015, 0.0, row - 0.015), (x + 0.015, 0.35, row + 0.015), "timber", bevel=0.004)
        part.box((0.1, 0.3, row - 0.004), (1.9, 0.306, row + 0.004), "iron", bevel=0.0)
        count = 9
        for i in range(count):
            x = 0.2 + 1.6 * i / (count - 1)
            seed += 1
            part.blob((x, 0.24, row), (0.1, 0.1, 0.06), "vine_leaf", squash=1.0, rings=5, sides=8, seed=seed)
            if (i + variant) % 2 == 0:
                part.blob((x + 0.04, 0.16, row + 0.045 * (1 if i % 4 == 0 else -1)), (0.025, 0.04, 0.025),
                          grapes, rings=4, sides=6, seed=seed, rough=0.25)
    return part.done()


def drying_racks(variant):
    part = Part("drying_racks_%d" % variant)
    cloths = [["cloth_ochre", "herbs", "cloth_red"], ["peppers", "herbs", "peppers"],
              ["cloth_red", "cloth_ochre", "herbs"]][variant]
    for k, z in enumerate((0.3, 0.7)):
        for x in (0.16, 0.84):
            for lean in (-1, 1):
                part.box((x - 0.012, 0.0, z - 0.012), (x + 0.012, 0.55, z + 0.012), "timber", bevel=0.004,
                         tilt=lean * 9, pivot=(x, 0.0, z))
        part.box((0.13, 0.52, z - 0.016), (0.87, 0.55, z + 0.016), "timber_dark", bevel=0.006)
        for i in range(6):
            x = 0.22 + i * 0.112
            kind = cloths[(i + k) % 3]
            if kind in ("cloth_ochre", "cloth_red"):
                part.box((x - 0.04, 0.24, z - 0.006), (x + 0.04, 0.52, z + 0.006), kind, bevel=0.003,
                         tilt=4 * (1 if i % 2 else -1), pivot=(x, 0.52, z))
            else:
                part.blob((x, 0.42, z), (0.035, 0.08, 0.035), kind, rings=5, sides=7, seed=i + k * 7,
                          rough=0.25)
    part.box((0.1, 0.0, 0.46), (0.9, 0.04, 0.54), "basket", bevel=0.01)
    return part.done()


def orchard(variant):
    part = Part("orchard_%d" % variant)
    fruit = ["fruit_red", "fruit_gold", "fruit_red"][variant]
    leaves = ["leaf_orchard", "leaf_orchard_gold", "leaf_orchard"][variant]
    seed = 40 + variant * 13
    for cx, cz in ((0.5, 0.5), (1.5, 0.5), (0.5, 1.5), (1.5, 1.5)):
        seed += 3
        part.lathe([(0.045, 0.0), (0.035, 0.3), (0.02, 0.45)], (cx, cz), "bark", sides=8)
        part.blob((cx, 0.64, cz), (0.3, 0.3, 0.3), leaves, squash=1.0, rings=7, sides=12, seed=seed, rough=0.1)
        for i in range(7):
            angle = i * 2.4 + seed
            px = cx + 0.27 * math.cos(angle)
            pz = cz + 0.27 * math.sin(angle)
            part.blob((px, 0.5 + 0.06 * (i % 3), pz), (0.03, 0.03, 0.03), fruit, rings=4, sides=6, seed=i)
        part.blob((cx + 0.12, 0.03, cz + 0.1), (0.07, 0.03, 0.06), "grass_tuft", rings=3, sides=6, seed=seed)
    return part.done()


def cellar(variant):
    part = Part("cellar_%d" % variant)
    part.blob((0.5, 0.0, 0.48), (0.4, 0.44, 0.4), "mound", squash=1.0, rings=8, sides=16, seed=variant * 5,
              rough=0.04)
    part.box((0.32, 0.0, 0.7), (0.68, 0.3, 0.9), "stone", bevel=0.02)
    part.box((0.36, 0.26, 0.69), (0.64, 0.34, 0.88), "stone_dark", bevel=0.015)
    part.box((0.41, 0.0, 0.88), (0.59, 0.22, 0.905), "door_dark", bevel=0.008)
    part.box((0.56, 0.1, 0.9), (0.575, 0.12, 0.912), "iron", bevel=0.0)
    part.lathe([(0.05, 0.3), (0.05, 0.44), (0.07, 0.45), (0.0, 0.47)], (0.5, 0.42), "stone", sides=8)
    for i in range(5):
        part.blob((0.18 + i * 0.15, 0.36 + 0.02 * (i % 2), 0.3 + 0.05 * (i % 3)), (0.04, 0.03, 0.04),
                  "flower_white" if i % 2 else "grass_tuft", rings=3, sides=6, seed=i + variant)
    return part.done()


def mushroom_shed(variant):
    part = Part("mushroom_shed_%d" % variant)
    roof = ["roof_moss", "roof_thatch", "roof_moss"][variant]
    part.box((0.17, 0.0, 0.19), (0.83, 0.08, 0.81), "stone_dark", bevel=0.015)
    for i in range(8):
        z = 0.2 + i * 0.075
        part.box((0.18, 0.06, z), (0.82, 0.45, z + 0.074), "planks_dark", bevel=0.006)
    part.gable(0.19, 0.81, 0.2, 0.8, 0.45, 0.68, "planks_dark", bevel=0.0)
    tile_roof(part, 0.16, 0.84, 0.14, 0.86, 0.45, 0.74, roof, rows=4, overhang=0.03)
    part.lathe([(0.09, 0.0), (0.09, 0.22), (0.07, 0.27), (0.0, 0.3)], (0.5, 0.82), "door_dark", sides=14)
    for i, (x, h) in enumerate(((0.26, 0.12), (0.32, 0.08), (0.7, 0.1))):
        part.lathe([(0.012, 0.0), (0.012, h)], (x, 0.84), "mushroom_stem", sides=6)
        part.lathe([(0.0, h - 0.01), (0.045, h), (0.03, h + 0.025), (0.0, h + 0.03)], (x, 0.84),
                   "mushroom_cap", sides=10)
    part.box((0.2, 0.0, 0.83), (0.4, 0.05, 0.88), "bark", bevel=0.015)
    return part.done()


def watchtower(variant):
    part = Part("watchtower_%d" % variant)
    stone = ["stone", "stone_warm", "stone"][variant]
    part.box((0.2, 0.0, 0.2), (0.8, 0.18, 0.8), "stone_dark", bevel=0.02)
    courses = 14
    for i in range(courses):
        y0 = 0.16 + i * (2.74 / courses)
        inset = 0.0 if i % 2 == 0 else 0.008
        part.box((0.22 + inset, y0, 0.22 + inset), (0.78 - inset, y0 + 2.74 / courses + 0.002, 0.78 - inset),
                 stone, bevel=0.012)
    for y in (0.9, 1.7, 2.4):
        for facing in (1, -1):
            z = 0.78 if facing == 1 else 0.22
            part.box((0.47, y, z - 0.01), (0.53, y + 0.2, z + 0.012 * facing), "glass_dark", bevel=0.0)
    part.box((0.43, 0.0, 0.775), (0.57, 0.3, 0.8), "door", bevel=0.008)
    part.box((0.14, 2.9, 0.14), (0.86, 2.96, 0.86), "timber_dark", bevel=0.01)
    for x in (0.16, 0.5, 0.84):
        for z in (0.16, 0.84):
            part.box((x - 0.02, 2.96, z - 0.02), (x + 0.02, 3.22, z + 0.02), "timber", bevel=0.006)
    for z in (0.16, 0.5, 0.84):
        for x in (0.16, 0.84):
            part.box((x - 0.02, 2.96, z - 0.02), (x + 0.02, 3.22, z + 0.02), "timber", bevel=0.006)
    for y in (3.05, 3.2):
        part.box((0.15, y, 0.14), (0.85, y + 0.025, 0.17), "timber", bevel=0.005)
        part.box((0.15, y, 0.83), (0.85, y + 0.025, 0.86), "timber", bevel=0.005)
        part.box((0.14, y, 0.15), (0.17, y + 0.025, 0.85), "timber", bevel=0.005)
        part.box((0.83, y, 0.15), (0.86, y + 0.025, 0.85), "timber", bevel=0.005)
    part.lathe([(0.5, 3.24), (0.0, 3.58)], (0.5, 0.5), "roof_slate", sides=4, smooth=False, start=45)
    part.lathe([(0.008, 3.55), (0.008, 3.75)], (0.5, 0.5), "iron", sides=6)
    part.box((0.5, 3.66, 0.495), (0.62, 3.73, 0.505), "cloth_red", bevel=0.0)
    return part.done()


def windmill(variant):
    part = Part("windmill_%d" % variant)
    body = ["wall_lime", "wall_lime", "wall_ochre"][variant]
    part.lathe([(0.33, 0.0), (0.33, 0.12), (0.31, 0.14), (0.26, 1.3), (0.22, 2.4)], (0.5, 0.5), body, sides=10,
               smooth=False)
    part.lathe([(0.34, 0.0), (0.34, 0.1)], (0.5, 0.5), "stone_dark", sides=10, smooth=False)
    part.lathe([(0.23, 2.36), (0.23, 2.46), (0.19, 2.75), (0.1, 2.95), (0.0, 2.99)], (0.5, 0.5), "timber_dark",
               sides=12)
    part.box((0.43, 0.0, 0.79), (0.57, 0.32, 0.83), "door", bevel=0.008)
    for y, z in ((0.9, 0.785), (1.6, 0.765)):
        part.box((0.46, y, z - 0.01), (0.54, y + 0.12, z + 0.015), "glass", bevel=0.0)
    part.box((0.38, 1.0, 0.76), (0.62, 1.04, 0.84), "timber", bevel=0.008)
    obj = part.done()
    sails = Part("windmill_%d_sails" % variant)
    sails.box((-0.05, -0.05, -0.04), (0.05, 0.05, 0.1), "timber_dark", bevel=0.02)
    for blade in range(4):
        angle = blade * 90
        sails.box((-0.02, 0.06, -0.02), (0.02, 1.25, 0.02), "timber_dark", bevel=0.005)
        sails.box((0.03, 0.25, -0.012), (0.2, 1.2, 0.012), "sail", bevel=0.004)
        for y in (0.4, 0.65, 0.9, 1.15):
            sails.box((0.0, y, -0.016), (0.22, y + 0.015, 0.016), "timber", bevel=0.0)
        rotate_last(sails, angle)
    sail_obj = sails.done(parent=obj)
    sail_obj.location = g(0.5, 2.62, 0.78)
    return obj


def rotate_last(part, degrees):
    """Turns everything added so far that is not yet turned about the hub's z axis
    (game z, the axis the sails spin around)."""
    import bmesh
    from mathutils import Matrix
    done = part.mesh.verts.layers.int.get("turned") or part.mesh.verts.layers.int.new("turned")
    fresh = [v for v in part.mesh.verts if v[done] == 0]
    bmesh.ops.rotate(part.mesh, verts=fresh, cent=(0, 0, 0),
                     matrix=Matrix.Rotation(math.radians(degrees), 3, "Y"))
    for v in fresh:
        v[done] = 1


def chapel(variant):
    part = Part("chapel_%d" % variant)
    roof = ["roof_slate", "roof_terracotta", "roof_slate"][variant]
    part.box((0.09, 0.0, 0.19), (1.46, 0.1, 0.81), "stone", bevel=0.02)
    part.box((0.1, 0.08, 0.2), (1.45, 0.8, 0.8), "wall_white", bevel=0.012)
    part.gable(0.11, 1.45, 0.2, 0.8, 0.8, 1.1, "wall_white", bevel=0.0)
    tile_roof(part, 0.08, 1.45, 0.14, 0.86, 0.8, 1.15, roof, rows=5)
    for x in (0.35, 0.72, 1.09):
        for z, facing in ((0.8, 1), (0.2, -1)):
            window(part, x, 0.45, z, facing, glass="glass_stained", frame="stone", w=0.1, h=0.24)
    part.box((0.09, 0.0, 0.42), (0.11, 0.44, 0.58), "stone", bevel=0.008)
    part.box((0.075, 0.02, 0.44), (0.1, 0.4, 0.56), "door", bevel=0.008)
    part.lathe([(0.06, 0.5), (0.06, 0.6)], (0.09, 0.5), "glass_stained", sides=12)
    part.box((1.45, 0.0, 0.25), (1.9, 1.9, 0.75), "wall_white", bevel=0.015)
    part.box((1.44, 0.0, 0.24), (1.91, 0.14, 0.76), "stone", bevel=0.02)
    part.box((1.44, 1.84, 0.24), (1.91, 1.92, 0.76), "stone", bevel=0.012)
    for z, facing in ((0.75, 1), (0.25, -1)):
        part.box((1.62, 1.45, z - 0.01), (1.73, 1.72, z + 0.012 * facing), "glass_dark", bevel=0.0)
    part.box((1.9, 1.45, 0.445), (1.915, 1.72, 0.555), "glass_dark", bevel=0.0)
    part.lathe([(0.2, 1.9), (0.0, 3.08)], (1.675, 0.5), roof, sides=8, smooth=False)
    part.lathe([(0.01, 3.0), (0.01, 3.2)], (1.675, 0.5), "gold", sides=6)
    part.box((1.62, 3.11, 0.495), (1.73, 3.13, 0.505), "gold", bevel=0.0)
    return part.done()


def main():
    kit.begin()
    builders = [cottage, vineyard, drying_racks, orchard, cellar, mushroom_shed, watchtower, windmill, chapel]
    for index, builder in enumerate(builders):
        for variant in range(3):
            obj = builder(variant)
            obj.location = (index * 3.0, variant * 3.0, 0)
    kit.export("buildings")


main()

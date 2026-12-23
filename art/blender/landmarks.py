"""Builds the one-of-a-kind landmark of each island into assets/models/landmarks.glb.

Usage: blender -b --factory-startup -P art/blender/landmarks.py -- assets/models

Each landmark is one object named landmark_<id> with its origin in the middle of its
footprint on the ground. The scored boxes in src/data/landmarks.gd hug these shapes.
"""

import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import kit  # noqa: E402
from kit import Part, ring  # noqa: E402


# The cairn is built a size up from a person-high pile so it reads at whole-island zoom:
# across by WIDE, up by TALL.
WIDE = 1.2
TALL = 1.35


def cairn_stones(part):
    """Dry-stone courses that narrow towards the top, with lichen on the upper faces."""
    part.blob((0.0, 0.18 * TALL, 0.0), (0.26 * WIDE, 0.3 * TALL, 0.26 * WIDE), "stone_dark", rings=6, sides=10,
              seed=3, rough=0.1)
    courses = [(0.0, 0.26, 0.11, 10), (0.14, 0.21, 0.1, 9), (0.27, 0.16, 0.09, 8), (0.39, 0.1, 0.08, 6),
               (0.5, 0.05, 0.07, 4)]
    for course, (y, radius, size, count) in enumerate(courses):
        y *= TALL
        radius *= WIDE
        size *= WIDE
        for i, x, z, _ in ring(count, radius, phase=course * 0.4):
            stone = "stone" if (i + course) % 3 else "stone_dark"
            part.blob((x, y + size * 0.45, z), (size * 1.15, size * 0.55, size * 0.9), stone, rings=5, sides=8,
                      seed=i * 7 + course, rough=0.16)
            if (i * 5 + course) % 4 == 0:
                part.blob((x * 0.95, y + size * 0.95, z * 0.95), (size * 0.6, size * 0.12, size * 0.5), "lichen",
                          rings=3, sides=7, seed=i + course, rough=0.25)
    part.blob((0.0, 0.6 * TALL, 0.0), (0.1, 0.06, 0.09), "stone", rings=5, sides=8, seed=11, rough=0.12)


def fire_basket(part, base, size=1.0):
    """Iron dish, a ring of upright bars with a top hoop, and a heap of glowing coals."""
    r = 0.135 * size
    part.lathe([(0.03 * size, base), (0.08 * size, base + 0.02), (0.125 * size, base + 0.06),
                (0.118 * size, base + 0.065), (0.0, base + 0.03)], (0.0, 0.0), "iron", sides=12)
    for i, x, z, _ in ring(8, r):
        part.box((x - 0.009, base + 0.04, z - 0.009), (x + 0.009, base + 0.2 * size, z + 0.009), "iron", bevel=0.0)
    half = r * math.sin(math.pi / 8) + 0.008
    for i, x, z, _ in ring(8, r * math.cos(math.pi / 8), phase=math.pi / 8):
        turn = math.degrees(math.atan2(z, x))
        top = base + 0.19 * size
        part.box((x - 0.008, top - 0.008, z - half), (x + 0.008, top + 0.008, z + half), "iron", bevel=0.0,
                 turn=turn, pivot=(x, top, z))
    part.blob((0.0, base + 0.09 * size, 0.0), (0.11 * size, 0.07 * size, 0.11 * size), "ember_coals", rings=5,
              sides=10, seed=2, rough=0.2)
    for i, x, z, _ in ring(5, 0.05 * size, phase=0.6):
        part.blob((x, base + 0.15 * size, z), (0.035 * size, 0.03 * size, 0.035 * size), "ember_coals", rings=4,
                  sides=6, seed=i, rough=0.3)


def beacon_cairn():
    part = Part("landmark_beacon_cairn")
    cairn_stones(part)
    top = 1.84
    part.lathe([(0.05, 0.6), (0.044, top - 0.05), (0.036, top)], (0.0, 0.0), "timber_dark", sides=8)
    for y in (0.95, 1.4, top - 0.06):
        part.lathe([(0.054, y), (0.054, y + 0.03)], (0.0, 0.0), "iron", sides=8)
    for i, x, z, _ in ring(3, 0.0, phase=0.5):
        part.box((-0.014, 0.66, -0.014), (0.014, 1.12, 0.014), "timber", bevel=0.005, turn=i * 120 + 30,
                 tilt=18, pivot=(0.0, 1.12, 0.0))
    fire_basket(part, top, 1.3)
    for i, (y, z) in enumerate(((0.025, 0.36), (0.025, 0.42), (0.07, 0.39))):
        part.box((0.06, y - 0.024, z - 0.024), (0.32, y + 0.024, z + 0.024), "driftwood", bevel=0.02, turn=-20 + 8 * i,
                 pivot=(0.19, y, z))
    for i, x, z, _ in ring(5, 0.4, phase=2.2):
        if i != 1:
            part.blob((x, 0.015, z), (0.04, 0.03, 0.035), "rock", rings=4, sides=6, seed=i + 20, rough=0.2)
    return part.done()


def willow_trunk(part):
    """A short, thick, twisted bole with root flares and four limbs that fork into the crown."""
    willow_trunk_bole(part)
    limbs = [(15, 38, 0.095), (110, 30, 0.085), (200, 42, 0.09), (290, 34, 0.08), (60, 12, 0.07)]
    for turn, tilt, radius in limbs:
        part.box((-radius, 0.55, -radius), (radius, 1.28, radius), "bark", bevel=0.035, turn=turn, tilt=tilt,
                 pivot=(0.0, 0.58, 0.0))


def willow_trunk_bole(part):
    """The bole: root flares, burrs and the knuckles where the limbs leave it."""
    part.lathe([(0.23, 0.0), (0.2, 0.08), (0.17, 0.25), (0.18, 0.42), (0.21, 0.55), (0.16, 0.68)], (0.0, 0.0),
               "bark", sides=12)
    for i, x, z, _ in ring(6, 0.17, phase=0.3):
        part.blob((x, 0.03, z), (0.1, 0.06, 0.1), "bark", rings=4, sides=7, seed=i, rough=0.25)
    for i, x, z, _ in ring(5, 0.17, phase=1.1):
        part.blob((x * 0.8, 0.36 + 0.05 * (i % 2), z * 0.8), (0.07, 0.11, 0.07), "bark", rings=4, sides=7,
                  seed=i + 9, rough=0.3)
    for i, x, z, _ in ring(4, 0.24, phase=0.8):
        part.blob((x, 0.6, z), (0.08, 0.08, 0.08), "bark", rings=4, sides=7, seed=i + 30, rough=0.3)


def willow_crown(part):
    """A broad, low, soft dome of leaves whose rim hangs down into the curtain."""
    part.blob((0.0, 1.5, 0.0), (0.74, 0.36, 0.74), "willow_leaf", rings=8, sides=16, seed=4, rough=0.05)
    for i, x, z, _ in ring(12, 0.66, phase=0.2):
        part.blob((x, 1.3 + 0.04 * (i % 3), z), (0.24, 0.2, 0.24), "willow_leaf", rings=6, sides=9,
                  seed=i * 3, rough=0.06)
    for i, x, z, _ in ring(6, 0.32, phase=1.0):
        part.blob((x, 1.7 + 0.04 * (i % 2), z), (0.26, 0.16, 0.26), "willow_leaf", rings=6, sides=9,
                  seed=i * 5 + 1, rough=0.06)


def willow_curtain(part):
    """Thin strands hanging from the rim in three rings. Over the swing (south-east) they
    are short, so the swing and the trunk show from the usual view."""
    rings_of_strands = ((0.86, 64, 1.28, 0.48), (0.74, 52, 1.32, 0.56), (0.6, 40, 1.36, 0.7))
    for layer, (radius, count, top, low) in enumerate(rings_of_strands):
        for i, x, z, _ in ring(count, radius, phase=layer * 0.07):
            angle = math.degrees(math.atan2(z, x)) % 360
            wobble = 0.09 * math.sin(i * 2.7 + layer) + 0.06 * math.sin(i * 5.3)
            bottom = (1.02 if 15 < angle < 105 else low) + wobble
            width = 0.022 + 0.008 * ((i + layer) % 3)
            part.lathe([(width * 0.5, bottom), (width, bottom + 0.05), (width * 1.1, top)], (x, z), "willow_leaf",
                       sides=4, start=i * 23)


def swing(part):
    for x in (0.38, 0.58):
        part.box((x - 0.008, 0.24, 0.5), (x + 0.008, 1.0, 0.516), "rope", bevel=0.0)
    part.box((0.34, 0.215, 0.47), (0.62, 0.245, 0.545), "timber", bevel=0.008)
    part.box((0.28, 0.98, 0.48), (0.68, 1.04, 0.54), "bark", bevel=0.02, turn=12)


def ring_bench(part):
    """An eight-sided bench around the trunk, open on the swing side."""
    for i in range(8):
        if i == 1:
            continue
        turn = -i * 45
        part.box((0.29, 0.13, -0.13), (0.42, 0.16, 0.13), "timber", bevel=0.008, turn=turn, pivot=(0.0, 0.0, 0.0))
        part.box((0.33, 0.0, -0.015), (0.37, 0.13, 0.015), "timber_dark", bevel=0.005, turn=turn,
                 pivot=(0.0, 0.0, 0.0))


def great_willow():
    part = Part("landmark_great_willow")
    willow_trunk(part)
    willow_crown(part)
    willow_curtain(part)
    swing(part)
    ring_bench(part)
    for i, x, z, _ in ring(5, 0.66, phase=2.0):
        part.blob((x, 0.02, z), (0.09, 0.05, 0.08), "grass_tuft", rings=3, sides=7, seed=i, rough=0.25)
        for k in range(3):
            part.blob((x + 0.03 * (k - 1), 0.07, z + 0.02 * (k % 2)), (0.016, 0.014, 0.016),
                      ("flower_white", "flower_violet")[(i + k) % 2], rings=3, sides=5, seed=k, rough=0.1)
    return part.done()


def curve(points, steps):
    """Points of a Bezier curve over the control points (game space)."""
    result = []
    for k in range(steps + 1):
        t = k / steps
        layer = [tuple(p) for p in points]
        while len(layer) > 1:
            layer = [tuple((1 - t) * a[i] + t * b[i] for i in range(3)) for a, b in zip(layer, layer[1:])]
        result.append(layer[0])
    return result


def swing_side(x, z):
    """The swing hangs south-east; the twigs over it stay short."""
    return 15 < math.degrees(math.atan2(z, x)) % 360 < 105


def at_radius(heading, radius, height):
    return (math.cos(heading) * radius, height, math.sin(heading) * radius)


def winter_willow_limbs(part):
    """The bare frame: five limbs out of the bole fork into fifteen branches that climb to
    the crown, spread into a low dome and bow down at its rim; a side branch off each one
    fills the dome. Returns the points along the outer branches the twigs hang from."""
    hangs = []
    limbs = ((15, 0.085), (85, 0.075), (160, 0.08), (235, 0.075), (305, 0.08))
    for index, (heading, radius) in enumerate(limbs):
        angle = math.radians(heading)
        fork = at_radius(angle, 0.36, 1.08 + 0.05 * (index % 2))
        limb = curve([at_radius(angle, 0.04, 0.58), at_radius(angle, 0.16, 0.86), fork], 5)
        part.tube(limb, [radius * (1.0 - 0.07 * k) for k in range(6)], "bark", sides=8)
        part.blob(fork, (radius * 0.9, radius * 0.8, radius * 0.9), "bark", rings=4, sides=7, seed=index,
                  rough=0.2)
        for branch, spread in enumerate((-27, 2, 29)):
            turn = angle + math.radians(spread + 5 * ((index + branch) % 2))
            reach = 0.93 - 0.04 * ((index + branch) % 3)
            crest = 1.98 + 0.05 * ((index * 2 + branch) % 3)
            arch = curve([fork, at_radius(turn, 0.42, crest + 0.1), at_radius(turn, 0.78, crest),
                          at_radius(turn, reach, 1.42 + 0.04 * (branch % 2))], 9)
            base = radius * 0.55
            part.tube(arch, [base * (1.0 - 0.085 * k) for k in range(10)], "bark", sides=6)
            hangs.extend(arch[4:])
            side_turn = turn + math.radians(17 if branch % 2 == 0 else -17)
            start = arch[4]
            twig = curve([start, at_radius(side_turn, 0.72, start[1] + 0.06), at_radius(side_turn, 0.86, 1.5)], 5)
            part.tube(twig, [base * (0.55 - 0.08 * k) for k in range(6)], "bark", sides=5)
            hangs.extend(twig[2:])
    return hangs


def winter_willow_twigs(part, hangs):
    """Bare whips hanging from the branches, three from every point: ochre shoots, one in
    four white with hoarfrost. Thin and apart, so the frame shows through them."""
    for index, (x, y, z) in enumerate(hangs):
        distance = math.hypot(x, z) or 1.0
        out = (x / distance, z / distance)
        for k in range(3):
            seed = index * 3 + k
            lean = 0.025 * math.sin(seed * 2.3)
            side = (-out[1] * lean, out[0] * lean)
            floor_y = 1.05 if swing_side(x, z) else 0.5 + 0.12 * ((seed * 7) % 3)
            length = max(min(0.45 + 0.4 * ((seed * 37) % 10) / 10.0, y - floor_y), 0.12)
            top = (x + side[0], y - 0.01, z + side[1])
            spread = 0.03 + 0.025 * k
            path = [top,
                    (top[0] + out[0] * spread * 0.6, y - 0.1, top[2] + out[1] * spread * 0.6),
                    (top[0] + out[0] * spread, y - length * 0.55, top[2] + out[1] * spread),
                    (top[0] + out[0] * spread * 1.05, y - length, top[2] + out[1] * spread * 1.05)]
            name = "twig_rime" if seed % 4 == 0 else "willow_twig"
            part.tube(path, [0.011, 0.009, 0.006, 0.003], name, sides=4)


def great_willow_winter():
    """The great willow in winter: no leaves, so its frame carries the shape (the season
    view swaps it in). The same footprint, bole, swing and bench as the leafy tree."""
    part = Part("landmark_great_willow_winter")
    willow_trunk_bole(part)
    winter_willow_twigs(part, winter_willow_limbs(part))
    swing(part)
    ring_bench(part)
    return part.done()


def outcrop(part):
    """A lopsided, weathered outcrop: a broad base, a tall crag on the west shoulder, a lower
    east shoulder and a flattish crown for the frame, with faceted boulders at the foot."""
    masses = [(0.0, 0.22, 0.0, 0.84, 0.44, 0.7, 0.14), (-0.5, 0.52, -0.08, 0.4, 0.6, 0.48, 0.17),
              (0.52, 0.28, 0.2, 0.4, 0.42, 0.42, 0.16), (0.18, 0.5, -0.42, 0.5, 0.46, 0.34, 0.15),
              (-0.2, 0.3, 0.45, 0.46, 0.3, 0.3, 0.16), (0.05, 0.72, 0.02, 0.56, 0.32, 0.46, 0.12)]
    for i, (x, y, z, rx, ry, rz, rough) in enumerate(masses):
        part.blob((x, y, z), (rx, ry, rz), "rock", rings=6, sides=11, seed=i * 4 + 3, rough=rough)
    part.blob((0.02, 0.98, 0.0), (0.46, 0.2, 0.34), "rock", rings=6, sides=11, seed=17, rough=0.05)
    boulders = [(0.62, 0.06, 0.55, 0.16), (-0.7, 0.05, 0.45, 0.13), (0.78, 0.05, -0.3, 0.12), (-0.3, 0.04, 0.72, 0.1)]
    for i, (x, y, z, r) in enumerate(boulders):
        part.blob((x, y, z), (r, r * 0.8, r * 0.9), "rock", rings=4, sides=6, seed=i * 7 + 2, rough=0.25)
    patches = [("moss", 0.35, 0.62, 0.38, 0.16), ("moss", -0.55, 1.05, -0.1, 0.18), ("lichen", 0.2, 1.16, 0.15, 0.12),
               ("lichen", -0.3, 0.75, 0.42, 0.12), ("moss", 0.5, 0.55, -0.35, 0.15), ("lichen", 0.7, 0.35, 0.15, 0.1),
               ("moss", -0.2, 0.55, 0.62, 0.13), ("lichen", -0.75, 0.4, 0.2, 0.12)]
    for i, (name, x, y, z, r) in enumerate(patches):
        part.blob((x, y, z), (r, r * 0.25, r * 0.85), name, rings=4, sides=8, seed=i * 3, rough=0.25)


def rock_steps(part):
    """Stone steps that climb the south-east shoulder to the top."""
    for i in range(8):
        x = 0.74 - i * 0.065
        y = 0.12 + i * 0.13
        z = 0.66 - i * 0.055
        part.box((x - 0.12, y - 0.1, z - 0.12), (x + 0.06, y, z + 0.1), "stone", bevel=0.015, turn=-35)


def bell_frame(part):
    """A-framed timber gallows on sill beams, a small slate roof, the bronze bell and its rope."""
    for z in (-0.17, 0.17):
        part.box((-0.4, 1.12, z - 0.035), (0.4, 1.2, z + 0.035), "timber_dark", bevel=0.012)
    for x in (-0.33, 0.33):
        part.box((x - 0.04, 1.14, -0.17), (x + 0.04, 1.2, 0.17), "timber_dark", bevel=0.012)
        for z, lean in ((0.17, -15), (-0.17, 15)):
            part.box((x - 0.028, 1.16, z - 0.028), (x + 0.028, 1.86, z + 0.028), "timber", bevel=0.01, tilt=lean,
                     pivot=(x, 1.16, z))
        part.box((x - 0.022, 1.42, -0.12), (x + 0.022, 1.46, 0.12), "timber", bevel=0.008)
    part.box((-0.38, 1.82, -0.05), (0.38, 1.9, 0.05), "timber_dark", bevel=0.014)
    part.gable(-0.4, 0.4, -0.215, 0.215, 1.89, 2.02, "roof_slate", bevel=0.01)
    part.box((-0.41, 2.0, -0.025), (0.41, 2.045, 0.025), "timber_dark", bevel=0.01)
    part.box((-0.07, 1.74, -0.04), (0.07, 1.82, 0.04), "timber_dark", bevel=0.01)
    part.lathe([(0.152, 1.45), (0.156, 1.47), (0.13, 1.52), (0.104, 1.6), (0.094, 1.68), (0.07, 1.74),
                (0.0, 1.755)], (0.0, 0.0), "bronze", sides=18)
    part.lathe([(0.16, 1.45), (0.16, 1.462), (0.0, 1.462)], (0.0, 0.0), "bronze", sides=18)
    part.blob((0.0, 1.44, 0.0), (0.028, 0.028, 0.028), "iron", rings=4, sides=8, seed=1, rough=0.0)
    part.box((0.07, 1.78, -0.008), (0.24, 1.8, 0.008), "iron", bevel=0.0)
    part.box((0.228, 1.25, -0.007), (0.242, 1.79, 0.007), "rope", bevel=0.0)


def bell_rock():
    part = Part("landmark_bell_rock")
    outcrop(part)
    rock_steps(part)
    bell_frame(part)
    return part.done()


def main():
    kit.begin()
    builders = [beacon_cairn, great_willow, great_willow_winter, bell_rock]
    for index, builder in enumerate(builders):
        obj = builder()
        obj.location = (index * 4.0, 0, 0)
    kit.export("landmarks")


main()

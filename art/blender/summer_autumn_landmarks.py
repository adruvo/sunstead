"""Builds the landmarks of the summer and autumn islands into
assets/models/summer_autumn_landmarks.glb.

Usage: blender -b --factory-startup -P art/blender/summer_autumn_landmarks.py -- assets/models

Each landmark is one object named landmark_<id> with its origin in the middle of its
footprint on the ground (src/data/landmarks.gd). The scored boxes there hug these shapes.
"""

import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
import kit  # noqa: E402
from kit import Part, g  # noqa: E402
from mathutils import Matrix  # noqa: E402


def ring(count, radius, centre=(0.0, 0.0), phase=0.0):
    """Points around a centre in game (x, z), with their angle in degrees."""
    for i in range(count):
        angle = phase + 2 * math.pi * i / count
        yield i, centre[0] + radius * math.cos(angle), centre[1] + radius * math.sin(angle), math.degrees(angle)


def beam(part, x, p0, p1, name, thick=0.035, bevel=0.0):
    """A straight timber in the plane x = const from game (z, y) point p0 to p1."""
    dz = p1[0] - p0[0]
    dy = p1[1] - p0[1]
    length = math.hypot(dz, dy)
    mz = (p0[0] + p1[0]) / 2
    my = (p0[1] + p1[1]) / 2
    part.box((x - thick / 2, my - length / 2 - thick * 0.3, mz - thick / 2),
             (x + thick / 2, my + length / 2 + thick * 0.3, mz + thick / 2), name, bevel=bevel,
             tilt=math.degrees(math.atan2(dz, dy)), pivot=(x, my, mz))


def disc(part, centre, radius, thick, name, turn=0.0, lean=0.0, segments=16):
    """A flat cylinder standing on its rim: axis along game z, then leant back by lean degrees
    and turned about the vertical by turn degrees."""
    piece = bmesh.new()
    bmesh.ops.create_cone(piece, cap_ends=True, segments=segments, radius1=radius, radius2=radius, depth=thick)
    matrix = (Matrix.Translation(g(*centre)) @ Matrix.Rotation(math.radians(-turn), 4, "Z")
              @ Matrix.Rotation(math.radians(90 - lean), 4, "X"))
    part.take(piece, name, matrix)


def hull_point(x, u, keel, height, list_angle):
    """A point (z, y) on the hull section at x: u runs from the keel (0) to the gunwale
    (-1 north, 1 south). The whole section is heeled over to the south by list_angle."""
    width = 0.4 * math.sqrt(max(0.0, 1.0 - (x / 1.36) ** 2))
    side = 1 if u >= 0 else -1
    a = abs(u) * math.pi / 2
    z = side * width * math.sin(a)
    h = height * (1.0 - math.cos(a))
    heel = math.radians(list_angle)
    return (z * math.cos(heel) + h * math.sin(heel), keel + h * math.cos(heel) - z * math.sin(heel))


def wreck_ribs(part):
    """Frames along the keel, broken at uneven heights, deeper buried on the sea side."""
    keel = -0.12
    heights = [0.62, 0.8, 0.86, 0.9, 0.92, 0.92, 0.92, 0.9, 0.88, 0.84, 0.78, 0.7, 0.6]
    reach_north = [0.7, 1.0, 0.85, 1.0, 1.0, 0.6, 1.0, 0.95, 1.0, 0.7, 1.0, 0.9, 0.8]
    reach_south = [0.6, 0.7, 1.0, 0.55, 0.9, 1.0, 0.45, 0.85, 0.6, 1.0, 0.5, 0.8, 0.7]
    for i in range(13):
        x = -1.14 + i * 0.19
        for reach, side in ((reach_north[i], -1), (reach_south[i], 1)):
            steps = 4
            points = [hull_point(x, side * reach * k / steps, keel, heights[i], 6) for k in range(steps + 1)]
            for p0, p1 in zip(points, points[1:]):
                beam(part, x, p0, p1, "wet_wood" if i % 3 else "timber_dark")
    part.box((-1.3, keel - 0.04, -0.045), (1.3, keel + 0.08, 0.045), "wet_wood", bevel=0.015)
    part.box((-1.1, keel + 0.06, -0.05), (1.1, keel + 0.1, 0.05), "timber_dark", bevel=0.01)


def wreck_planks(part):
    """The strakes that are left: runs on the north side, a few short ones on the south."""
    runs = [(-0.85, 0.75, -0.35), (-0.95, 0.1, -0.55), (-0.3, 0.6, -0.75), (-0.75, -0.2, 0.4),
            (0.2, 0.75, 0.5), (-0.55, 0.0, -0.9)]
    for x0, x1, u in runs:
        steps = max(1, int((x1 - x0) / 0.19))
        for k in range(steps):
            xa = x0 + (x1 - x0) * k / steps
            xb = x0 + (x1 - x0) * (k + 1) / steps
            xm = (xa + xb) / 2
            z, y = hull_point(xm, u, -0.12, 0.9, 6)
            slope = math.degrees(math.atan2(1.0, 1.0)) * (abs(u) + 0.2) * (1 if u > 0 else -1)
            part.box((xa, y - 0.05, z - 0.012), (xb + 0.01, y + 0.05, z + 0.012), "wet_wood", bevel=0.006,
                     tilt=slope * 0.6, pivot=(xm, y, z))


def wreck_ends(part):
    """A curved stem at the bow (east) and a broken sternpost with a piece of transom."""
    stem = [(1.2, -0.12), (1.32, 0.15), (1.38, 0.45), (1.36, 0.72), (1.3, 0.84)]
    for (xa, ya), (xb, yb) in zip(stem, stem[1:]):
        length = math.hypot(xb - xa, yb - ya)
        lean = math.degrees(math.atan2(xb - xa, yb - ya))
        part.box(((xa + xb) / 2 - 0.035, (ya + yb) / 2 - length / 2 - 0.02, -0.035),
                 ((xa + xb) / 2 + 0.035, (ya + yb) / 2 + length / 2 + 0.02, 0.035), "wet_wood", bevel=0.012,
                 turn=90, tilt=-lean, pivot=((xa + xb) / 2, (ya + yb) / 2, 0.0))
    part.box((-1.33, -0.12, -0.035), (-1.26, 0.58, 0.035), "wet_wood", bevel=0.012)
    part.box((-1.36, 0.28, -0.3), (-1.3, 0.36, 0.12), "timber_dark", bevel=0.01)
    part.box((-1.36, 0.16, -0.26), (-1.3, 0.24, 0.24), "timber_dark", bevel=0.01, tilt=8, pivot=(-1.33, 0.2, 0.0))


def broken_mast(part):
    """The stump of the mast, leaning east, splintered at the top, with a rope hanging off."""
    part.box((0.41, -0.1, -0.045), (0.49, 1.4, 0.045), "timber_dark", bevel=0.025, turn=90, tilt=-4,
             pivot=(0.45, -0.1, 0.0))
    top = 1.4
    for i, (dx, h) in enumerate(((-0.02, 0.16), (0.015, 0.1), (0.03, 0.2), (-0.03, 0.07))):
        part.box((0.53 + dx - 0.012, top - 0.02, -0.018 + 0.012 * i), (0.53 + dx + 0.012, top + h, 0.0 + 0.012 * i),
                 "timber_dark", bevel=0.004, tilt=(i - 1.5) * 6, pivot=(0.53 + dx, top, 0.0))
    part.box((0.44, 0.88, -0.06), (0.58, 0.94, 0.06), "iron", bevel=0.01)
    for i in range(6):
        y = 1.05 - i * 0.11
        part.box((0.5 + i * 0.025, y - 0.06, -0.006 + i * 0.01), (0.512 + i * 0.025, y + 0.06, 0.006 + i * 0.01),
                 "rope", bevel=0.0, tilt=8, turn=90, pivot=(0.5 + i * 0.025, y, 0.0))


def wreck_litter(part):
    part.lathe([(0.07, -0.05), (0.085, 0.06), (0.075, 0.12)], (-0.7, 0.36), "wet_wood", sides=10)
    part.lathe([(0.088, 0.0), (0.088, 0.02)], (-0.7, 0.36), "iron", sides=10)
    for i, (x, z, turn) in enumerate(((0.95, 0.4, 25), (-0.2, -0.45, -15), (1.1, -0.35, 60))):
        part.box((x - 0.14, -0.02, z - 0.02), (x + 0.14, 0.03, z + 0.02), "driftwood", bevel=0.012, turn=turn)
    for i, (x, z) in enumerate(((-0.3, 0.38), (0.6, 0.4), (-1.05, -0.3), (0.2, -0.42), (1.2, 0.2))):
        part.blob((x, 0.0, z), (0.09, 0.03, 0.06), "moss", rings=3, sides=7, seed=i, rough=0.3)
    part.box((0.8, -0.02, 0.28), (0.83, 0.3, 0.31), "iron", bevel=0.006, tilt=-25, pivot=(0.815, 0.0, 0.29))
    part.box((0.73, 0.0, 0.25), (0.9, 0.04, 0.33), "iron", bevel=0.01)


def wreck():
    part = Part("landmark_wreck")
    wreck_ribs(part)
    wreck_planks(part)
    wreck_ends(part)
    broken_mast(part)
    wreck_litter(part)
    return part.done()


def tide_stone_body(part):
    """A tapering carved slab with a hole through its head."""
    layers = [(-0.05, 0.42, 0.25, 0.19, "stone_dark"), (0.4, 0.86, 0.235, 0.18, "stone"),
              (0.84, 1.14, 0.22, 0.17, "stone")]
    for y0, y1, hx, hz, name in layers:
        part.box((-hx, y0, -hz), (hx, y1, hz), name, bevel=0.045)
    for x0, x1 in ((-0.21, -0.07), (0.07, 0.21)):
        part.box((x0, 1.1, -0.16), (x1, 1.48, 0.16), "stone", bevel=0.04)
    part.box((-0.2, 1.44, -0.155), (0.2, 1.62, 0.155), "stone", bevel=0.06)
    part.blob((0.0, 1.62, 0.0), (0.19, 0.1, 0.15), "stone", rings=5, sides=10, seed=3, rough=0.05)
    for y in (1.12, 1.42):
        part.box((-0.09, y - 0.025, -0.17), (0.09, y + 0.025, 0.17), "stone_dark", bevel=0.02)


def tide_marks(part):
    """Dark grooves cut at three high-water lines, a green weed band at the foot, lichen,
    and white streaks running down from the head where the birds sit."""
    for y in (0.36, 0.56, 0.76):
        for side in (-1, 1):
            z = side * (0.19 if y < 0.42 else 0.18)
            part.box((-0.2, y, z - 0.006), (0.2, y + 0.02, z + 0.006), "stone_dark", bevel=0.0)
    part.box((-0.258, -0.05, -0.198), (0.258, 0.24, 0.198), "moss", bevel=0.045)
    for i, (x, y, side) in enumerate(((-0.1, 0.95, 1), (0.12, 0.7, 1), (0.05, 1.3, -1), (-0.12, 0.5, -1))):
        part.blob((x, y, side * 0.18), (0.07, 0.06, 0.015), "lichen", rings=3, sides=7, seed=i, rough=0.3)
    for i, (x, length) in enumerate(((-0.14, 0.32), (-0.02, 0.5), (0.11, 0.24), (0.16, 0.4))):
        for side in (-1, 1):
            part.box((x - 0.012, 1.58 - length, side * 0.158 - 0.006), (x + 0.012, 1.58, side * 0.158 + 0.006),
                     "guano", bevel=0.0)
    part.blob((0.0, 1.69, 0.0), (0.14, 0.03, 0.1), "guano", rings=3, sides=8, seed=5, rough=0.2)


def mooring_ring(part):
    """An iron ring hanging through the hole."""
    centre_y = 1.15
    radius = 0.13
    for i in range(12):
        a0 = 2 * math.pi * i / 12
        a1 = 2 * math.pi * (i + 1) / 12
        p0 = (radius * math.cos(a0), centre_y + radius * math.sin(a0))
        p1 = (radius * math.cos(a1), centre_y + radius * math.sin(a1))
        beam(part, 0.0, p0, p1, "iron", thick=0.022)


def seaweed(part, spots, seed):
    for i, (x, z) in enumerate(spots):
        part.blob((x, 0.02, z), (0.08, 0.04, 0.07), "pine_needles", rings=3, sides=7, seed=i + seed, rough=0.3)
        part.blob((x * 0.9, 0.1, z * 0.9), (0.03, 0.09, 0.03), "moss", rings=3, sides=5, seed=i, rough=0.3)


def tide_stone():
    part = Part("landmark_tide_stone")
    tide_stone_body(part)
    tide_marks(part)
    mooring_ring(part)
    seaweed(part, ((-0.24, 0.16), (0.2, 0.2), (0.25, -0.12), (-0.18, -0.2), (0.0, 0.23)), 0)
    for i, (x, z) in enumerate(((0.26, 0.05), (-0.27, -0.02))):
        part.blob((x, 0.0, z), (0.04, 0.03, 0.035), "rock", rings=3, sides=6, seed=i, rough=0.2)
    return part.done()


def standing_stone(part, cx, cz, height, seed):
    """A weathered menhir: a broad lumpy foot, a narrower leaning head, lichen and moss."""
    lean = 0.03 * math.sin(seed * 1.7)
    part.blob((cx, height * 0.3, cz), (0.14, height * 0.36, 0.12), "stone", rings=6, sides=8, seed=seed,
              rough=0.14)
    part.blob((cx + lean, height * 0.62, cz - lean), (0.11, height * 0.36, 0.1), "stone", rings=6, sides=8,
              seed=seed + 5, rough=0.14)
    part.blob((cx + 0.07, height * 0.55, cz + 0.06), (0.06, 0.08, 0.05), "lichen", rings=3, sides=7, seed=seed,
              rough=0.3)
    part.blob((cx - 0.08, height * 0.3, cz - 0.05), (0.05, 0.06, 0.05), "lichen", rings=3, sides=7,
              seed=seed + 1, rough=0.3)
    part.blob((cx, 0.02, cz), (0.16, 0.05, 0.16), "moss", rings=3, sides=8, seed=seed, rough=0.25)


def small_cairn(part):
    part.blob((0.0, 0.15, 0.0), (0.22, 0.26, 0.22), "stone_dark", rings=5, sides=9, seed=1, rough=0.1)
    courses = [(0.0, 0.2, 0.1, 8), (0.13, 0.15, 0.09, 7), (0.25, 0.1, 0.08, 5), (0.36, 0.05, 0.07, 3)]
    for course, (y, radius, size, count) in enumerate(courses):
        for i, x, z, _ in ring(count, radius, phase=course * 0.5):
            part.blob((x, y + size * 0.45, z), (size * 1.1, size * 0.55, size * 0.9),
                      "stone" if (i + course) % 3 else "stone_dark", rings=4, sides=7, seed=i * 5 + course,
                      rough=0.16)
    part.blob((0.0, 0.47, 0.0), (0.08, 0.06, 0.07), "stone", rings=4, sides=7, seed=9, rough=0.12)
    part.blob((0.05, 0.53, 0.0), (0.05, 0.015, 0.04), "lichen", rings=3, sides=6, seed=2, rough=0.2)


def stone_ring():
    part = Part("landmark_stone_ring")
    for i, x, z, angle in ring(6, 1.1):
        standing_stone(part, x, z, 1.0 if i % 2 == 0 else 0.8, i * 3)
    small_cairn(part)
    for i, x, z, _ in ring(9, 0.62, phase=0.3):
        part.blob((x, 0.0, z), (0.05, 0.02, 0.04), "rock", rings=3, sides=6, seed=i, rough=0.25)
    for i, x, z, _ in ring(5, 0.85, phase=0.9):
        part.blob((x, 0.02, z), (0.08, 0.05, 0.07), "grass_tuft", rings=3, sides=6, seed=i, rough=0.3)
    return part.done()


def mill_drum(part):
    """Round coursed wall on a plinth, a wide door for the horse, small windows."""
    part.lathe([(0.8, 0.0), (0.8, 0.08), (0.0, 0.09)], (0.0, 0.0), "stone_dark", sides=24)
    for i in range(6):
        y0 = 0.08 + i * 0.11
        r = 0.76 if i % 2 == 0 else 0.755
        part.lathe([(r, y0), (r, y0 + 0.112)], (0.0, 0.0), "stone" if i % 2 == 0 else "stone_warm", sides=24,
                   start=i * 7)
    part.box((-0.2, 0.0, 0.7), (0.2, 0.52, 0.8), "stone", bevel=0.02)
    part.box((-0.16, 0.02, 0.76), (0.16, 0.46, 0.81), "door", bevel=0.01)
    for x in (-0.06, 0.06):
        part.box((x - 0.004, 0.03, 0.8), (x + 0.004, 0.45, 0.815), "timber_dark", bevel=0.0)
    part.box((-0.16, 0.2, 0.805), (0.16, 0.23, 0.82), "iron", bevel=0.0)
    for angle in (-50, 50, 140):
        a = math.radians(angle + 90)
        x = 0.765 * math.cos(a)
        z = 0.765 * math.sin(a)
        part.box((x - 0.06, 0.42, z - 0.06), (x + 0.06, 0.56, z + 0.06), "stone", bevel=0.012, turn=-angle)
        part.box((x - 0.04, 0.44, z - 0.065), (x + 0.04, 0.54, z + 0.065), "glass", bevel=0.0, turn=-angle)


def mill_roof(part):
    """Conical thatch in three tiers with a rope-bound crown and an apple weather vane."""
    tiers = [[(0.9, 0.72), (0.9, 0.76), (0.66, 0.92), (0.62, 0.9)],
             [(0.66, 0.9), (0.66, 0.94), (0.42, 1.12), (0.38, 1.1)],
             [(0.42, 1.1), (0.42, 1.14), (0.16, 1.35), (0.0, 1.38)]]
    for k, profile in enumerate(tiers):
        part.lathe(profile, (0.0, 0.0), "roof_thatch", sides=24, start=k * 5)
    part.lathe([(0.13, 1.33), (0.13, 1.4), (0.08, 1.45), (0.0, 1.46)], (0.0, 0.0), "roof_thatch", sides=12)
    for y in (1.36, 1.4):
        part.lathe([(0.135, y), (0.135, y + 0.014)], (0.0, 0.0), "rope", sides=12)
    part.box((-0.005, 1.45, -0.005), (0.005, 1.62, 0.005), "iron", bevel=0.0)
    part.blob((0.0, 1.56, 0.0), (0.035, 0.035, 0.035), "fruit_red", rings=4, sides=8, seed=0, rough=0.05)
    part.box((0.0, 1.595, -0.004), (0.1, 1.61, 0.004), "iron", bevel=0.0)


def barrel(part, x, z, y=0.0, radius=0.09, height=0.2):
    part.lathe([(radius * 0.88, y), (radius, y + height / 2), (radius * 0.88, y + height)], (x, z), "timber",
               sides=12)
    for share in (0.15, 0.85):
        part.lathe([(radius * 0.96, y + height * share), (radius * 0.96, y + height * share + 0.015)], (x, z),
                   "iron", sides=12)
    part.lathe([(radius * 0.8, y + height - 0.01), (0.0, y + height - 0.005)], (x, z), "timber_dark", sides=12)


def apples(part, x, z):
    part.lathe([(0.07, 0.0), (0.1, 0.08), (0.095, 0.09), (0.0, 0.05)], (x, z), "basket", sides=12)
    for i, ax, az, _ in ring(7, 0.055, (x, z), phase=0.4):
        part.blob((ax, 0.09, az), (0.026, 0.026, 0.026), "fruit_red" if i % 3 else "fruit_gold", rings=4, sides=6,
                  seed=i, rough=0.05)
    part.blob((x, 0.11, z), (0.026, 0.026, 0.026), "fruit_red", rings=4, sides=6, seed=9, rough=0.05)
    for i, (dx, dz) in enumerate(((0.13, 0.02), (0.1, 0.1), (-0.05, 0.13))):
        part.blob((x + dx, 0.022, z + dz), (0.024, 0.024, 0.024), "fruit_red", rings=4, sides=6, seed=i,
                  rough=0.05)


def cider_mill():
    part = Part("landmark_cider_mill")
    mill_drum(part)
    mill_roof(part)
    disc(part, (-0.6, 0.27, 0.6), 0.27, 0.09, "stone", turn=-45, lean=14, segments=18)
    disc(part, (-0.6, 0.27, 0.6), 0.06, 0.1, "stone_dark", turn=-45, lean=14, segments=10)
    barrel(part, 0.6, 0.6)
    barrel(part, 0.73, 0.42, radius=0.08, height=0.18)
    barrel(part, 0.62, 0.55, y=0.2, radius=0.075, height=0.16)
    apples(part, 0.36, 0.78)
    part.box((-0.75, 0.0, -0.62), (-0.55, 0.1, -0.5), "timber", bevel=0.01, turn=40)
    return part.done()


def stack_layers(part, layers, seed):
    """A pillar of stacked, weathered rock bands, each a little off the last, broken up by a
    few upright buttresses."""
    for i, (y, rx, rz, dx, dz) in enumerate(layers):
        name = "rock" if i % 3 else "stone_dark"
        part.blob((dx, y, dz), (rx, 0.3, rz), name, rings=6, sides=9, seed=seed + i * 3, rough=0.2)
    for k in range(5):
        index = (k * 3 + seed) % (len(layers) - 2) + 1
        y, rx, rz, dx, dz = layers[index]
        angle = k * 1.26 + seed
        part.blob((dx + rx * 0.72 * math.cos(angle), y, dz + rz * 0.72 * math.sin(angle)),
                  (rx * 0.38, 0.62, rz * 0.38), "rock", rings=6, sides=8, seed=k + seed, rough=0.2)


def guano(part, layers, picks, seed):
    """White droppings on the upper rim of some bands, with a smear running down below each."""
    for k, index in enumerate(picks):
        y, rx, rz, dx, dz = layers[index]
        angle = seed + k * 2.4
        x = dx + rx * 0.72 * math.cos(angle)
        z = dz + rz * 0.72 * math.sin(angle)
        part.blob((x, y + 0.2, z), (0.1, 0.03, 0.09), "guano", rings=3, sides=7, seed=k + seed, rough=0.25)
        part.blob((dx + rx * 0.82 * math.cos(angle), y - 0.02, dz + rz * 0.82 * math.sin(angle)), (0.05, 0.16, 0.05),
                  "guano", rings=4, sides=6, seed=k, rough=0.2)


def stack_profile(count, base, top_share, seed):
    layers = []
    for i in range(count):
        y = -1.05 + i * 0.36
        shrink = 1.0 - (1.0 - top_share) * i / (count - 1)
        wobble = 0.86 + 0.14 * math.sin(i * 2.1 + seed)
        layers.append((y, base[0] * shrink * wobble, base[1] * shrink * (0.86 + 0.14 * math.cos(i * 1.7 + seed)),
                       0.05 * math.sin(i * 1.3 + seed), 0.05 * math.cos(i * 0.9 + seed)))
    return layers


def sea_stack():
    part = Part("landmark_sea_stack")
    layers = stack_profile(11, (0.38, 0.36), 0.72, 1)
    stack_layers(part, layers, 7)
    part.blob((0.02, 2.75, 0.02), (0.24, 0.16, 0.22), "rock", rings=5, sides=10, seed=3, rough=0.1)
    part.blob((0.02, 2.88, 0.02), (0.19, 0.05, 0.17), "lichen", rings=4, sides=9, seed=4, rough=0.2)
    part.blob((-0.06, 2.92, 0.04), (0.08, 0.04, 0.07), "grass_tuft", rings=3, sides=7, seed=5, rough=0.3)
    guano(part, layers, (4, 6, 7, 8, 9, 10), 0.6)
    return part.done()


def nest(part, x, z, y, seed):
    """A heap of sticks laid in a ring, with a dark cup."""
    part.blob((x, y + 0.04, z), (0.12, 0.05, 0.11), "timber_dark", rings=3, sides=8, seed=seed, rough=0.25)
    for i in range(8):
        angle = i * 45 + seed * 13
        name = "driftwood" if (i + seed) % 3 == 0 else "timber_dark"
        part.box((x - 0.13, y + 0.04 + 0.014 * (i % 3), z - 0.01), (x + 0.13, y + 0.064 + 0.014 * (i % 3), z + 0.01),
                 name, bevel=0.0, turn=angle, tilt=(i % 3 - 1) * 8, pivot=(x, y, z))
    part.blob((x, y + 0.09, z), (0.06, 0.014, 0.055), "door_dark", rings=3, sides=7, seed=seed, rough=0.1)


def rookery_stack():
    part = Part("landmark_rookery_stack")
    layers = stack_profile(9, (0.8, 0.74), 0.92, 4)
    stack_layers(part, layers, 21)
    part.blob((0.0, 2.0, 0.0), (0.72, 0.16, 0.66), "rock", rings=5, sides=12, seed=8, rough=0.08)
    part.blob((0.0, 2.1, 0.0), (0.66, 0.08, 0.6), "mound", rings=5, sides=12, seed=9, rough=0.1)
    for i, (x, z) in enumerate(((-0.33, -0.24), (0.05, -0.27), (0.36, -0.12), (-0.32, 0.18), (0.0, 0.08),
                                (0.3, 0.24))):
        nest(part, x, z, 2.12, i)
    guano(part, layers, (3, 5, 6, 7, 8, 8), 1.1)
    for i, x, z, _ in ring(6, 0.62, phase=0.5):
        part.blob((x, 2.12, z), (0.07, 0.04, 0.06), "grass_tuft", rings=3, sides=6, seed=i, rough=0.3)
    return part.done()


def main():
    kit.begin()
    builders = [wreck, tide_stone, stone_ring, cider_mill, sea_stack, rookery_stack]
    for index, builder in enumerate(builders):
        obj = builder()
        obj.location = (index * 4.0, 0, 0)
    kit.export("summer_autumn_landmarks")


main()

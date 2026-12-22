"""Spring buildings for buildings.py: beehives and the glasshouse (3 variants each).

Imported by buildings.py, which exports them with the others into buildings.glb."""

import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from kit import Part  # noqa: E402
from building_parts import tile_roof, window  # noqa: E402


def skep(part, cx, cz, base, height=0.29, radius=0.105):
    """A coiled straw skep: a dome of fat straw rolls with a dark entrance at the front."""
    coils = 6
    profile = [(radius * 0.92, base)]
    for coil in range(coils):
        for step, bulge in ((0.5, 1.04), (1.0, 0.95)):
            share = (coil + step) / (coils + 0.6)
            r = radius * math.sqrt(max(0.0, 1.0 - share ** 2.2)) * bulge
            profile.append((r, base + height * share))
    profile.append((0.0, base + height))
    part.lathe(profile, (cx, cz), "hive_straw", sides=16)
    part.box((cx - 0.032, base, cz + radius - 0.03), (cx + 0.032, base + 0.04, cz + radius + 0.008), "door_dark",
             bevel=0.008)
    part.lathe([(0.018, base + height - 0.01), (0.012, base + height + 0.025), (0.0, base + height + 0.03)],
               (cx, cz), "hive_straw", sides=8)


def box_hive(part, cx, cz, base, paint, roof, lifts=3):
    """A painted wooden box hive: floor, landing board, flared lifts and a small gable roof."""
    part.box((cx - 0.09, base, cz - 0.09), (cx + 0.09, base + 0.03, cz + 0.1), "timber_dark", bevel=0.006)
    part.box((cx - 0.07, base + 0.004, cz + 0.08), (cx + 0.07, base + 0.016, cz + 0.145), "timber", bevel=0.003,
             tilt=-10, pivot=(cx, base + 0.016, cz + 0.08))
    y = base + 0.03
    for _ in range(lifts):
        part.box((cx - 0.1, y, cz - 0.1), (cx + 0.1, y + 0.072, cz + 0.1), paint, bevel=0.008)
        part.box((cx - 0.108, y, cz - 0.108), (cx + 0.108, y + 0.016, cz + 0.108), paint, bevel=0.004)
        y += 0.075
    part.box((cx - 0.06, base + 0.03, cz + 0.098), (cx + 0.06, base + 0.044, cz + 0.11), "door_dark", bevel=0.0)
    part.box((cx - 0.112, y, cz - 0.112), (cx + 0.112, y + 0.018, cz + 0.112), paint, bevel=0.005)
    part.gable(cx - 0.118, cx + 0.118, cz - 0.122, cz + 0.122, y + 0.016, y + 0.075, roof, bevel=0.004)
    part.box((cx - 0.122, y + 0.07, cz - 0.012), (cx + 0.122, y + 0.084, cz + 0.012), roof, bevel=0.004)


def hive_bench(part):
    for x in (0.2, 0.8):
        for z in (0.4, 0.6):
            part.box((x - 0.018, 0.0, z - 0.018), (x + 0.018, 0.11, z + 0.018), "timber_dark", bevel=0.005)
        part.box((x - 0.02, 0.07, 0.38), (x + 0.02, 0.095, 0.62), "timber_dark", bevel=0.005)
    part.box((0.13, 0.1, 0.37), (0.87, 0.14, 0.63), "timber", bevel=0.01)


def flower_patch(part, spots, seed):
    """Clumps of lavender and meadow flowers in front of the hives."""
    for i, (x, z) in enumerate(spots):
        colour = ("flower_violet", "flower_white", "flower_violet", "flower_red")[(i + seed) % 4]
        part.blob((x, 0.03, z), (0.05, 0.035, 0.04), "leaf_green", rings=4, sides=7, seed=i + seed, rough=0.2)
        for k in range(5):
            angle = k * 1.26 + i
            fx = x + 0.03 * math.cos(angle)
            fz = z + 0.025 * math.sin(angle)
            top = 0.08 + 0.015 * ((k + i) % 3)
            part.box((fx - 0.003, 0.02, fz - 0.003), (fx + 0.003, top, fz + 0.003), "grass_blade", bevel=0.0)
            part.blob((fx, top + 0.008, fz), (0.011, 0.02, 0.011), colour, rings=3, sides=5, seed=k + i,
                      rough=0.15)


def bee_shelter(part):
    """Open lean-to over the bench: back boards, four posts, a thatched mono-pitch roof."""
    for i in range(7):
        x = 0.14 + i * 0.104
        part.box((x, 0.0, 0.33), (x + 0.102, 0.53, 0.36), "planks_dark", bevel=0.005)
    for x in (0.14, 0.86):
        part.box((x - 0.02, 0.0, 0.33), (x + 0.02, 0.56, 0.37), "timber_dark", bevel=0.006)
        part.box((x - 0.018, 0.0, 0.64), (x + 0.018, 0.5, 0.676), "timber_dark", bevel=0.006)
        part.box((x - 0.016, 0.48, 0.34), (x + 0.016, 0.51, 0.68), "timber_dark", bevel=0.005, tilt=-8,
                 pivot=(x, 0.5, 0.34))
    part.box((0.09, 0.52, 0.29), (0.91, 0.59, 0.75), "roof_thatch", bevel=0.032, tilt=-11, pivot=(0.5, 0.59, 0.29))
    part.box((0.08, 0.56, 0.28), (0.92, 0.62, 0.34), "roof_thatch", bevel=0.028)
    for x in (0.25, 0.5, 0.75):
        part.box((x - 0.006, 0.585, 0.29), (x + 0.006, 0.6, 0.72), "rope", bevel=0.0, tilt=-11,
                 pivot=(x, 0.59, 0.29))


def beehives(variant):
    part = Part("beehives_%d" % variant)
    hive_bench(part)
    base = 0.14
    if variant == 0:
        bee_shelter(part)
        for x in (0.27, 0.5, 0.73):
            skep(part, x, 0.5, base)
        flower_patch(part, ((0.2, 0.71), (0.38, 0.72), (0.62, 0.71), (0.8, 0.7)), 0)
    elif variant == 1:
        for x, paint, roof in ((0.26, "paint_white_wood", "roof_slate"), (0.5, "paint_blue", "paint_white_wood"),
                               (0.74, "paint_green", "roof_terracotta")):
            box_hive(part, x, 0.5, base, paint, roof, lifts=3 if x != 0.5 else 4)
        flower_patch(part, ((0.18, 0.71), (0.34, 0.7), (0.5, 0.72), (0.66, 0.7), (0.82, 0.71)), 1)
    else:
        skep(part, 0.26, 0.5, base, height=0.27, radius=0.1)
        box_hive(part, 0.5, 0.5, base, "paint_white_wood", "roof_slate", lifts=3)
        skep(part, 0.74, 0.5, base, height=0.31, radius=0.11)
        water_bowl(part, 0.8, 0.7)
        flower_patch(part, ((0.2, 0.71), (0.36, 0.72), (0.56, 0.7)), 2)
    return part.done()


def water_bowl(part, x, z):
    part.lathe([(0.04, 0.0), (0.065, 0.045), (0.06, 0.05), (0.0, 0.05)], (x, z), "stone", sides=12)
    part.lathe([(0.052, 0.04), (0.0, 0.043)], (x, z), "glass_dark", sides=12)
    for i in range(3):
        angle = i * 2.1
        part.blob((x + 0.025 * math.cos(angle), 0.05, z + 0.025 * math.sin(angle)), (0.012, 0.008, 0.012), "rock",
                  rings=3, sides=5, seed=i, rough=0.2)


EAVE = 0.62
RIDGE = 0.86
FRONT = 0.86
BACK = 0.14


def slope_pane(part, x0, x1, s0, s1, side, name, lift=0.0, thick=0.012):
    """A flat piece on one roof slope (side 1 south, -1 north) from share s0 to s1 of the way
    from eave to ridge. lift raises it above the glass."""
    run = (FRONT - BACK) / 2
    rise = RIDGE - EAVE
    length = math.hypot(run, rise)
    angle = math.degrees(math.atan2(rise, run))
    eave_z = FRONT if side == 1 else BACK
    y = EAVE + lift
    if side == 1:
        low, high = (x0, y, eave_z - length * s1), (x1, y + thick, eave_z - length * s0)
    else:
        low, high = (x0, y, eave_z + length * s0), (x1, y + thick, eave_z + length * s1)
    part.box(low, high, name, bevel=0.0, tilt=angle * side, pivot=((x0 + x1) / 2, EAVE, eave_z))


def open_vent(part, x0, x1, side, frame, opening=22):
    """A roof light hinged at the ridge with its lower edge propped up."""
    run = (FRONT - BACK) / 2
    rise = RIDGE - EAVE
    length = math.hypot(run, rise) * 0.36
    angle = math.degrees(math.atan2(rise, run)) - opening
    mid = (FRONT + BACK) / 2
    y = RIDGE + 0.004
    if side == 1:
        low, high = (x0, y, mid), (x1, y + 0.012, mid + length)
    else:
        low, high = (x0, y, mid - length), (x1, y + 0.012, mid)
    pivot = ((x0 + x1) / 2, RIDGE, mid)
    part.box(low, high, "glass_clear", bevel=0.0, tilt=angle * side, pivot=pivot)
    for x in (x0, x1 - 0.014):
        part.box((x, low[1], low[2]), (x + 0.014, high[1] + 0.008, high[2]), frame, bevel=0.0, tilt=angle * side,
                 pivot=pivot)


def glass_plants(part, x0, x1, seed):
    """Herbs and peppers along both long walls and tall tomatoes down the middle. The leaves
    along the walls press against the panes, so the greenery reads through the glass."""
    for z, lean in ((0.24, -1), (0.76, 1)):
        count = int((x1 - x0) / 0.12)
        for i in range(count):
            x = x0 + 0.07 + i * (x1 - x0 - 0.14) / max(1, count - 1)
            kind = ("herbs", "peppers", "leaf_green", "herbs")[(i + seed + int(z * 10)) % 4]
            tall = 0.06 + 0.025 * ((i * 7 + seed) % 3)
            leaves = "leaf_green" if kind == "peppers" else kind
            part.blob((x, 0.33 + tall, z + lean * 0.05), (0.062, tall + 0.03, 0.06), leaves, rings=4, sides=7,
                      seed=i + seed, rough=0.2)
            if kind == "peppers":
                for k in range(2):
                    part.blob((x - 0.02 + 0.04 * k, 0.38 + 0.03 * k, z + lean * 0.1), (0.014, 0.026, 0.014),
                              "peppers", rings=3, sides=5, seed=k, rough=0.1)
    count = int((x1 - x0) / 0.4)
    for i in range(count):
        x = x0 + 0.2 + i * (x1 - x0 - 0.4) / max(1, count - 1)
        part.box((x - 0.006, 0.31, 0.494), (x + 0.006, 0.74, 0.506), "timber", bevel=0.0)
        for k in range(3):
            part.blob((x + 0.02 * (k - 1), 0.42 + k * 0.1, 0.5), (0.065, 0.065, 0.06), "leaf_green", rings=4,
                      sides=7, seed=i * 3 + k + seed, rough=0.2)
        part.blob((x + 0.045, 0.52, 0.54), (0.02, 0.02, 0.02), "fruit_red", rings=3, sides=5, seed=i)
        part.blob((x - 0.035, 0.63, 0.46), (0.02, 0.02, 0.02), "fruit_red", rings=3, sides=5, seed=i + 1)


def glass_walls(part, x0, x1, frame, bays):
    """Glass sides and gables over the low wall, with glazing bars, rails and gutters."""
    for z0, z1 in ((BACK + 0.01, BACK + 0.022), (FRONT - 0.022, FRONT - 0.01)):
        part.box((x0, 0.31, z0), (x1, EAVE, z1), "glass_clear", bevel=0.0)
    for x in (x0, x1 - 0.012):
        part.box((x, 0.31, BACK + 0.01), (x + 0.012, EAVE, FRONT - 0.01), "glass_clear", bevel=0.0)
        part.gable(x, x + 0.012, BACK + 0.01, FRONT - 0.01, EAVE, RIDGE - 0.012, "glass_clear", bevel=0.0)
    step = (x1 - x0) / bays
    for i in range(bays + 1):
        x = min(x1 - 0.009, max(x0 + 0.009, x0 + i * step))
        for z in (BACK + 0.016, FRONT - 0.016):
            part.box((x - 0.009, 0.3, z - 0.012), (x + 0.009, EAVE, z + 0.012), frame, bevel=0.0)
        for side in (-1, 1):
            slope_pane(part, x - 0.008, x + 0.008, -0.03, 1.0, side, frame, lift=0.012, thick=0.014)
    for z in (BACK + 0.016, FRONT - 0.016):
        part.box((x0, 0.465, z - 0.011), (x1, 0.475, z + 0.011), frame, bevel=0.0)
        part.box((x0 - 0.01, EAVE - 0.02, z - 0.016), (x1 + 0.01, EAVE + 0.008, z + 0.016), frame, bevel=0.004)
    for x in (x0 + 0.006, x1 - 0.006):
        for z in (0.33, 0.5, 0.67):
            part.box((x - 0.008, 0.3, z - 0.008), (x + 0.008, EAVE + (0.18 if z == 0.5 else 0.06), z + 0.008),
                     frame, bevel=0.0)
        part.box((x - 0.008, 0.465, BACK + 0.01), (x + 0.008, 0.475, FRONT - 0.01), frame, bevel=0.0)
    for z in (BACK - 0.006, FRONT + 0.006):
        part.box((x0 - 0.01, EAVE - 0.03, z - 0.012), (x1 + 0.01, EAVE - 0.005, z + 0.012), "iron", bevel=0.004)


def glass_roof(part, x0, x1, frame, bays, vents):
    """Glass slopes in bays; the bays named in vents get an open roof light on that side."""
    step = (x1 - x0) / bays
    for i in range(bays):
        a = x0 + i * step
        b = a + step
        for side in (-1, 1):
            upper = 1.0 if (i, side) not in vents else 0.62
            slope_pane(part, a, b, 0.0, upper, side, "glass_clear")
            if (i, side) in vents:
                open_vent(part, a + 0.01, b - 0.01, side, frame)
    part.box((x0 - 0.01, RIDGE - 0.02, 0.485), (x1 + 0.01, RIDGE + 0.018, 0.515), frame, bevel=0.005)


def cresting(part, x0, x1, base):
    """Victorian iron cresting along the ridge and a finial at each end."""
    count = int((x1 - x0) / 0.06)
    for i in range(count + 1):
        x = x0 + i * (x1 - x0) / count
        tall = 0.05 if i % 2 == 0 else 0.032
        part.box((x - 0.005, base, 0.496), (x + 0.005, base + tall, 0.504), "iron", bevel=0.0)
    part.box((x0, base + 0.024, 0.497), (x1, base + 0.03, 0.503), "iron", bevel=0.0)
    for x in (x0, x1):
        part.lathe([(0.012, base - 0.01), (0.012, base + 0.06), (0.024, base + 0.08), (0.0, base + 0.12)], (x, 0.5),
                   "iron", sides=8)


def glass_door(part, x, facing, frame):
    """A part-glazed door in the end wall at x, facing east (1) or west (-1)."""
    out = 0.022 * facing
    part.box((min(x, x + out) - 0.004, 0.0, 0.39), (max(x, x + out) + 0.004, 0.58, 0.61), frame, bevel=0.006)
    part.box((min(x, x + out * 1.3), 0.3, 0.42), (max(x, x + out * 1.3), 0.55, 0.58), "glass_clear", bevel=0.0)
    part.box((min(x, x + out * 1.5), 0.3, 0.495), (max(x, x + out * 1.5), 0.55, 0.505), frame, bevel=0.0)
    part.box((min(x, x + out * 1.6), 0.26, 0.42), (max(x, x + out * 1.6), 0.275, 0.435), "brass", bevel=0.0)
    part.box((min(x, x + 0.08 * facing), 0.0, 0.36), (max(x, x + 0.08 * facing), 0.03, 0.64), "stone",
             bevel=0.008)


def potting_shed(part, x0, x1):
    """Timber shed at the west end with a tiled roof, a stove pipe and its own door."""
    part.box((x0 - 0.01, 0.0, 0.13), (x1 + 0.01, 0.06, 0.87), "stone_dark", bevel=0.012)
    for i in range(7):
        z = 0.15 + i * 0.1
        part.box((x0, 0.05, z), (x1, 0.5, z + 0.099), "planks_dark", bevel=0.005)
    part.gable(x0 + 0.01, x1, 0.15, 0.85, 0.5, 0.8, "planks_dark", bevel=0.0)
    tile_roof(part, x0 - 0.01, x1 + 0.01, 0.1, 0.9, 0.5, 0.85, "roof_terracotta", rows=4, overhang=0.02)
    part.box((x0 - 0.022, 0.02, 0.4), (x0 + 0.004, 0.4, 0.58), "paint_green", bevel=0.008)
    part.box((x0 - 0.03, 0.2, 0.54), (x0 - 0.02, 0.215, 0.56), "brass", bevel=0.0)
    window(part, (x0 + x1) / 2, 0.33, 0.85, 1, frame="paint_green", w=0.14, h=0.12)
    part.lathe([(0.018, 0.7), (0.018, 0.96), (0.03, 0.97), (0.03, 0.99)], (x0 + 0.12, 0.3), "iron", sides=8)
    part.box((x0 - 0.06, 0.0, 0.72), (x0 + 0.0, 0.08, 0.86), "planks_dark", bevel=0.008)
    for i, z in enumerate((0.74, 0.8)):
        part.lathe([(0.022, 0.08), (0.028, 0.12)], (x0 - 0.03, z), "roof_terracotta", sides=8)
        part.blob((x0 - 0.03, 0.14, z), (0.028, 0.03, 0.028), "herbs", rings=4, sides=6, seed=i, rough=0.2)


def ridge_lantern(part, x0, x1, frame):
    """A raised roof light along the ridge with louvred glass sides and its own small gable."""
    top = RIDGE + 0.07
    for z in (0.44, 0.548):
        part.box((x0, RIDGE - 0.01, z), (x1, top, z + 0.012), "glass_clear", bevel=0.0)
    count = int((x1 - x0) / 0.14)
    for i in range(count + 1):
        x = x0 + i * (x1 - x0) / count
        for z in (0.44, 0.548):
            part.box((x - 0.007, RIDGE - 0.01, z - 0.004), (x + 0.007, top, z + 0.016), frame, bevel=0.0)
    part.gable(x0 - 0.02, x1 + 0.02, 0.41, 0.59, top, top + 0.05, "glass_clear", bevel=0.0)
    part.box((x0 - 0.03, top - 0.008, 0.405), (x1 + 0.03, top + 0.004, 0.595), frame, bevel=0.003)
    part.box((x0 - 0.03, top + 0.045, 0.49), (x1 + 0.03, top + 0.06, 0.51), frame, bevel=0.004)
    return top + 0.06


def glasshouse(variant):
    part = Part("glasshouse_%d" % variant)
    frame = ["paint_white_wood", "paint_green", "iron"][variant]
    wall = ["brick", "stone", "brick"][variant]
    x0 = 0.62 if variant == 1 else 0.1
    x1 = 1.9
    part.box((x0, 0.0, BACK), (x1, 0.29, FRONT), wall, bevel=0.015)
    part.box((x0 - 0.02, 0.27, BACK - 0.02), (x1 + 0.02, 0.31, FRONT + 0.02), "stone", bevel=0.01)
    glass_plants(part, x0, x1, variant * 5)
    bays = round((x1 - x0) / 0.2)
    glass_walls(part, x0, x1, frame, bays)
    if variant == 0:
        vents = {(1, 1), (3, 1), (5, 1), (7, 1), (2, -1), (6, -1)}
        glass_roof(part, x0, x1, frame, bays, vents)
        cresting(part, x0, x1, RIDGE + 0.018)
        glass_door(part, x1, 1, frame)
    elif variant == 1:
        glass_roof(part, x0, x1, frame, bays, {(2, 1), (4, 1)})
        potting_shed(part, 0.1, x0)
        glass_door(part, x1, 1, frame)
    else:
        glass_roof(part, x0, x1, frame, bays, set())
        top = ridge_lantern(part, 0.4, 1.6, frame)
        for x in (0.4, 1.6):
            part.lathe([(0.012, top - 0.01), (0.022, top + 0.03), (0.0, top + 0.07)], (x, 0.5), "iron", sides=8)
        glass_door(part, x0, -1, frame)
        rain_barrel(part, 1.952, 0.74)
    return part.done()


def rain_barrel(part, x, z):
    part.lathe([(0.044, 0.0), (0.05, 0.08), (0.044, 0.16)], (x, z), "timber", sides=12)
    for y in (0.03, 0.12):
        part.lathe([(0.049, y), (0.049, y + 0.014)], (x, z), "iron", sides=12)
    part.lathe([(0.04, 0.15), (0.0, 0.152)], (x, z), "glass_dark", sides=12)
    part.box((x - 0.012, 0.14, z + 0.05), (x + 0.012, EAVE - 0.02, z + 0.074), "iron", bevel=0.004)

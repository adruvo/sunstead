"""Shared parts of the building scripts: tiled roofs and windows."""

import math


def tile_roof(part, x0, x1, z0, z1, eave, ridge, tile, rows=6, overhang=0.04, thick=0.014):
    """Rows of tile courses (thick: half the course depth) on both slopes of a gable along
    x, plus a ridge cap."""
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
            part.box((x0 - overhang, y - thick, z - half), (x1 + overhang, y + thick, z + half),
                     tile, bevel=min(0.008, thick * 0.6), tilt=angle * side)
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

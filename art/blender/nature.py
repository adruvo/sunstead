"""Builds the island's own plants and stones into assets/models/nature.glb.

Usage: blender -b --factory-startup -P art/blender/nature.py -- assets/models

round_tree_<n>, pine_<n> and rock_<n> hug the scored boxes of IslandFeature (scale 1, origin
on the ground at the cell centre). tuft_<n> and flowers_<n> are ground dressing, too small
to cast a scored shadow.
"""

import math
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import kit  # noqa: E402
from kit import Part  # noqa: E402

LEAVES = ["leaf_autumn_gold", "leaf_autumn_red", "leaf_autumn_orange"]


def round_tree(variant):
    part = Part("round_tree_%d" % variant)
    part.lathe([(0.06, 0.0), (0.045, 0.3), (0.03, 0.55)], (0.0, 0.0), "bark", sides=8)
    leaves = LEAVES[variant]
    part.blob((0.0, 0.8, 0.0), (0.27, 0.32, 0.27), leaves, rings=8, sides=14, seed=variant * 3, rough=0.09)
    for i in range(5):
        angle = i * 1.3 + variant
        part.blob((0.13 * math.cos(angle), 0.62 + 0.09 * (i % 3), 0.13 * math.sin(angle)), (0.15, 0.13, 0.15),
                  leaves, rings=6, sides=10, seed=i + variant * 7, rough=0.12)
    return part.done()


def pine(variant):
    part = Part("pine_%d" % variant)
    part.lathe([(0.05, 0.0), (0.035, 0.35)], (0.0, 0.0), "bark", sides=8)
    tiers = [(0.29, 0.25, 0.72), (0.23, 0.52, 0.97), (0.16, 0.8, 1.3)]
    for index, (radius, low, high) in enumerate(tiers):
        r = radius * (1.0 - 0.04 * variant)
        part.lathe([(0.0, low - 0.02), (r, low), (r * 0.55, (low + high) / 2), (0.0, high)], (0.0, 0.0),
                   "pine_needles", sides=10 + index, smooth=True)
    return part.done()


def rock(variant):
    part = Part("rock_%d" % variant)
    part.blob((0.0, 0.08, 0.0), (0.29, 0.24, 0.25), "rock", rings=6, sides=9, seed=variant * 11, rough=0.18)
    part.blob((0.14, 0.03, 0.1), (0.13, 0.1, 0.12), "rock", rings=5, sides=8, seed=variant * 5 + 2, rough=0.2)
    part.blob((-0.12, 0.18, -0.05), (0.08, 0.04, 0.08), "moss", rings=4, sides=7, seed=variant, rough=0.2)
    return part.done()


def tuft(variant):
    part = Part("tuft_%d" % variant)
    for i in range(6):
        angle = i * 1.05 + variant
        part.box((0.04 * math.cos(angle) - 0.006, 0.0, 0.04 * math.sin(angle) - 0.004),
                 (0.04 * math.cos(angle) + 0.006, 0.07 + 0.02 * (i % 3), 0.04 * math.sin(angle) + 0.004),
                 "grass_blade", bevel=0.0, turn=i * 30, tilt=(i % 3 - 1) * 14, pivot=(0, 0, 0))
    return part.done()


def flowers(variant):
    part = Part("flowers_%d" % variant)
    colour = ["flower_white", "flower_red", "flower_violet"][variant]
    for i in range(5):
        angle = i * 1.25 + variant
        x = 0.06 * math.cos(angle)
        z = 0.06 * math.sin(angle)
        part.box((x - 0.003, 0.0, z - 0.003), (x + 0.003, 0.06, z + 0.003), "grass_blade", bevel=0.0)
        part.blob((x, 0.065, z), (0.014, 0.01, 0.014), colour, rings=3, sides=6, seed=i, rough=0.1)
    return part.done()


def main():
    kit.begin()
    for index, builder in enumerate([round_tree, pine, rock, tuft, flowers]):
        for variant in range(3):
            obj = builder(variant)
            obj.location = (index * 2.0, variant * 2.0, 0)
    kit.export("nature")


main()

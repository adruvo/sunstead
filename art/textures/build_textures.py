"""Paints the tiling textures of the game from numbers: detail maps for building materials
(grey around white, tinted by the material colour in the game) and coloured ground maps for
the terrain. Every map has a normal map made from its height.

Usage: python art/textures/build_textures.py assets/textures
Needs: pip install numpy pillow
"""

import os
import sys

import numpy as np
from PIL import Image

SIZE = 512


def fractal(rng, beta=2.0, size=SIZE):
    """Tileable noise with a 1/f^beta spectrum, scaled to 0..1."""
    white = rng.standard_normal((size, size))
    fx = np.fft.fftfreq(size)[:, None]
    fy = np.fft.fftfreq(size)[None, :]
    radius = np.sqrt(fx * fx + fy * fy)
    radius[0, 0] = 1.0
    spectrum = np.fft.fft2(white) / radius ** (beta / 2.0)
    spectrum[0, 0] = 0
    field = np.real(np.fft.ifft2(spectrum))
    field -= field.min()
    return field / field.max()


def band(rng, low, high, size=SIZE):
    """Tileable noise with only frequencies between low and high cycles per tile."""
    white = rng.standard_normal((size, size))
    fx = np.fft.fftfreq(size)[:, None] * size
    fy = np.fft.fftfreq(size)[None, :] * size
    radius = np.sqrt(fx * fx + fy * fy)
    mask = ((radius >= low) & (radius <= high)).astype(float)
    field = np.real(np.fft.ifft2(np.fft.fft2(white) * mask))
    field -= field.min()
    return field / max(field.max(), 1e-9)


def normal_map(height, strength):
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * strength
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * strength
    n = np.stack([-dx, dy, np.ones_like(height)], axis=-1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def save_grey(folder, name, value):
    rgb = np.clip(value * 255, 0, 255).astype(np.uint8)
    Image.fromarray(np.stack([rgb] * 3, axis=-1)).save(os.path.join(folder, name + "_detail.png"))


def save_colour(folder, name, rgb):
    Image.fromarray(np.clip(rgb * 255, 0, 255).astype(np.uint8)).save(os.path.join(folder, name + "_colour.png"))


def save_normal(folder, name, height, strength):
    Image.fromarray(normal_map(height, strength)).save(os.path.join(folder, name + "_normal.png"))


def mix(a, b, t):
    t = t[..., None]
    return a * (1 - t) + b * t


def plaster(rng):
    blotch = fractal(rng, 2.6)
    grain = band(rng, 60, 200)
    detail = 0.86 + 0.1 * blotch + 0.05 * grain
    return detail, blotch * 0.4 + grain * 0.6


def wood(rng):
    stretch = fractal(rng, 2.2)
    rows = np.linspace(0, 1, SIZE, endpoint=False)[:, None]
    grain = 0.5 + 0.5 * np.sin((rows * 18 + stretch * 3.5) * 2 * np.pi)
    planks = np.floor(rows * 4) % 2
    detail = 0.78 + 0.14 * grain + 0.06 * planks + 0.05 * band(rng, 80, 250)
    gaps = (np.abs(((rows * 4) % 1) - 0.0) < 0.012).astype(float)
    detail = detail * (1 - 0.35 * gaps)
    return detail, grain * 0.5 - gaps


def stones(rng):
    """Irregular courses of blocks with mortar joints."""
    detail = np.zeros((SIZE, SIZE))
    height = np.zeros((SIZE, SIZE))
    courses = 8
    course_h = SIZE // courses
    shade_noise = fractal(rng, 2.0)
    for c in range(courses):
        y0 = c * course_h
        x = int(rng.integers(0, SIZE // 4))
        while x < SIZE + SIZE // 4:
            w = int(rng.integers(SIZE // 7, SIZE // 4))
            tone = rng.uniform(0.82, 1.0)
            ys = np.arange(y0, y0 + course_h) % SIZE
            xs = np.arange(x, x + w) % SIZE
            block_y = np.linspace(0, 1, course_h)[:, None]
            block_x = np.linspace(0, 1, w)[None, :]
            edge = np.minimum(np.minimum(block_y, 1 - block_y) * course_h, np.minimum(block_x, 1 - block_x) * w)
            bulge = np.clip(edge / 6.0, 0, 1)
            detail[np.ix_(ys, xs)] = tone * (0.55 + 0.45 * bulge)
            height[np.ix_(ys, xs)] = bulge
            x += w
    detail *= 0.9 + 0.1 * shade_noise
    detail += 0.04 * band(rng, 90, 250)
    return np.clip(detail, 0, 1), height


def leaves(rng):
    clumps = band(rng, 18, 60)
    fine = band(rng, 90, 220)
    detail = 0.7 + 0.25 * clumps + 0.1 * fine
    return detail, clumps


def cloth(rng):
    yy, xx = np.mgrid[0:SIZE, 0:SIZE] / SIZE
    weave = 0.5 + 0.25 * np.sin(xx * 2 * np.pi * 96) + 0.25 * np.sin(yy * 2 * np.pi * 96)
    detail = 0.85 + 0.1 * weave + 0.06 * fractal(rng, 2.0)
    return detail, weave


def roof(rng):
    fine = band(rng, 50, 200)
    blotch = fractal(rng, 2.4)
    detail = 0.8 + 0.12 * blotch + 0.1 * fine
    return detail, fine


def grass(rng):
    """Autumn meadow: olive and moss with ochre and rust patches."""
    patches = fractal(rng, 2.8)
    clumps = band(rng, 30, 90)
    blades = band(rng, 120, 250)
    moss = np.array([0.42, 0.52, 0.27])
    olive = np.array([0.33, 0.42, 0.22])
    ochre = np.array([0.62, 0.55, 0.28])
    rust = np.array([0.55, 0.38, 0.2])
    rgb = mix(olive, moss, clumps)
    rgb = mix(rgb, ochre, np.clip((patches - 0.55) * 3.0, 0, 1) * 0.8)
    rgb = mix(rgb, rust, np.clip((band(rng, 6, 20) - 0.7) * 4.0, 0, 1) * 0.5)
    rgb *= (0.85 + 0.25 * blades)[..., None]
    return rgb, clumps * 0.5 + blades * 0.5


def sand(rng):
    ripples = band(rng, 20, 40)
    grain = band(rng, 150, 256)
    base = np.array([0.86, 0.78, 0.6])
    damp = np.array([0.7, 0.62, 0.48])
    rgb = mix(base, damp, fractal(rng, 2.5) * 0.6)
    rgb *= (0.92 + 0.08 * ripples + 0.08 * grain)[..., None]
    return rgb, ripples * 0.6 + grain * 0.4


def rock_ground(rng):
    cracks = 1.0 - np.abs(band(rng, 8, 30) - 0.5) * 2
    lumps = fractal(rng, 2.2)
    base = np.array([0.55, 0.52, 0.47])
    dark = np.array([0.36, 0.35, 0.33])
    rgb = mix(base, dark, np.clip(cracks ** 6 * 1.5, 0, 1))
    rgb *= (0.85 + 0.25 * lumps)[..., None]
    return rgb, lumps - cracks ** 6


def soil(rng):
    clods = band(rng, 40, 120)
    base = np.array([0.42, 0.31, 0.22])
    rgb = base[None, None, :] * (0.8 + 0.3 * clods + 0.1 * fractal(rng, 2.0))[..., None]
    return rgb, clods


DETAIL = {"plaster": (plaster, 3.0), "wood": (wood, 4.0), "stone": (stones, 6.0), "leaves": (leaves, 3.0),
          "cloth": (cloth, 1.5), "roof": (roof, 3.0)}
GROUND = {"grass": (grass, 3.0), "sand": (sand, 2.0), "rock": (rock_ground, 5.0), "soil": (soil, 3.0)}


def main():
    folder = sys.argv[1]
    os.makedirs(folder, exist_ok=True)
    for index, (name, (maker, strength)) in enumerate(sorted(DETAIL.items())):
        detail, height = maker(np.random.default_rng(100 + index))
        save_grey(folder, name, detail)
        save_normal(folder, name, height, strength)
    for index, (name, (maker, strength)) in enumerate(sorted(GROUND.items())):
        rgb, height = maker(np.random.default_rng(200 + index))
        save_colour(folder, name, rgb)
        save_normal(folder, name, height, strength)
    print("textures written to", folder)


if __name__ == "__main__":
    main()

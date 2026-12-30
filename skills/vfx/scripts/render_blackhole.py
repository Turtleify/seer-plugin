"""Draws a black hole with physically bent light: photon ring and a disk that arches over the top.

  python render_blackhole.py --out <folder> [--size 1024] [--tilt 81] [--palette "#5a1cff,#ff5a3c,#fff0c8"]

Every pixel's light ray is traced through a Schwarzschild black hole's gravity, so the
shape is right without drawing it by hand. The sprite always faces the camera (the bending
does too in reality). Alpha sheet: the shadow is solid black, the disk is bright.
Needs numpy and Pillow.
"""
import argparse
import os

import numpy as np
from PIL import Image


def linear(c):
    return np.array([int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)]) ** 2.2


def noise(rng, r, a, cells):
    """Smooth noise that wraps around in angle: streaks along the orbit."""
    n_r, n_a = cells
    grid = rng.random((n_r + 2, n_a))
    fr, fa = np.clip(r, 0, 1) * n_r, (a / (2 * np.pi)) % 1 * n_a
    i, j = fr.astype(int), fa.astype(int)
    u, v = fr - i, fa - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    i1, j0, j1 = np.minimum(i + 1, n_r + 1), j % n_a, (j + 1) % n_a
    return (grid[i, j0] * (1 - u) + grid[i1, j0] * u) * (1 - v) + (grid[i, j1] * (1 - u) + grid[i1, j1] * u) * v


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--name", default="BlackHole")
    ap.add_argument("--size", type=int, default=1024)
    ap.add_argument("--tilt", type=float, default=81, help="0 looks straight down on the disk, 90 is edge on")
    ap.add_argument("--palette", default="#5a1cff,#ff5a3c,#fff0c8", help="outer, middle, inner")
    ap.add_argument("--seed", type=int, default=3)
    a = ap.parse_args()
    rng = np.random.default_rng(a.seed)
    outer, middle, inner = map(linear, a.palette.split(","))

    # Units: the event horizon has radius 1. Disk from 3 to 11.
    n, far, half, r_in, r_out = a.size, 40.0, 13.0, 2.6, 11.0
    g = (np.arange(n) + 0.5) / n * 2 - 1
    x, y = np.meshgrid(g * half, -g * half)
    t = np.radians(a.tilt)
    eye = np.array([0, -np.sin(t), np.cos(t)]) * far
    fwd = -eye / far
    right = np.array([1.0, 0, 0])
    up = np.cross(right, fwd)
    pos = (eye + x[..., None] * right + y[..., None] * up).reshape(-1, 3).astype(np.float32)
    vel = np.broadcast_to(fwd, pos.shape).astype(np.float32).copy()
    h2 = (np.cross(pos, vel) ** 2).sum(-1)
    colour = np.zeros_like(pos)
    clear = np.ones(len(pos), np.float32)
    eaten = np.zeros(len(pos), bool)
    live = np.arange(len(pos))
    layers = [((3, 40), .35), ((9, 26), .35), ((26, 18), .3), ((60, 14), .25)]
    seeds = [np.random.default_rng(a.seed + k) for k in range(len(layers))]
    tables = [s.integers(1 << 30) for s in seeds]

    for _ in range(420):
        p, v = pos[live], vel[live]
        r = np.linalg.norm(p, axis=1)
        step = np.clip(r * 0.07, 0.025, 1.6)[:, None]
        acc = -1.5 * h2[live][:, None] * p / r[:, None] ** 5
        v = v + acc * step
        q = p + v * step
        hit = p[:, 2] * q[:, 2] < 0
        if hit.any():
            k = p[hit, 2] / (p[hit, 2] - q[hit, 2])
            c = p[hit] + (q[hit] - p[hit]) * k[:, None]
            rad = np.hypot(c[:, 0], c[:, 1])
            on = (rad > r_in) & (rad < r_out)
            ids = live[hit][on]
            rad, ang = rad[on], np.arctan2(c[on, 1], c[on, 0])
            f = (rad - r_in) / (r_out - r_in)
            swirl = ang + 5.0 / np.sqrt(rad)
            tex = sum(w * noise(np.random.default_rng(int(tb)), f, swirl, cells) for (cells, w), tb in zip(layers, tables))
            tex = np.clip((tex - 0.3) * 1.9, 0.03, 2)
            glow = tex * np.clip(f * 14, 0, 1) * (1 - f) ** 1.5 * (r_in / rad) ** 0.9
            # The side turning toward the eye is brighter.
            beta = 0.6 / np.sqrt(rad)
            glow *= (1 / (1 - beta * -np.cos(ang) * np.sin(t))) ** 3.2
            m = np.clip(f * 1.7, 0, 1)[:, None]
            tint = np.where(m < 0.5, inner + (middle - inner) * m * 2, middle + (outer - middle) * (m * 2 - 1))
            colour[ids] += (tint * glow[:, None] * 5 * clear[ids][:, None]).astype(np.float32)
            clear[ids] *= np.exp(-np.clip(glow * 3.2, 0, 4)).astype(np.float32)
        pos[live], vel[live] = q, v
        r = np.linalg.norm(q, axis=1)
        fell = r < 1.02
        eaten[live[fell]] = True
        live = live[~fell & ~((r > far * 1.05) & ((q * v).sum(1) > 0))]
        if len(live) == 0:
            break

    rgb = colour.reshape(n, n, 3)
    shadow = eaten.reshape(n, n).astype(np.float32)
    lum = rgb.max(-1)
    # Fade before the sprite's edge, then un-premultiply for alpha blending.
    d = np.hypot(x, y) / half
    edge = np.clip((1 - d) * 6, 0, 1)
    glow_a = (1 - np.exp(-lum * 1.6)) * edge
    alpha = np.maximum(glow_a, shadow)
    tone = 1 - np.exp(-rgb * 1.5)
    out = tone / np.maximum(tone.max(-1, keepdims=True), 1e-4) * np.maximum(tone.max(-1, keepdims=True), 0)
    # Colour bleeds outward from the lit pixels so the soft edges stay clean.
    out = np.where(alpha[..., None] > 1e-3, out / np.maximum(alpha, 1e-3)[..., None], 0)
    img = np.dstack([np.clip(out, 0, 1) ** (1 / 2.2), alpha])
    os.makedirs(a.out, exist_ok=True)
    path = os.path.join(a.out, a.name + ".png")
    Image.fromarray((img * 255 + 0.5).astype("u1")).save(path)
    print("SPRITE", path)


if __name__ == "__main__":
    main()

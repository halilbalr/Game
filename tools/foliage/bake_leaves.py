#!/usr/bin/env python3
"""Draws the leaves of the game's trees and bushes: assets/foliage/leaves.png.

    python3 -I tools/foliage/bake_leaves.py

Eight sprigs in a row of four over a row of four, each growing up from the
middle of its tile's lower edge. No picture is taken from anywhere: each leaf
is drawn from the shape of its kind (its outline, its midrib and veins, how it
is cupped), one over another, each shading what is under it.

    0 olive      narrow, in pairs, some showing the pale underside
    1 oak        lobed (the oak before the Scaean gate)
    2 fig        great leaves of three and five fingers
    3 cypress    sprays of scales (also tamarisk)
    4 pine       tufts of long needles
    5 poplar     broad and pointed on long stalks
    6 lentisk    small round leaflets in rows (the maquis)
    7 dry scrub  sparse small leaves on many twigs

Channels: R how light the leaf is there (0.3 to 1; below 0.2 it is twig), G and
B its normal (x to the right, y up; 0.5 is flat), A what is leaf at all. The
same script gives the same picture. Needs numpy and Pillow.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "foliage", "leaves.png"))
TILE = 384
FINE = 3  # drawn this many times as large, then brought down
N = TILE * FINE


class Tile:
    def __init__(self):
        self.light = np.zeros((N, N), np.float32)
        self.nx = np.zeros((N, N), np.float32)
        self.ny = np.zeros((N, N), np.float32)
        self.a = np.zeros((N, N), np.float32)

    def _shade_under(self, x0, x1, y0, y1, mask):
        """The leaf about to be laid here darkens what is under its edge."""
        grow = 11 * FINE
        X0, X1, Y0, Y1 = max(x0 - grow, 0), min(x1 + grow, N), max(y0 - grow, 0), min(y1 + grow, N)
        m = np.zeros((Y1 - Y0, X1 - X0), np.float32)
        m[y0 - Y0:y1 - Y0, x0 - X0:x1 - X0] = mask
        img = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4.6 * FINE))
        dark = np.asarray(img, np.float32) / 255.0
        self.light[Y0:Y1, X0:X1] *= 1.0 - 0.62 * dark

    def leaf(self, base, angle, length, half, outline, light=0.75, cup=0.7, tilt=0.0, veins=7, vein_depth=0.16):
        """A leaf from [base] (0..1, y up) at [angle] (0 is up, + to the right),
        [length] and greatest half width [half] of a tile. outline(t) is its half
        width along it, 0..1. [cup] is how much it is folded along its midrib,
        [tilt] how far it is turned about it (-1 to 1)."""
        s, c = math.sin(angle), math.cos(angle)
        reach = max(length, half) * 1.1
        cx, cy = base[0] + s * length * 0.5, base[1] + c * length * 0.5
        x0, x1 = int(max((cx - reach) * N, 0)), int(min((cx + reach) * N, N))
        y0, y1 = int(max((1 - cy - reach) * N, 0)), int(min((1 - cy + reach) * N, N))
        if x1 <= x0 or y1 <= y0:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1]
        px = (xx + 0.5) / N - base[0]
        py = 1.0 - (yy + 0.5) / N - base[1]
        t = (px * s + py * c) / length
        w = px * c - py * s
        w = w / max(1.0 - 0.55 * abs(tilt), 0.3)  # seen aslant it is narrower
        edge = outline(np.clip(t, 0.0, 1.0)) * half
        mask = ((t > 0.0) & (t < 1.0) & (np.abs(w) < edge)).astype(np.float32)
        if mask.sum() < 4:
            return
        self._shade_under(x0, x1, y0, y1, mask)
        side = np.clip(w / np.maximum(half, 1e-6), -1, 1)
        rib = np.exp(-(w / (0.0045 + 0.05 * half * (1 - t))) ** 2)
        run = t * veins - np.abs(side) * 1.6
        vein = np.exp(-(((run % 1.0) - 0.5) / 0.09) ** 2) * (np.abs(side) > 0.04)
        shade = light * (0.92 + 0.12 * t) * (1.0 - 0.08 * np.abs(side)) + 0.12 * rib - vein_depth * 0.5 * vein
        across = np.sign(w) * cup * (0.35 + 0.65 * np.abs(side)) + tilt * 0.8 - 0.35 * np.sign(w) * rib
        along = (t - 0.45) * 0.55
        nx = across * c + along * s
        ny = -across * s + along * c
        for arr, val in ((self.light, np.clip(shade, 0.36, 1.0)), (self.nx, nx), (self.ny, ny)):
            part = arr[y0:y1, x0:x1]
            part[mask > 0] = np.broadcast_to(val, part.shape)[mask > 0]
        part = self.a[y0:y1, x0:x1]
        part[mask > 0] = 1.0

    def twig(self, points, r0, r1, light=0.1):
        """A twig through [points] (0..1, y up), from half width r0 to r1."""
        n = 60
        pts = np.array(points, np.float32)
        ts = np.linspace(0, len(pts) - 1, n)
        i = np.minimum(ts.astype(int), len(pts) - 2)
        f = (ts - i)[:, None]
        line = pts[i] * (1 - f) + pts[i + 1] * f
        for k in range(n - 1):
            a, b = line[k], line[k + 1]
            r = r0 + (r1 - r0) * k / n
            x0, x1 = int(max((min(a[0], b[0]) - r) * N, 0)), int(min((max(a[0], b[0]) + r) * N + 2, N))
            y0, y1 = int(max((1 - max(a[1], b[1]) - r) * N, 0)), int(min((1 - min(a[1], b[1]) + r) * N + 2, N))
            if x1 <= x0 or y1 <= y0:
                continue
            yy, xx = np.mgrid[y0:y1, x0:x1]
            p = np.stack([(xx + 0.5) / N, 1.0 - (yy + 0.5) / N], -1)
            d = b - a
            u = np.clip(((p - a) @ d) / max(float(d @ d), 1e-9), 0, 1)
            off = p - (a + u[..., None] * d)
            far = np.hypot(off[..., 0], off[..., 1])
            m = (far < r) & ((light > 0.2) | (self.light[y0:y1, x0:x1] < 0.2) | (self.a[y0:y1, x0:x1] < 0.5))
            self.light[y0:y1, x0:x1][m] = light
            self.nx[y0:y1, x0:x1][m] = (off[..., 0] / r)[m]
            self.ny[y0:y1, x0:x1][m] = (off[..., 1] / r)[m]
            self.a[y0:y1, x0:x1][m] = 1.0

    def down(self):
        def small(a):
            return a.reshape(TILE, FINE, TILE, FINE).mean((1, 3))
        a = small(self.a)
        k = np.maximum(a, 1e-4)
        light, nx, ny = small(self.light * self.a) / k, small(self.nx * self.a) / k, small(self.ny * self.a) / k
        out = np.zeros((TILE, TILE, 4), np.float32)
        # (Shaded leaves stay lighter than any twig: the shader tells them by it.)
        out[..., 0] = np.where(a > 0.01, np.where(light > 0.2, np.maximum(light, 0.3), light), 0.55)
        out[..., 1] = np.where(a > 0.01, 0.5 + 0.5 * np.clip(nx, -1, 1), 0.5)
        out[..., 2] = np.where(a > 0.01, 0.5 + 0.5 * np.clip(ny, -1, 1), 0.5)
        out[..., 3] = a
        return out


def lance(t):
    return np.sin(np.pi * np.power(t, 0.8)) ** 0.8


def oval(t):
    return np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1))


def heart(t):
    return np.where(t < 0.3, np.sqrt(np.clip(1 - ((0.3 - t) / 0.3) ** 2, 0, 1)), np.power(np.clip((1 - t) / 0.7, 0, 1), 0.85))


def lobed(t):
    body = np.sin(np.pi * np.power(t, 0.72)) ** 0.6
    return body * (0.68 + 0.32 * np.cos(t * 2 * np.pi * 4.6 + 2.6))


def curve(rng, bend=0.12, top=0.86):
    k = rng.uniform(-bend, bend)
    return [(0.5 + k * math.sin(math.pi * 0.5 * i / 6), top * i / 6) for i in range(7)]


def on(points, t):
    f = t * (len(points) - 1)
    i = min(int(f), len(points) - 2)
    f -= i
    a, b = points[i], points[i + 1]
    return (a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f), math.atan2(b[0] - a[0], b[1] - a[1])


def olive(rng):
    T = Tile()
    stems = [curve(rng)]
    for sgn, at in ((-1, 0.28), (1, 0.42), (-1, 0.55)):
        p, a = on(stems[0], at)
        a += sgn * 0.62
        stems.append([(p[0] + math.sin(a + 0.1 * sgn * i) * 0.085 * i, p[1] + math.cos(a + 0.1 * sgn * i) * 0.085 * i) for i in range(5)])
    for s in stems:
        T.twig(s, 0.007, 0.003)
    for si, s in enumerate(stems):
        pairs = 11 if si == 0 else 7
        for i in range(pairs):
            t = 0.12 + 0.86 * i / (pairs - 1)
            p, a = on(s, t)
            for sgn in (-1, 1):
                pale = rng.random() < 0.24
                T.leaf(p, a + sgn * rng.uniform(0.55, 1.0) * (1.05 - 0.5 * t), rng.uniform(0.15, 0.21), rng.uniform(0.017, 0.022), lance,
                       light=rng.uniform(0.86, 1.0) if pale else rng.uniform(0.5, 0.74), cup=0.4, tilt=rng.uniform(-0.8, 0.8), veins=1, vein_depth=0.0)
    return T


def oak(rng):
    T = Tile()
    stem = curve(rng, 0.1, 0.72)
    T.twig(stem, 0.011, 0.005)
    order = []
    for i in range(8):
        p, a = on(stem, 0.12 + 0.8 * i / 7)
        order.append((p, a + (-1 if i % 2 else 1) * rng.uniform(0.6, 1.25), rng.uniform(0.26, 0.36)))
    for k in range(6):
        p, a = on(stem, 1.0)
        order.append((p, a + (k - 2.5) * 0.62 + rng.uniform(-0.1, 0.1), rng.uniform(0.24, 0.31)))
    rng.shuffle(order)
    for p, a, l in order:
        T.leaf(p, a, l, l * rng.uniform(0.28, 0.34), lobed, light=rng.choice((0.42, 0.6, 0.78, 1.0)), cup=0.6, tilt=rng.uniform(-0.8, 0.8), veins=6)
    return T


def fig(rng):
    T = Tile()
    stem = curve(rng, 0.08, 0.6)
    T.twig(stem, 0.014, 0.009)
    for i, (at, off) in enumerate(((0.2, -0.95), (0.35, 0.95), (0.6, -0.6), (0.75, 0.7), (1.0, 0.02))):
        p, a = on(stem, at)
        a += off
        stalk = [(p[0] + math.sin(a) * 0.1 * k / 3, p[1] + math.cos(a) * 0.1 * k / 3) for k in range(4)]
        T.twig(stalk, 0.006, 0.005, 0.16)
        q = stalk[-1]
        light, tilt = rng.uniform(0.55, 0.88), rng.uniform(-0.35, 0.35)
        for finger, size in ((-1.35, 0.5), (1.35, 0.5), (-0.7, 0.8), (0.7, 0.8), (0.0, 1.0)):
            l = 0.33 * size * rng.uniform(0.95, 1.05)
            T.leaf(q, a + finger, l, l * 0.3 + 0.012, lambda t: np.sin(np.pi * np.power(t, 0.62)) ** 0.55 * (0.9 + 0.1 * np.cos(t * 40)),
                   light=light + rng.uniform(-0.03, 0.03), cup=0.32, tilt=tilt, veins=5)
    return T


def spray(rng):
    T = Tile()

    def grow(p, a, l, level):
        k = 7 if level < 2 else 4
        pts = [(p[0] + math.sin(a) * l * i / k, p[1] + math.cos(a) * l * i / k) for i in range(k + 1)]
        T.twig(pts, 0.0085 - 0.0022 * level, 0.004 - 0.0006 * level, 0.09 if level == 0 else rng.uniform(0.42, 0.9))
        if level < 3:
            m = 13 if level == 0 else (9 if level == 1 else 5)
            for i in range(m):
                q, b = on(pts, 0.1 + 0.88 * i / (m - 1))
                grow(q, b + (-1 if i % 2 else 1) * rng.uniform(0.42, 0.72), l * (0.42 - 0.1 * level) * (1.12 - 0.6 * i / m), level + 1)
    grow((0.5, 0.0), rng.uniform(-0.05, 0.05), 0.86, 0)
    return T


def pine(rng):
    T = Tile()
    main = curve(rng, 0.06, 0.5)
    T.twig(main, 0.014, 0.01)
    tufts = [(on(main, 1.0), 74, 0.46)]
    for sgn, at in ((-1, 0.45), (1, 0.6), (-1, 0.8), (1, 0.9)):
        p, a = on(main, at)
        a += sgn * 0.85
        side = [(p[0] + math.sin(a) * 0.17 * i / 3, p[1] + math.cos(a) * 0.17 * i / 3) for i in range(4)]
        T.twig(side, 0.009, 0.007)
        tufts.append(((side[-1], a), 44, 0.32))
    for (p, a), n, l in tufts:
        for i in range(n):
            b = a + rng.gauss(0, 0.7)
            q = (p[0] - math.sin(a) * rng.uniform(0, 0.09), p[1] - math.cos(a) * rng.uniform(0, 0.09))
            far = l * rng.uniform(0.75, 1.0)
            pts = [(q[0] + math.sin(b) * far * k / 3, q[1] + math.cos(b) * far * k / 3 - 0.02 * (k / 3) ** 2) for k in range(4)]
            T.twig(pts, 0.0042, 0.002, rng.choice((0.34, 0.5, 0.7, 0.95)))
    return T


def poplar(rng):
    T = Tile()
    stem = curve(rng, 0.1, 0.8)
    T.twig(stem, 0.009, 0.004)
    for i in range(17):
        t = 0.08 + 0.9 * i / 16
        p, a = on(stem, t)
        b = a + (-1 if i % 2 else 1) * rng.uniform(0.5, 1.5)
        q = (p[0] + math.sin(b) * 0.055, p[1] + math.cos(b) * 0.055)
        T.twig([p, q], 0.003, 0.003, 0.15)
        l = rng.uniform(0.15, 0.2)
        T.leaf(q, b + rng.uniform(-0.4, 0.4), l, l * 0.46, heart, light=rng.uniform(0.5, 0.95), cup=0.35, tilt=rng.uniform(-0.7, 0.7), veins=5)
    return T


def lentisk(rng):
    T = Tile()
    stems = [curve(rng, 0.08, 0.7)]
    for sgn, at in ((-1, 0.1), (1, 0.26), (-1, 0.46), (1, 0.66)):
        p, a = on(stems[0], at)
        a += sgn * rng.uniform(0.75, 1.0)
        l = 0.42 * (1.1 - 0.4 * at)
        stems.append([(p[0] + math.sin(a - 0.06 * sgn * i) * l * i / 4, p[1] + math.cos(a - 0.06 * sgn * i) * l * i / 4) for i in range(5)])
    for s in stems:
        T.twig(s, 0.007, 0.003)
    for s in stems:
        for i in range(8):
            p, a = on(s, 0.14 + 0.84 * i / 7)
            for sgn in (-1, 1):
                l = rng.uniform(0.075, 0.105)
                T.leaf(p, a + sgn * rng.uniform(0.7, 1.2), l, l * 0.27, oval, light=rng.choice((0.42, 0.6, 0.8, 1.0)), cup=0.5, tilt=rng.uniform(-0.85, 0.85), veins=1, vein_depth=0.0)
        p, a = on(s, 1.0)
        T.leaf(p, a, 0.1, 0.03, oval, light=0.9, cup=0.4, veins=1, vein_depth=0.0)
    return T


def dry(rng):
    T = Tile()

    def grow(p, a, l, level):
        pts = [(p[0] + math.sin(a + 0.12 * math.sin(i * 1.7 + a * 9)) * l * i / 5, p[1] + math.cos(a) * l * i / 5) for i in range(6)]
        T.twig(pts, 0.008 - 0.002 * level, 0.0045 - 0.0012 * level, 0.13)
        if level < 2:
            for i in range(6 if level == 0 else 5):
                q, b = on(pts, 0.18 + 0.8 * i / 5)
                grow(q, b + (-1 if i % 2 else 1) * rng.uniform(0.4, 0.8), l * 0.5 * (1.15 - 0.5 * i / 6), level + 1)
        if level > 0:
            for i in range(6):
                q, b = on(pts, 0.25 + 0.75 * i / 5)
                T.leaf(q, b + rng.uniform(-1.2, 1.2), rng.uniform(0.05, 0.075), 0.013, lance, light=rng.uniform(0.45, 0.95), cup=0.3, tilt=rng.uniform(-0.6, 0.6), veins=1, vein_depth=0.0)
    grow((0.5, 0.0), 0.0, 0.85, 0)
    return T


def main():
    sheet = np.zeros((TILE * 2, TILE * 4, 4), np.float32)
    for k, make in enumerate((olive, oak, fig, spray, pine, poplar, lentisk, dry)):
        t = make(random.Random(700 + k)).down()
        y, x = divmod(k, 4)
        sheet[y * TILE:(y + 1) * TILE, x * TILE:(x + 1) * TILE] = t
        # (No leaf touches its neighbour's tile.)
        sheet[y * TILE:y * TILE + 3, x * TILE:(x + 1) * TILE, 3] = 0
        sheet[y * TILE:(y + 1) * TILE, x * TILE:x * TILE + 3, 3] = 0
        sheet[y * TILE:(y + 1) * TILE, (x + 1) * TILE - 3:(x + 1) * TILE, 3] = 0
        print(make.__name__, "covers %.2f" % t[..., 3].mean())
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT, optimize=True)


if __name__ == "__main__":
    main()

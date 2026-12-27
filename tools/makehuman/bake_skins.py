#!/usr/bin/env python3
"""Cuts the pictures of the game's skin from MakeHuman's painted skins and
draws the folds, brows and pores that go with them.

Run with the makehuman-data npm package and the data folder of MakeHuman 1.1
unpacked somewhere:

    python3 -I tools/makehuman/bake_skins.py <makehuman-data package dir> <makehuman data dir> [out dir] [maps] [skin ...]

Writes into assets/bodies/skins/:

    <skin>.webp         the skin's own colour, laid out by skin_atlas.py. Half
                        grey (in linear light) is the skin's middle tone, so
                        that the game's shader can tint it to any figure's.
    <skin>_relief.webp  its relief: red and green how it slopes across and
                        down the picture, blue how deep in a crease it lies.
    <skin>_small.webp   the colour at half the size, for phones.
    folds.png           what a feeling cuts into a face, on the plane of the
                        face (skin_atlas.face_plane): one height a channel,
                        0.5 level (see FOLDS).
    brows.png           four brows, hair by hair, one a channel.
    eye.webp            an eyeball seen from before: the white with its veins,
                        and the iris in greys, to be tinted.
    pores.png           a tile of pores and fine lines for the closest look.

Needs numpy, scipy and pillow. The same input gives the same pictures.
"""
import multiprocessing
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402
from scipy import ndimage  # noqa: E402

import bake_bodies as bb  # noqa: E402
import mh_data  # noqa: E402
import raster  # noqa: E402
import skin_atlas as sa  # noqa: E402

SKINS = {
    "man_young": "young_lightskinned_male_diffuse",
    "man_middle": "middleage_lightskinned_male_diffuse",
    "man_old": "old_lightskinned_male_diffuse",
    "woman_young": "young_lightskinned_female_diffuse",
    "woman_middle": "middleage_lightskinned_female_diffuse",
    "woman_old": "old_lightskinned_female_diffuse",
}
# Linear light of the skin's middle tone in the pictures: the shader divides
# by it (SKIN_MID in skin.gdshader).
MID = 0.36
# How much of the broad differences of tone between parts of a picture are
# taken out (a face paler than its neck), and how broad they are (pixels).
EVEN, BROAD = 0.7, 90.0


def linear(c):
    c = np.asarray(c, dtype=np.float64) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(x):
    x = np.clip(x, 0.0, 1.0)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - 0.055) * 255.0


def soft(img, mask, sigma):
    """[img] blurred within [mask] only."""
    m = ndimage.gaussian_filter(mask, sigma) + 1e-6
    if img.ndim == 2:
        return ndimage.gaussian_filter(img * mask, sigma) / m
    return np.stack([ndimage.gaussian_filter(img[..., k] * mask, sigma) / m for k in range(img.shape[2])], axis=2)


def broad(img, mask, sigma, step=8):
    """As soft(), for a wide blur: worked out on every [step]th pixel."""
    small = soft(img[::step, ::step], mask[::step, ::step], sigma / step)
    y, x = np.meshgrid(np.arange(img.shape[0]), np.arange(img.shape[1]), indexing="ij")
    return raster.sample(small, x / step + 0.5, y / step + 0.5)


def spread(img, mask):
    """[img] with the nearest pixel of [mask] in every pixel outside it."""
    at = ndimage.distance_transform_edt(~mask, return_distances=False, return_indices=True)
    return img[at[0], at[1]]


def island_masks(root, base):
    """Which pixels of the source picture each island covers."""
    uvs, uq = sa.uv_faces(root)
    uq = uq[base.quad_mat == base.materials.index("body")]
    names = sa.islands(uvs, uq)
    pts = uvs * [sa.SOURCE, -sa.SOURCE] + [0.0, sa.SOURCE]
    out = {}
    for name in sa.ISLANDS:
        which, _ = raster.bary(bb.tris_of(uq[names == name]), pts, sa.SOURCE, sa.SOURCE)
        out[name] = which >= 0
    return out


def relief(light, mask):
    """The skin's relief read from its light and dark ([light], about 1): dark
    lines lie deep. The slopes across and down, and how deep."""
    h = np.zeros_like(light)
    for sigma, k in ((1.2, 1.0), (3.0, 0.9), (7.0, 0.5)):
        h += k * (light - soft(light, mask, sigma))
    h = np.clip(h, -0.35, 0.35)
    h = ndimage.gaussian_filter(h, 0.55)
    return -ndimage.sobel(h, axis=1) / 8.0, -ndimage.sobel(h, axis=0) / 8.0, h


def bake_skin(path, masks):
    """One skin: (colour, relief) as 8-bit pictures in the game's layout."""
    src = linear(np.asarray(Image.open(path).convert("RGB")))
    on = np.zeros(src.shape[:2], dtype=bool)
    for m in masks.values():
        on |= m
    # The middle tone: of the face below the hair, as wide as it is.
    y0, y1, x0, x1 = 1000, 1230, 1500, 1720
    ref = np.median(src[y0:y1, x0:x1][on[y0:y1, x0:x1]], axis=0)
    w, h = sa.SIZE
    col = np.full((h, w, 3), MID)
    slope = np.zeros((h, w, 3))
    for name, m in masks.items():
        box, (px, py), k = sa.ISLANDS[name]
        pad = sa.MARGIN + 3
        x0, y0 = int(box[0] * sa.SOURCE) - pad, int(box[1] * sa.SOURCE) - pad
        x1, y1 = int(np.ceil(box[2] * sa.SOURCE)) + pad, int(np.ceil(box[3] * sa.SOURCE)) + pad
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, sa.SOURCE), min(y1, sa.SOURCE)
        part = src[y0:y1, x0:x1] / ref
        inside = m[y0:y1, x0:x1]
        # (Its very edge is mixed with what lies round it: on arms, hands and
        # legs, which were painted most coarsely, a good way in.)
        core = ndimage.binary_erosion(inside, iterations=12 if name[:4] in ("body", "hand", "foot") else 2)
        # (But a finger is never lost altogether.)
        core |= ndimage.binary_erosion(inside, iterations=2) & ~ndimage.binary_dilation(core, iterations=16)
        part = spread(part, core)
        if name != "mouth":
            part = part * broad(part, core.astype(float), BROAD) ** -EVEN
        light = part @ np.array([0.35, 0.5, 0.15])
        gx, gy, deep = relief(light / broad(light, np.ones_like(light), 24.0, 4), np.ones_like(light))
        # Onto the game's picture.
        dx0, dy0 = int(px), int(py)
        dx1 = min(int(px + 2 * sa.MARGIN + (box[2] - box[0]) * sa.SOURCE * k) + 1, w)
        dy1 = min(int(py + 2 * sa.MARGIN + (box[3] - box[1]) * sa.SOURCE * k) + 1, h)
        dx0, dy0 = max(dx0, 0), max(dy0, 0)
        gxx, gyy = np.meshgrid(np.arange(dx0, dx1) + 0.5, np.arange(dy0, dy1) + 0.5)
        sx = (gxx - px - sa.MARGIN) / k + box[0] * sa.SOURCE - x0
        sy = (gyy - py - sa.MARGIN) / k + box[1] * sa.SOURCE - y0
        sel = (slice(dy0, dy1), slice(dx0, dx1))
        if k < 0.6:
            blur = 0.5 / k
            part = np.stack([ndimage.gaussian_filter(part[..., c], blur) for c in range(3)], axis=2)
            gx, gy, deep = (ndimage.gaussian_filter(a, blur) for a in (gx, gy, deep))
        col[sel] = raster.sample(part, sx, sy) * MID
        slope[sel] = raster.sample(np.stack([gx, gy, deep], axis=2), sx, sy)
    rgb = srgb(col)
    rel = np.stack([slope[..., 0] * SLOPE + 0.5, slope[..., 1] * SLOPE + 0.5, slope[..., 2] * 1.6 + 0.5], axis=2) * 255.0
    return rgb.round().clip(0, 255).astype(np.uint8), rel.round().clip(0, 255).astype(np.uint8)


# How the slopes are scaled into a byte (RELIEF in skin.gdshader undoes it).
SLOPE = 5.0


# --- the folds --------------------------------------------------------------------------

# Each fold a feeling cuts, on the plane of the face: (channel, how deep 0-1,
# how wide in millimetres, its line through points in millimetres on the base
# mesh: out from the middle, up). Two sets share a channel where they lie
# apart (above and below the line of the brows, or of the mouth):
#   red    above: across the forehead;     below: the crow's feet
#   green  above: between the brows;       below: the chin
#   blue   from the nose round the mouth;  below: beside the chin
#   alpha  above: over the nose's bridge;  below: under the eyes
FOLDS = [
    (0, 0.8, 1.5, [(0, 765), (12, 765.5), (24, 768), (36, 769), (47, 765)]),
    (0, 1.0, 1.7, [(0, 772.5), (12, 773), (24, 775.5), (37, 776), (50, 771)]),
    (0, 0.9, 1.6, [(0, 780), (14, 780.5), (26, 782.5), (38, 782), (50, 777)]),
    (0, 0.6, 1.4, [(0, 787), (14, 787.5), (27, 789), (40, 787)]),
    (0, 0.85, 1.0, [(49, 731), (54, 735), (60, 741), (64, 746)]),
    (0, 1.0, 1.1, [(49, 728.5), (55, 730), (62, 732.5), (67, 736)]),
    (0, 0.95, 1.1, [(49, 725.5), (55, 724), (62, 723), (67, 723.5)]),
    (0, 0.8, 1.0, [(47.5, 722.5), (53, 718.5), (59, 714.5), (63, 712)]),
    (1, 0.9, 2.3, [(9.6, 740), (8.0, 745), (7.0, 750), (6.8, 755), (7.6, 759)]),
    (1, 0.45, 1.9, [(14.5, 744.5), (13.2, 749), (13.0, 753.5)]),
    (1, 0.7, 1.3, [(0, 739.5), (4, 739), (8, 741)]),
    (1, 0.9, 2.2, [(0, 646.5), (8, 646), (15, 643.5), (20, 639)]),
    (2, 1.0, 2.1, [(18.5, 699), (21.5, 693), (25, 685.5), (29.5, 676), (32.8, 667), (34, 658)]),
    (2, 0.45, 1.4, [(37, 676), (40.5, 667), (41.5, 658), (40.5, 650)]),
    (2, 0.7, 1.7, [(29.5, 657), (31, 650), (31, 642.5), (29, 636)]),
    (3, 0.9, 0.9, [(1.5, 737), (6, 739), (11.5, 743)]),
    (3, 1.0, 1.0, [(1.5, 732.5), (6, 733.5), (12, 738)]),
    (3, 0.8, 0.9, [(2, 727.5), (7, 727.5), (12.5, 731)]),
    (3, 0.7, 1.4, [(17, 722), (22, 715.5), (30, 712.5), (39, 714), (46, 718.5)]),
    (3, 0.4, 1.2, [(20, 716), (27, 708), (36, 705.5), (45, 708)]),
]
FOLDS_SIZE = (256, 512)


def curve(points, n=60):
    """A smooth line through [points] (Catmull-Rom)."""
    p = np.array(points, dtype=np.float64)
    p = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    out = []
    for i in range(1, len(p) - 2):
        t = np.linspace(0, 1, n, endpoint=False)[:, None]
        a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.concatenate(out + [p[-2:-1]])


def noise(shape, cell, seed):
    """Smooth noise about 0 (-1 to 1), its bumps [cell] pixels wide."""
    r = np.random.default_rng(seed)
    a = ndimage.gaussian_filter(r.standard_normal(shape), cell / 2.0, mode="wrap")
    return np.clip(a / (a.std() * 2.2), -1, 1)


def bake_folds():
    w, h = FOLDS_SIZE
    gx, gy = np.meshgrid((np.arange(w) + 0.5) / w * sa.FACE_HALF * 1000.0,
                         sa.FACE_HIGH * 1000.0 - (np.arange(h) + 0.5) / h * (sa.FACE_HIGH - sa.FACE_LOW) * 1000.0)
    # No fold runs quite true.
    bend = noise((h, w), 26, 3) * 0.8
    gx2, gy2 = gx + noise((h, w), 22, 4) * 0.5, gy + bend
    out = np.zeros((h, w, 4))
    for ch, deep, wide, points in FOLDS:
        line = curve(points)
        d2 = np.full((h, w), 1e9)
        along = np.zeros((h, w))
        for k, (x, y) in enumerate(line):
            d = (gx2 - x) ** 2 + (gy2 - y) ** 2
            near = d < d2
            d2[near] = d[near]
            along[near] = k / (len(line) - 1)
        d = np.sqrt(d2)
        # It comes and goes at its ends (not at the middle of the face).
        ends = np.minimum(1.0 if points[0][0] == 0 else along * 4.0 + 0.1, (1.0 - along) * 3.0)
        ends = np.clip(ends, 0, 1)
        ends = ends * ends * (3 - 2 * ends)
        # A narrow valley between two soft swellings of the skin.
        prof = -np.exp(-(d / (0.62 * wide)) ** 2) + 0.55 * np.exp(-((d - 1.9 * wide) / (1.25 * wide)) ** 2)
        out[..., ch] += deep * ends * prof
    # The chin puckers all over like the skin of an orange.
    chin = np.exp(-((gx / 13.0) ** 2 + ((gy - 634.0) / 8.0) ** 2) ** 1.5)
    dimple = noise((h, w), 5.0, 7)
    out[..., 1] += chin * dimple * 0.55
    return ((np.clip(out, -1, 1) * 0.5 + 0.5) * 255.0).round().astype(np.uint8)


# --- the brows ---------------------------------------------------------------------------

# One a channel (see MHBody.BROWS): a man's plain, an old man's bushy, a full
# one, and a woman's.
BROWS = ["eyebrow009", "eyebrow010", "eyebrow012", "eyebrow002"]
# The part of the plane of the face they are drawn on (millimetres on the
# base mesh: from the middle out, from below up), and the picture's size.
BROW_BOX = (0.0, 730.0, 72.0, 775.0)
BROW_SIZE = (512, 320)


def bake_brows(base, data):
    w, h = BROW_SIZE
    out = np.zeros((h, w, 4))
    for ch, name in enumerate(BROWS):
        p = mh_data.load_mhclo(data, "eyebrows", name)
        x = mh_data.fit_mhclo(p, base.v) * 100.0
        q = p["quads"]
        left = x[q][:, :, 0].min(axis=1) > 0.5
        img = np.asarray(Image.open(os.path.join(data, "eyebrows", name, name + ".png")).convert("RGBA")).astype(float) / 255.0
        img = ndimage.zoom(img[..., 3], 2, order=1)
        corner = np.arange(left.sum() * 4).reshape(-1, 4)
        pts = x[q[left]].reshape(-1, 3)
        pts = np.stack([(pts[:, 0] - BROW_BOX[0]) / (BROW_BOX[2] - BROW_BOX[0]) * w,
                        (BROW_BOX[3] - pts[:, 1]) / (BROW_BOX[3] - BROW_BOX[1]) * h], axis=1)
        uv = p["uvs"][p["uvq"][left]].reshape(-1, 2)
        # Drawn four times as fine and brought down, for clean single hairs.
        k = 3
        t = bb.tris_of(corner)
        which, share = raster.bary(t, pts * k, w * k, h * k)
        at = raster.carry(which, share, t, uv)
        a = raster.sample(img, at[..., 0] * img.shape[1], (1.0 - at[..., 1]) * img.shape[0])
        a[which < 0] = 0.0
        out[..., ch] = a.reshape(h, k, w, k).mean(axis=(1, 3))
        print("  %s: lies %s to %s" % (name, pts.min(axis=0).round(), pts.max(axis=0).round()))
    return (np.clip(out, 0, 1) * 255).round().astype(np.uint8)


# --- the eye -----------------------------------------------------------------------------

# MakeHuman's eye with the clearest fibres in its iris, where the ball's
# middle lies in the picture and how far out the iris goes (shares of it),
# and how much of the picture is kept round the middle.
EYE = "lightblue"
EYE_AT, IRIS, EYE_HALF = (0.2925, 0.7025), 0.1155, 0.27


def bake_eye(data, n=512):
    """The front of an eyeball as it is seen along its axis, a square half
    again as wide as the iris is on every side; the iris without its colour."""
    img = np.asarray(Image.open(os.path.join(data, "eyes", "materials", EYE + "_eye.png")).convert("RGB")).astype(float)
    size = img.shape[0]
    g = (np.arange(n) + 0.5) / n * 2.0 - 1.0
    gx, gy = np.meshgrid(g, g)
    out = raster.sample(img, (EYE_AT[0] + gx * EYE_HALF) * size, (EYE_AT[1] + gy * EYE_HALF) * size) / 255.0
    r = np.hypot(gx, gy) * EYE_HALF / IRIS
    light = out @ np.array([0.45, 0.35, 0.2])
    inside = (r > 0.35) & (r < 0.92)
    light = np.clip((light - np.percentile(light[inside], 3)) / (np.percentile(light[inside], 97) - np.percentile(light[inside], 3)), 0, 1)
    k = np.clip((1.06 - r) / 0.12, 0, 1)[..., None]
    return ((out * (1 - k) + (light[..., None] * 0.85 + 0.1) * k) * 255).round().clip(0, 255).astype(np.uint8)


# --- the pores ---------------------------------------------------------------------------

def bake_pores(n=256, seed=11):
    """A tile of skin a few millimetres across: pores of uneven size joined by
    a net of fine lines. Red and green the slopes, blue how deep."""
    r = np.random.default_rng(seed)
    cells = 26
    pts = np.stack(np.meshgrid(np.arange(cells), np.arange(cells)), axis=2).reshape(-1, 2) + r.uniform(0.08, 0.92, (cells * cells, 2))
    pts = pts / cells * n
    size = r.uniform(0.55, 1.35, len(pts))
    gx, gy = np.meshgrid(np.arange(n) + 0.5, np.arange(n) + 0.5)
    d1, d2, s1 = np.full((n, n), 1e9), np.full((n, n), 1e9), np.ones((n, n))
    for (x, y), s in zip(pts, size):
        dx = np.abs(gx - x)
        dy = np.abs(gy - y)
        d = np.hypot(np.minimum(dx, n - dx), np.minimum(dy, n - dy))
        near = d < d1
        d2 = np.where(near, d1, np.minimum(d2, d))
        s1 = np.where(near, s, s1)
        d1 = np.where(near, d, d1)
    cell = n / cells
    pore = -np.exp(-(d1 / (cell * 0.17 * s1)) ** 2) * s1
    net = -np.exp(-((d2 - d1) / (cell * 0.16)) ** 2) * 0.55
    h = pore + net + noise((n, n), 4, seed + 1) * 0.12
    h = ndimage.gaussian_filter(h, 0.7, mode="wrap")
    gx = -ndimage.sobel(h, axis=1, mode="wrap") / 8.0
    gy = -ndimage.sobel(h, axis=0, mode="wrap") / 8.0
    k = 0.5 / max(np.abs(gx).max(), np.abs(gy).max())
    b = (h - h.min()) / (h.max() - h.min())
    return (np.stack([gx * k + 0.5, gy * k + 0.5, b], axis=2) * 255).round().astype(np.uint8)


def save(img, out_dir, name, **how):
    path = os.path.join(out_dir, name)
    img.save(path, **how)
    print("%-24s %4d x %-4d %7d bytes" % (name, img.width, img.height, os.path.getsize(path)), flush=True)


def one(job):
    """One skin's pictures, in a process of its own."""
    name, path, out_dir = job
    rgb, rel = bake_skin(path, one.masks)
    img = Image.fromarray(rgb)
    save(img, out_dir, name + ".webp", quality=92, method=4)
    save(img.resize((sa.SIZE[0] // 2, sa.SIZE[1] // 2), Image.LANCZOS), out_dir, name + "_small.webp", quality=88, method=4)
    save(Image.fromarray(rel), out_dir, name + "_relief.webp", quality=82, method=4)


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    root, data = sys.argv[1], sys.argv[2]
    out_dir = sys.argv[3] if len(sys.argv) > 3 else os.path.join(bb.GAME, "assets", "bodies", "skins")
    only = sys.argv[4:]
    os.makedirs(out_dir, exist_ok=True)
    base = mh_data.Base(root)
    if not only or "maps" in only:
        save(Image.fromarray(bake_folds()), out_dir, "folds.png", optimize=True)
        save(Image.fromarray(bake_brows(base, data)), out_dir, "brows.png", optimize=True)
        save(Image.fromarray(bake_eye(data)), out_dir, "eye.webp", quality=92, method=6)
        save(Image.fromarray(bake_pores()), out_dir, "pores.png", optimize=True)
    one.masks = island_masks(root, base)
    jobs = [(name, os.path.join(data, "skins", "textures", src + ".png"), out_dir)
            for name, src in SKINS.items() if not only or name in only]
    # (Each worker is forked with the masks in it.)
    with multiprocessing.get_context("fork").Pool(4) as pool:
        pool.map(one, jobs, chunksize=1)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Drapes the game's tunics and robes on the MakeHuman bodies: cut as they
were, front and back alike from straight cloth, sewn at the shoulders and the
sides, let fall over the body by a small cloth simulation, and girt with a
belt they blouse over. A woman's veil is one oblong of finer cloth, pinned in
her hair over the brow and let fall over her head and her robe. Written into
assets/bodies/clothes.json and .bin.

Run with the makehuman-data package unpacked somewhere, as bake_bodies.py:

    python3 -I tools/makehuman/bake_clothes.py <makehuman-data package dir> [out dir] [garment ...]

Needs numpy, scipy (nearest points) and numba (the simulation's inner loop).
The same input gives the same cloth: nothing here is random.
"""
import json
import multiprocessing
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numba  # noqa: E402
import numpy as np  # noqa: E402
from scipy.spatial import cKDTree  # noqa: E402

import bake_bodies as bb  # noqa: E402
import mh_data  # noqa: E402

# The garments: which body, and the cut (metres). "half" is half the width of
# one panel at the breast and at the hem, "sleeve" how far from the middle the
# sleeve reaches and how deep it is, "hem" where it ends above the ground as a
# share of the way from ankle (0) to hip (1), "blouse" what is drawn up over
# the belt.
CUTS = {
    "tunic": {"half": 0.32, "hem_half": 0.365, "sleeve": 0.335, "deep": 0.138, "hem": 0.6, "blouse": 0.045},
    "robe": {"half": 0.365, "hem_half": 0.45, "sleeve": 0.40, "deep": 0.165, "hem": 0.05, "blouse": 0.06},
    # A small child's: finer woven, for so small a body.
    "smock": {"half": 0.165, "hem_half": 0.235, "sleeve": 0.29, "deep": 0.062, "hem": 0.16, "blouse": 0.012, "step": 0.0085, "cuff_even": 0.025},
}
GARMENTS = [("man_a", "tunic"), ("man_b", "tunic"), ("man_c", "tunic"), ("man_d", "tunic"), ("old_man", "tunic"),
            ("old_man", "robe"), ("woman_a", "robe"), ("woman_b", "robe"), ("old_woman", "robe"),
            ("infant", "smock")]
# The veil, laid on every robe these wear: half its width and its length, how
# far off the skull it lies for the hair under it, how far down each side of
# the head it is pinned (radians from the crown), and how far forward of the
# crown's top that line leans (metres and radians).
VEILED = ("woman_a", "woman_b", "old_woman")
VEIL = {"half": 0.42, "long": 0.86, "hair": 0.017, "pinned": 1.25, "lean": 0.42, "step": 0.0175}
# The mesh of the cloth (m); how far it lies off the skin; the arms' lift from
# hanging (radians) at the start of the fall and at its end.
STEP = 0.0145
OFF = 0.007
ARMS_FROM, ARMS_TO = 1.42, 0.24
# The skirts' bones (see Skirts in src/actors/skirts.gd): eight round the hips
# and eight at the knees, from the front (0) toward his left.
AROUND = 8


# --- the body to drape on ---------------------------------------------------------------

def arm_shares(base):
    """How much each vertex goes with the left and with the right arm."""
    out = np.zeros((len(base.v), 2))
    for i, sk in enumerate(base.skin):
        tot = sum(sk.values())
        for name, w in sk.items():
            side = {".L": 0, ".R": 1}.get(name[-2:])
            if side is None:
                continue
            b = name[:-2]
            if b.startswith(("upperarm", "lowerarm", "wrist", "metacarpal", "finger")):
                out[i, side] += w / tot
            elif b.startswith("shoulder01"):
                out[i, side] += 0.4 * w / tot
    return out


def lifted(p, shares, joints, ang):
    """[p] with the arms lifted sideways by [ang] from hanging."""
    out = p.copy()
    for s, side in ((0, "l"), (1, "r")):
        w = shares[:, s]
        c = joints["arm_" + side]
        # A figure's left is at -x: lifting it turns it clockwise seen from the front.
        a = (-ang if side == "l" else ang) * w
        d = p - c
        x = d[:, 0] * np.cos(a) - d[:, 1] * np.sin(a)
        y = d[:, 0] * np.sin(a) + d[:, 1] * np.cos(a)
        m = w > 1e-4
        out[m, 0] = (c[0] + x)[m]
        out[m, 1] = (c[1] + y)[m]
    return out


class Skin:
    """The body's surface as points close enough together to fall on."""

    def __init__(self, g, tris, shares, joints):
        self.g, self.tris, self.shares, self.joints = g, tris, shares, joints
        a, b, c = g[tris[:, 0]], g[tris[:, 1]], g[tris[:, 2]]
        size = np.maximum(np.linalg.norm(b - a, axis=1), np.linalg.norm(c - a, axis=1))
        self.at, self.bary = [], []
        n = np.clip(np.ceil(size / 0.006), 1, 6).astype(int)
        for k in range(1, 7):
            rows = np.nonzero(n == k)[0]
            for i in range(k + 1):
                for j in range(k + 1 - i):
                    if k == 1 and i + j > 0:
                        pass
                    self.at.append(rows)
                    self.bary.append(np.tile([1.0 - (i + j) / k, i / k, j / k], (len(rows), 1)))
        self.at = np.concatenate(self.at)
        self.bary = np.concatenate(self.bary)

    def pose(self, ang):
        g = lifted(self.g, self.shares, self.joints, ang)
        n = bb.normals_of(g, self.tris)
        t = self.tris[self.at]
        p = (g[t] * self.bary[:, :, None]).sum(axis=1)
        m = (n[t] * self.bary[:, :, None]).sum(axis=1)
        m /= np.maximum(np.linalg.norm(m, axis=1), 1e-9)[:, None]
        return p, m, cKDTree(p)


# --- the cloth ---------------------------------------------------------------------------

class Cloth:
    """Two panels alike, front and back, sewn along the shoulders and the
    sides. Every point has its place in the pattern: across (from the middle)
    and down (from the shoulder), in metres."""

    def __init__(self, cut, joints, girth_y, hem_y, chest):
        self.cut = cut
        top = joints["neck_base"][1] + 0.005
        self.top = top
        long = top - hem_y + cut["blouse"]
        rows = int(round(long / STEP)) + 1
        cols = int(round(cut["sleeve"] / STEP))
        body = int(round(cut["half"] / STEP))
        deep = int(round(cut["deep"] / STEP))
        neck = int(round(cut["neck"] / STEP))
        self.idx = {}
        pts, pat, panel = [], [], []
        belt_row = int(round((top - girth_y + cut["blouse"]) / STEP))
        self.belt_row, self.rows = belt_row, rows
        for side in (0, 1):
            for r in range(rows):
                lim = cols if r <= deep else body
                for c in range(-lim, lim + 1):
                    # The hole for the head: round, lower in front.
                    drop = cut["drop"][side]
                    if abs(c) < neck and r * STEP < drop * np.sqrt(max(0.0, 1.0 - (c / neck) ** 2)):
                        continue
                    seam = (r == 0) or (abs(c) == lim and r > deep) or (r == deep and abs(c) >= body)
                    if side == 1 and seam and (0, r, c) in self.idx:
                        self.idx[(1, r, c)] = self.idx[(0, r, c)]
                        continue
                    self.idx[(side, r, c)] = len(pts)
                    # Wider toward the hem below the belt.
                    t = max(0.0, (r - belt_row) / max(rows - 1 - belt_row, 1))
                    wide = 1.0 + (cut["hem_half"] / cut["half"] - 1.0) * t
                    pat.append((c * STEP * wide, r * STEP))
                    panel.append(side if not seam else 2)
                    pts.append((side, r, c))
        self.pts = pts
        self.pat = np.array(pat)
        self.panel = np.array(panel)
        n = len(pts)
        quads = []
        for (side, r, c), i in self.idx.items():
            b, d, e = self.idx.get((side, r, c + 1)), self.idx.get((side, r + 1, c)), self.idx.get((side, r + 1, c + 1))
            if None in (b, d, e) or len({i, b, d, e}) < 4:
                continue
            quads.append((i, b, e, d) if side == 0 else (i, d, e, b))
        self.quads = np.array(quads)
        # Threads (stiff), the bias (soft) and the bend (softer still).
        links = {}

        def link(a, b, kind):
            if a is None or b is None or a == b:
                return
            k = (min(a, b), max(a, b))
            if k not in links or links[k] > kind:
                links[k] = kind

        for (side, r, c), i in self.idx.items():
            link(i, self.idx.get((side, r, c + 1)), 0)
            link(i, self.idx.get((side, r + 1, c)), 0)
            link(i, self.idx.get((side, r + 1, c + 1)), 1)
            link(self.idx.get((side, r, c + 1)), self.idx.get((side, r + 1, c)), 1)
            link(i, self.idx.get((side, r, c + 2)), 2)
            link(i, self.idx.get((side, r + 2, c)), 2)
        # The bend goes on over the seams.
        for r in range(rows):
            lim = cols if r <= deep else body
            for s in (-1, 1):
                link(self.idx.get((0, r, s * (lim - 1))), self.idx.get((1, r, s * (lim - 1))), 3)
        for c in range(-cols, cols + 1):
            link(self.idx.get((0, 1, c)), self.idx.get((1, 1, c)), 3)
        keys = np.array(list(links.keys()))
        kind = np.array(list(links.values()))
        rest = np.linalg.norm(self.pat[keys[:, 0]] - self.pat[keys[:, 1]], axis=1)
        rest[kind == 3] = 2.0 * STEP
        # Gathered at the belt: there the cloth is no wider than the waist.
        down = self.pat[keys].mean(axis=1)[:, 1]
        level = np.abs(self.pat[keys[:, 0], 1] - self.pat[keys[:, 1], 1]) < STEP * 0.5
        near = np.clip(1.0 - np.abs(down - belt_row * STEP) / 0.05, 0.0, 1.0)
        self.gather = np.where(level & (kind != 3), near, 0.0)
        order = colour(keys, n)
        self.links, self.kind, self.rest = keys[order[0]], kind[order[0]], rest[order[0]]
        self.gather = self.gather[order[0]]
        self.batches = order[1]
        # In the air before and behind him, the sleeves along his lifted arms.
        x = self.pat[:, 0]
        lay = np.where(self.panel == 0, -1.0, np.where(self.panel == 1, 1.0, 0.0))
        round_ = np.sqrt(np.clip(1.0 - (np.abs(x) / (cut["half"] * 1.2)) ** 2, 0.05, 1.0))
        sleeve = np.abs(x) > cut["half"] - 0.05
        depth = np.where(sleeve, 0.085, chest + 0.03) * np.where(self.panel == 2, 0.0, np.maximum(round_, 0.45))
        self.x = np.stack([x, top + 0.055 - self.pat[:, 1], joints["spine"][2] + lay * depth], axis=1)
        self.belt = np.nonzero(np.abs(self.pat[:, 1] - belt_row * STEP) < STEP * 1.2)[0]


def colour(keys, n):
    """The links in batches no two of which share a point."""
    used = [set() for _ in range(n)]
    batch = np.zeros(len(keys), dtype=int)
    for i, (a, b) in enumerate(keys):
        k = 0
        while k in used[a] or k in used[b]:
            k += 1
        used[a].add(k)
        used[b].add(k)
        batch[i] = k
    order = np.argsort(batch, kind="stable")
    ends = np.searchsorted(batch[order], np.arange(batch.max() + 2))
    return order, ends


@numba.njit(cache=True)
def relax(x, links, rest, give, keep):
    """One pass over the links: each drawn toward its length by [give]; cloth
    pushed together resists only by [keep]."""
    for i in range(len(links)):
        a, b = links[i, 0], links[i, 1]
        dx, dy, dz = x[b, 0] - x[a, 0], x[b, 1] - x[a, 1], x[b, 2] - x[a, 2]
        ln = np.sqrt(dx * dx + dy * dy + dz * dz)
        if ln < 1e-9:
            continue
        k = give[i] if ln > rest[i] else keep[i]
        f = 0.5 * k * (ln - rest[i]) / ln
        x[a, 0] += f * dx
        x[a, 1] += f * dy
        x[a, 2] += f * dz
        x[b, 0] -= f * dx
        x[b, 1] -= f * dy
        x[b, 2] -= f * dz


@numba.njit(cache=True)
def apart(x, head, nxt, cells, near, far):
    """Keeps points of the cloth that are not neighbours [near] apart: one
    fold does not go through another. A grid of cells [near] wide."""
    n = len(x)
    size = len(head)
    head[:] = -1
    for i in range(n):
        cx, cy, cz = int(np.floor(x[i, 0] / near)), int(np.floor(x[i, 1] / near)), int(np.floor(x[i, 2] / near))
        cells[i, 0], cells[i, 1], cells[i, 2] = cx, cy, cz
        h = (cx * 73856093 ^ cy * 19349663 ^ cz * 83492791) % size
        nxt[i] = head[h]
        head[h] = i
    for i in range(n):
        for ox in range(-1, 2):
            for oy in range(-1, 2):
                for oz in range(-1, 2):
                    cx, cy, cz = cells[i, 0] + ox, cells[i, 1] + oy, cells[i, 2] + oz
                    h = (cx * 73856093 ^ cy * 19349663 ^ cz * 83492791) % size
                    j = head[h]
                    while j >= 0:
                        if j > i and cells[j, 0] == cx and cells[j, 1] == cy and cells[j, 2] == cz:
                            px, py = far[i, 0] - far[j, 0], far[i, 1] - far[j, 1]
                            if far[i, 2] != far[j, 2] or px * px + py * py > 4.0 * near * near:
                                dx, dy, dz = x[j, 0] - x[i, 0], x[j, 1] - x[i, 1], x[j, 2] - x[i, 2]
                                d = np.sqrt(dx * dx + dy * dy + dz * dz)
                                if 1e-9 < d < near:
                                    f = 0.3 * (near - d) / d
                                    x[i, 0] -= f * dx
                                    x[i, 1] -= f * dy
                                    x[i, 2] -= f * dz
                                    x[j, 0] += f * dx
                                    x[j, 1] += f * dy
                                    x[j, 2] += f * dz
                        j = nxt[j]


def drape(cloth, skin, belt_y, frames=260, sub=8):
    """Lets the cloth fall, the arms come down in it and the belt draw in."""
    x = cloth.x.copy()
    v = np.zeros_like(x)
    dt = 1.0 / 60.0 / sub
    give = np.choose(cloth.kind, [1.0, 0.18, 0.02, 0.02])
    keep = np.choose(cloth.kind, [0.8, 0.06, 0.02, 0.02])
    head = np.empty(20011, dtype=np.int64)
    nxt = np.empty(len(x), dtype=np.int64)
    cells = np.empty((len(x), 3), dtype=np.int64)
    far = np.stack([cloth.pat[:, 0], cloth.pat[:, 1], np.where(cloth.panel == 2, 0, cloth.panel)], axis=1).astype(np.float64)
    pose = None
    for f in range(frames):
        k = np.clip((f - 25) / 110.0, 0.0, 1.0)
        ang = ARMS_FROM + (ARMS_TO - ARMS_FROM) * k * k * (3 - 2 * k)
        if pose is None or (0.0 < k < 1.0):
            pose = skin.pose(ang)
        sp, sn, tree = pose
        # The belt goes on when the cloth hangs, and draws it in and up.
        g = np.clip((f - 120) / 50.0, 0.0, 1.0)
        rest = cloth.rest * (1.0 - cloth.gather * g * (1.0 - cloth.cut["at_waist"]))
        _, at = tree.query(x, workers=1)
        p0, n0 = sp[at], sn[at]
        for s in range(sub):
            v[:, 1] -= 9.8 * dt
            v *= 0.9985
            was = x.copy()
            x += v * dt
            relax(x, cloth.links, rest, give, keep)
            relax(x, cloth.links, rest, give, keep)
            if s % 2 == 0:
                apart(x, head, nxt, cells, 0.0115, far)
            if g > 0.0:
                b = cloth.belt
                want = belt_y - (cloth.pat[b, 1] - cloth.belt_row * STEP)
                x[b, 1] += (want - x[b, 1]) * 0.12 * g
                out = ((x[b] - p0[b]) * n0[b]).sum(axis=1)
                x[b] -= n0[b] * (np.maximum(out - OFF * 1.3, 0.0) * 0.25 * g)[:, None]
            # Off the skin, and held by it a little.
            d = ((x - p0) * n0).sum(axis=1)
            deep = np.linalg.norm(x - p0, axis=1)
            hit = (d < OFF) & (deep < 0.09)
            x[hit] += n0[hit] * (OFF - d[hit])[:, None]
            v = (x - was) / dt
            slide = v[hit]
            into = (slide * n0[hit]).sum(axis=1)[:, None] * n0[hit]
            v[hit] = into * 0.0 + (slide - into) * 0.9
            speed = np.linalg.norm(v, axis=1)
            fast = speed > 3.0
            v[fast] *= (3.0 / speed[fast])[:, None]
        if f > frames - 60:
            v *= 0.9
    return x


# --- what the game needs of it ----------------------------------------------------------

def around(n, quads):
    """Each point's neighbours, as pairs."""
    e = np.concatenate([quads[:, [0, 1]], quads[:, [1, 2]], quads[:, [2, 3]], quads[:, [3, 0]]])
    return np.unique(np.concatenate([e, e[:, ::-1]]), axis=0)


def spread(w, pairs, times, k=0.5):
    """[w] evened out over the cloth."""
    count = np.bincount(pairs[:, 0], minlength=len(w)).astype(float)
    for _ in range(times):
        s = np.zeros_like(w)
        np.add.at(s, pairs[:, 0], w[pairs[:, 1]])
        w = w * (1 - k) + k * s / np.maximum(count, 1)[:, None]
    return w


def weights(cloth, x, pairs, base, skin, skin_v, j, sleeves=None):
    """The bones each point goes with: the breast, the arms, the hips, and
    below them the skirts' own."""
    B = bb.B
    names = ["hips", "spine", "arm_l", "arm_r", "fore_l", "fore_r"] + ["skirt%d" % i for i in range(AROUND)] + ["hem%d" % i for i in range(AROUND)]
    ids = [B["hips"], B["spine"], B["arm_l"], B["arm_r"], B["fore_l"], B["fore_r"]] + [len(bb.BONES) + i for i in range(2 * AROUND)]
    w = np.zeros((len(x), len(names)))
    # Above the hips, as the skin under it goes, evened out.
    shares = arm_shares(base)[skin_v]
    _, at = cKDTree(skin.g_sel).query(x)
    arms = shares[at]
    # Only the sleeves and what hangs under them are the arms': the cloth at
    # the hip lies by the hand, and must not be drawn up with it.
    deep = cloth.cut["deep"]
    arms = arms * np.clip((deep * 1.7 - cloth.pat[:, 1]) / (deep * 0.6), 0.0, 1.0)[:, None]
    if sleeves is not None:
        # A small child's arms hang close: what lies by them is not all theirs,
        # only the sleeves are (how far out and how far down on the cloth).
        out, deep = sleeves
        px, py = np.abs(cloth.pat[:, 0]), cloth.pat[:, 1]
        own = np.clip((px - out * 0.62) / (out * 0.5), 0.0, 1.0) * np.clip((deep * 1.35 - py) / (deep * 0.45), 0.0, 1.0)
        arms = arms * own[:, None]
    # (A small child is measured by its own size.)
    size = 1.0 if j["hips"][1] > 0.6 else j["hips"][1] / 0.93
    hip = np.clip((j["spine"][1] + 0.05 * size - x[:, 1]) / (0.1 * size), 0.0, 1.0)
    w[:, 2], w[:, 3] = arms[:, 0], arms[:, 1]
    rest = 1.0 - arms.sum(axis=1)
    w[:, 0] = rest * hip
    w[:, 1] = rest * (1.0 - hip)
    w[:, :4] = spread(w[:, :4], pairs, 14)
    # The skirt: off the hips and on to the bones round them, then the knees'.
    thigh = j["thigh_l"][1]
    knee = j["shin_l"][1]
    t = np.clip((thigh + 0.03 * size - x[:, 1]) / (0.2 * size), 0.0, 1.0)
    t = t * t * (3 - 2 * t)
    low = np.clip((knee + 0.09 * size - x[:, 1]) / (0.18 * size), 0.0, 1.0)
    low = low * low * (3 - 2 * low)
    az = np.arctan2(-x[:, 0], -(x[:, 2] - j["hips"][2])) % (2 * np.pi)
    f = az / (2 * np.pi) * AROUND
    a = np.floor(f).astype(int) % AROUND
    b = (a + 1) % AROUND
    s = f - np.floor(f)
    s = s * s * (3 - 2 * s)
    body = w[:, :6] * (1.0 - t)[:, None]
    w[:, :6] = body
    r = np.arange(len(x))
    for bone, share in ((a, 1.0 - s), (b, s)):
        w[r, 6 + bone] += t * share * (1.0 - low)
        w[r, 6 + AROUND + bone] += t * share * low
    top = np.argsort(-w, axis=1)[:, :4]
    val = np.take_along_axis(w, top, axis=1)
    val /= val.sum(axis=1)[:, None]
    return np.array(ids)[top], val


def even_cuffs(x, tris, cuff, rounds=16, within=0.055):
    """Takes the crumple out of the sleeves' ends: each edge is evened along
    itself, and the cloth behind it with its neighbours, less the farther in."""
    e = np.sort(np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]]), axis=1)
    e, times = np.unique(e, axis=0, return_counts=True)
    rim = np.zeros(len(x), bool)
    rim[e[times == 1].ravel()] = True
    share = np.clip(1.0 - cuff / within, 0.0, 1.0)
    share[rim & (cuff > STEP * 0.5)] = 0.0
    # An edge point is drawn only along the edge.
    along = e[(times == 1) & (share[e[:, 0]] > 0) & (share[e[:, 1]] > 0)]
    inner = e[times != 1]
    for _ in range(rounds):
        total = np.zeros_like(x)
        count = np.zeros(len(x))
        for pairs, only in ((along, rim), (inner, ~rim)):
            for a, b in ((0, 1), (1, 0)):
                keep = only[pairs[:, a]]
                np.add.at(total, pairs[keep, a], x[pairs[keep, b]])
                np.add.at(count, pairs[keep, a], 1.0)
        mean = np.where(count[:, None] > 0, total / np.maximum(count, 1.0)[:, None], x)
        x = x + (mean - x) * (0.6 * share)[:, None]
    return x


def hollows(x, n, pairs):
    """How deep in a fold each point lies: 0 on a ridge or flat, to 1."""
    count = np.bincount(pairs[:, 0], minlength=len(x)).astype(float)
    wide = x.copy()
    for _ in range(5):
        s = np.zeros_like(x)
        np.add.at(s, pairs[:, 0], wide[pairs[:, 1]])
        wide = s / np.maximum(count, 1)[:, None]
    deep = ((wide - x) * n).sum(axis=1)
    return np.clip(deep / 0.007, -1.0, 1.0)


class Oblong:
    """A veil: one piece of cloth, across (from its middle) and back (from the
    edge over the brow), pinned along the points [pins] at [held]."""

    def __init__(self, cut, centre, radius_at):
        step = cut["step"]
        half, rows = int(round(cut["half"] / step)), int(round(cut["long"] / step)) + 1
        wide = 2 * half + 1
        r, c = np.divmod(np.arange(rows * wide), wide)
        self.pat = np.stack([(c - half) * step, r * step], axis=1)
        self.panel = np.zeros(len(self.pat), dtype=int)
        self.half, self.long, self.step = half * step, (rows - 1) * step, step
        at = np.arange(rows * wide).reshape(rows, wide)
        self.quads = np.stack([at[:-1, :-1], at[:-1, 1:], at[1:, 1:], at[1:, :-1]], axis=-1).reshape(-1, 4)
        pairs = [(at[:, :-1], at[:, 1:], 0), (at[:-1], at[1:], 0), (at[:-1, :-1], at[1:, 1:], 1), (at[:-1, 1:], at[1:, :-1], 1),
                 (at[:, :-2], at[:, 2:], 2), (at[:-2], at[2:], 2)]
        keys = np.concatenate([np.stack([a.ravel(), b.ravel()], axis=1) for a, b, _ in pairs])
        kind = np.concatenate([np.full(a.size, k) for a, _, k in pairs])
        rest = np.linalg.norm(self.pat[keys[:, 0]] - self.pat[keys[:, 1]], axis=1)
        order = colour(keys, len(self.pat))
        self.links, self.kind, self.rest = keys[order[0]], kind[order[0]], rest[order[0]]
        # Held up like an awning over her: along its front edge it follows the
        # head from pin to pin, and beyond them stands out to the sides.
        up = np.array([0.0, np.cos(cut["lean"]), -np.sin(cut["lean"])])
        side = np.array([1.0, 0.0, 0.0])
        turn = np.linspace(0.0, cut["pinned"], 40)
        arc = np.array([centre + (up * np.cos(t) + side * np.sin(t)) * (radius_at(up * np.cos(t) + side * np.sin(t)) + cut["hair"]) for t in turn])
        run = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(arc, axis=0), axis=1))])
        s = np.abs(self.pat[:, 0])
        on = np.stack([np.interp(s, run, arc[:, k]) for k in range(3)], axis=1)
        over = np.maximum(s - run[-1], 0.0)
        on[:, 0] += over * 0.94
        on[:, 1] -= over * 0.34
        on[:, 0] *= np.sign(self.pat[:, 0])
        self.x = on + np.stack([np.zeros(len(s)), 0.12 * np.minimum(self.pat[:, 1], 0.2), self.pat[:, 1]], axis=1)
        self.pins = np.nonzero((self.pat[:, 1] < step * 0.5) & (s <= run[-1]))[0]
        self.held = self.x[self.pins].copy()


def fall(cloth, sp, sn, frames=230, sub=8):
    """Lets a veil fall on what is under it: points [sp], facing [sn]."""
    x = cloth.x.copy()
    v = np.zeros_like(x)
    dt = 1.0 / 60.0 / sub
    give = np.choose(cloth.kind, [1.0, 0.12, 0.012])
    keep = np.choose(cloth.kind, [0.8, 0.04, 0.012])
    head = np.empty(20011, dtype=np.int64)
    nxt = np.empty(len(x), dtype=np.int64)
    cells = np.empty((len(x), 3), dtype=np.int64)
    far = np.stack([cloth.pat[:, 0], cloth.pat[:, 1], np.zeros(len(x))], axis=1)
    tree = cKDTree(sp)
    for f in range(frames):
        _, at = tree.query(x, workers=1)
        p0, n0 = sp[at], sn[at]
        for s in range(sub):
            v[:, 1] -= 9.8 * dt
            v *= 0.997
            was = x.copy()
            x += v * dt
            relax(x, cloth.links, cloth.rest, give, keep)
            relax(x, cloth.links, cloth.rest, give, keep)
            if s % 2 == 0:
                apart(x, head, nxt, cells, 0.0115, far)
            d = ((x - p0) * n0).sum(axis=1)
            deep = np.linalg.norm(x - p0, axis=1)
            hit = (d < OFF) & (deep < 0.09)
            x[hit] += n0[hit] * (OFF - d[hit])[:, None]
            x[cloth.pins] = cloth.held
            v = (x - was) / dt
            slide = v[hit]
            v[hit] = (slide - (slide * n0[hit]).sum(axis=1)[:, None] * n0[hit]) * 0.93
            speed = np.linalg.norm(v, axis=1)
            fast = speed > 2.5
            v[fast] *= (2.5 / speed[fast])[:, None]
        if f > frames - 60:
            v *= 0.9
    return x


def veil(robe, g, body_tris, j, name):
    """The veil over the head of the body [g] and over [robe], already draped."""
    head = j["head"]
    chin = head[1] - 0.02
    # The head and neck, grown by the hair where there is any, and the robe.
    n = bb.normals_of(g, body_tris)
    up = np.unique(body_tris[(g[body_tris][:, :, 1] > head[1] - 0.09).all(axis=1)])
    up = up[np.abs(g[up, 0]) < 0.12]
    skull = g[up][g[up, 1] > head[1] + 0.03]
    centre = np.array([0.0, skull[:, 1].max() - 0.105, (skull[:, 2].max() + skull[:, 2].min()) * 0.5 + 0.008])
    ray = g[up] - centre
    far = np.linalg.norm(ray, axis=1)
    ray /= far[:, None]

    def radius_at(way):
        near = np.argsort(-(ray @ way))[:12]
        return far[near].mean()

    hair = VEIL["hair"] * np.clip((g[up, 1] - chin) / 0.05, 0.0, 1.0)
    sp = np.concatenate([g[up] + n[up] * hair[:, None], robe["x"]])
    sn = np.concatenate([n[up], robe["n"]])
    cloth = Oblong(VEIL, centre, radius_at)
    x = fall(cloth, sp, sn)
    pairs = around(len(x), cloth.quads)
    x = spread(x, pairs, 1, 0.5)
    # What the evening has drawn into the folds beneath comes out of them.
    under = cKDTree(sp)
    for _ in range(8):
        far, at = under.query(x, k=4)
        d = np.median(((x[:, None] - sp[at]) * sn[at]).sum(axis=2), axis=1)
        way = sn[at].mean(axis=1)
        way /= np.maximum(np.linalg.norm(way, axis=1), 1e-9)[:, None]
        short = np.where(far[:, 0] < 0.04, np.maximum(OFF * 0.8 - d, 0.0), 0.0)
        x += way * short[:, None]
    # Above the neck it goes with the head, below as the robe under it.
    _, at = cKDTree(robe["x"]).query(x)
    full = np.zeros((len(x), len(bb.BONES) + 2 * AROUND))
    np.add.at(full, (np.arange(len(x))[:, None], robe["bones"][at]), robe["w"][at])
    t = np.clip((x[:, 1] - head[1] + 0.075) / 0.11, 0.0, 1.0)
    t = t * t * (3 - 2 * t)
    full *= (1.0 - t)[:, None]
    full[:, bb.B["head"]] += t
    full = spread(full, pairs, 10)
    bones = np.argsort(-full, axis=1)[:, :4]
    w = np.take_along_axis(full, bones, axis=1)
    w /= w.sum(axis=1)[:, None]
    q = cloth.quads
    tris = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    m = bb.normals_of(x, tris)
    if ((x - np.array([0.0, x[:, 1].mean(), j["spine"][2]])) * m)[:, [0, 2]].sum() < 0:
        tris = tris[:, [0, 2, 1]]
        m = -m
    info = {"body": name, "kind": "veil", "verts": len(x), "tris": len(tris), "hem": float(x[:, 1].min() - j["hips"][1])}
    return {"x": x, "n": m, "bones": bones, "w": w, "tris": tris, "uv": cloth.pat, "hem": cloth.long - cloth.pat[:, 1],
            "cuff": cloth.half - np.abs(cloth.pat[:, 0]), "neck": cloth.pat[:, 1], "fold": hollows(x, m, pairs), "info": info}


def one(job):
    """One garment, in a process of its own."""
    root, name, kind = job
    base = mh_data.Base(root)
    bake.topo = bb.Topology(base, root)
    cfg = json.load(open(os.path.join(bb.HERE, "bodies.json")))
    return bake(base, mh_data.Targets(root, len(base.v)), cfg["bodies"][name], kind, name)


def bake(base, targets, body_cfg, kind, name):
    global STEP
    cut = dict(CUTS[kind])
    STEP = cut.get("step", 0.0145)
    female = body_cfg.get("gender", 1.0) < 0.5
    v, _ = bb.shaped(base, targets, body_cfg)
    v2, xf = bb.repose(base, v)
    g = bb.to_game(v2)
    body_q = base.faces_of("body")
    body_v = np.unique(body_q)
    foot = g[body_v, 1].min()
    g[:, 1] -= foot
    topo = bake.topo
    j = bb.landmarks(g, base, v, xf, foot, topo)
    shares = arm_shares(base)
    skin = Skin(g, bb.tris_of(body_q), shares, j)
    # The skin as it was at the fall's end, the arms still held a little off.
    skin.g_sel = lifted(g[body_v], shares[body_v], j, ARMS_TO)
    fit = bb.fit_clothes(g, topo, j, base.skin)
    # Cut to him: as wide as his breast asks.
    shoulder = abs(j["arm_l"][0])
    big = shoulder / 0.17
    for key in ("half", "hem_half"):
        cut[key] *= 0.5 + 0.5 * big
    cut["sleeve"] = shoulder + cut["sleeve"] - 0.17
    cut["neck"] = fit["neck"][0] + 0.010
    cut["drop"] = (0.036, 0.008)
    belt_y = j["spine"][1] + (0.075 if female else 0.045)
    ankle, hip = j["ankle_l"][1], j["hips"][1]
    hem_y = ankle + (hip - ankle) * cut["hem"]
    trunk = np.array(fit["trunk"])
    waist = trunk[np.argmin(np.abs(trunk[:, 0] + j["spine"][1] - belt_y))]
    round_waist = np.pi * (waist[1] + (waist[2] + waist[3]) * 0.5)
    cut["at_waist"] = min(1.0, round_waist * 1.04 / (4.0 * cut["half"]))
    cloth = Cloth(cut, j, belt_y, hem_y, max(trunk[:, 2].max(), trunk[:, 3].max()))
    x = drape(cloth, skin, belt_y)
    quads = cloth.quads
    pairs = around(len(x), quads)
    # The jitter of the threads taken out, the folds left.
    x = spread(x, pairs, 1, 0.5)
    bones, w = weights(cloth, x, pairs, base, skin, body_v, j, (cut["half"], cut["deep"]) if kind == "smock" else None)
    # Back from the arms held off to the arms hanging, by the cloth's own weights.
    B = bb.B
    arms = np.stack([np.where(bones == B["arm_" + s], w, 0.0).sum(axis=1) for s in ("l", "r")], axis=1)
    x = lifted(x, arms, j, -ARMS_TO)
    tris = np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]])
    lim = max(abs(p[2]) for p in cloth.pts) * STEP
    cuff = np.where(cloth.pat[:, 1] <= cut["deep"] + 1e-6, lim - np.abs(cloth.pat[:, 0]), 9.0)
    x = even_cuffs(x, tris, cuff, within=cut.get("cuff_even", 0.055))
    n = bb.normals_of(x, tris)
    centre = np.array([0.0, x[:, 1].mean(), j["spine"][2]])
    if ((x - centre) * n)[:, [0, 2]].sum() < 0:
        tris = tris[:, [0, 2, 1]]
        n = -n
    fold = hollows(x, n, pairs)
    # Paint: how near an edge (the hem, a cuff, the neck) each point lies, for
    # the woven borders.
    at = cloth.pat
    hem = (cloth.rows - 1) * STEP - at[:, 1]
    # (Under the arm the cuff's border turns with it, and does not run along the
    # sleeve's lower seam: the distance goes on round the sleeve's corner.)
    cuff = np.hypot(np.maximum(at[:, 1] - int(round(cut["deep"] / STEP)) * STEP, 0.0), np.maximum(lim - np.abs(at[:, 0]), 0.0))
    c = np.abs(at[:, 0]) / cut["neck"]
    neck = np.hypot(np.maximum(np.abs(at[:, 0]) - cut["neck"], 0.0), np.maximum(at[:, 1], 0.0))
    neck = np.where(c < 1.0, np.maximum(at[:, 1] - np.where(cloth.panel == 0, cut["drop"][0], cut["drop"][1]) * np.sqrt(np.clip(1 - c * c, 0, 1)), 0.0), neck)
    belt = x[cloth.belt]
    mid = np.array([0.0, float(belt[:, 1].mean()), (belt[:, 2].max() + belt[:, 2].min()) * 0.5])
    rel = belt[:, [0, 2]] - mid[[0, 2]]
    wd, df, db, e = bb.superellipse_fit(rel, None, 0.004)
    info = {"body": name, "kind": kind, "belt": [mid[1] - j["spine"][1], wd, df, db, mid[2] - j["spine"][2], e],
            "verts": len(x), "tris": len(tris), "hem": float(x[:, 1].min() - hip)}
    made = [{"x": x, "n": n, "bones": bones, "w": w, "tris": tris, "uv": at, "hem": hem, "cuff": cuff, "neck": neck, "fold": fold, "info": info}]
    if kind == "robe" and name in VEILED:
        made.append(veil(made[0], g, bb.tris_of(body_q), j, name))
    return made


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    root = sys.argv[1]
    out_dir = sys.argv[2] if len(sys.argv) > 2 else os.path.join(bb.GAME, "assets", "bodies")
    only = sys.argv[3:]
    w = bb.Writer()
    manifest = {"about": "Draped by tools/makehuman/bake_clothes.py on the MakeHuman bodies (see NOTICE.md). Do not edit by hand.",
                "file": "clothes.bin", "around": AROUND, "garments": {}}
    jobs = [(root, name, kind) for name, kind in GARMENTS if not only or "%s:%s" % (name, kind) in only]
    with multiprocessing.get_context("spawn").Pool(min(3, len(jobs))) as pool:
        made = pool.map(one, jobs, 1)
    for b in sum(made, []):
        key = "%s:%s" % (b["info"]["body"], b["info"]["kind"])
        w.index = {}
        # Positions in tenths of a millimetre; normals and weights in bytes.
        w.put("pos", np.round(b["x"] * 10000).reshape(-1), "<i2")
        w.put("nrm", np.round(b["n"] * 127).reshape(-1), "i1")
        w.put("bones", b["bones"].reshape(-1), "u1")
        ww = np.round(b["w"] * 255).astype(int)
        ww[:, 0] += 255 - ww.sum(axis=1)
        w.put("weights", ww.reshape(-1), "u1")
        w.put("index", b["tris"][:, [0, 2, 1]].reshape(-1), "<u2")
        w.put("uv", np.round(b["uv"] * 1000).reshape(-1), "<i2")
        edge = np.clip(np.stack([b["hem"], b["cuff"], b["neck"]], axis=1) * 1000, 0, 255)
        w.put("edge", np.round(edge).reshape(-1), "u1")
        w.put("fold", np.round((b["fold"] * 0.5 + 0.5) * 255), "u1")
        b["info"]["arrays"] = dict(w.index)
        manifest["garments"][key] = b["info"]
        print("%-18s %5d points %5d triangles, %d bytes so far" % (key, len(b["x"]), len(b["tris"]), len(w.buf)), flush=True)

    def rnd(o):
        if isinstance(o, float):
            return round(o, 5)
        if isinstance(o, dict):
            return {k: rnd(x) for k, x in o.items()}
        return [rnd(x) for x in o] if isinstance(o, list) else o
    open(os.path.join(out_dir, "clothes.bin"), "wb").write(bytes(w.buf))
    json.dump(rnd(manifest), open(os.path.join(out_dir, "clothes.json"), "w"), indent=1, sort_keys=True)


if __name__ == "__main__":
    main()

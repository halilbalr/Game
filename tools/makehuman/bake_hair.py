#!/usr/bin/env python3
"""Grows the hair and beards of the bodies in assets/bodies/ (see
bake_bodies.py), lock by lock, and paints the strands they are drawn with.

    <python with numpy, scipy, pillow> -I tools/makehuman/bake_hair.py [out dir] [style ...]

Writes, to assets/bodies/hair/:
    hair.bin, hair.json  the styles: each a mesh of ribbons, a lock a ribbon.
    strands.png          the strands on them: eight strips, from the densest
                         lock to single hairs. Red how light a strand is, green
                         how near the top of the lock it lies, blue a number of
                         its own, alpha where there is hair.

Nothing here is modelled by hand or taken from anywhere: a lock starts at a
root on the scalp and goes, step by step, the way the style combs it, falls
as its weight tells it, stays outside the skull, the ears, the neck and the
shoulders, and is waved and curled at last. A style is grown once, on the mean
of the heads that wear it; HairGroom (src/actors/hair_groom.gd) moves each
point with the point of the head nearest to it, so that it fits every one.

The space is the head joint's: metres, +y up, -z the way the face looks.
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
BODIES = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "bodies"))
TAG_SKIN = 0

MEN = ["man_a", "man_b", "man_c", "man_d"]
WOMEN = ["woman_a", "woman_b"]


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def step01(a, b, x):
    k = np.clip((x - a) / (b - a), 0.0, 1.0)
    return k * k * (3.0 - 2.0 * k)


def mix(a, b, k):
    return a + (b - a) * k


# --- the head it grows on ------------------------------------------------------------------


class Head:
    """The mean head of some bodies, with their neck and shoulders: where
    hair grows on it, and how far a point is from its surface."""

    def __init__(self, bodies):
        m = json.load(open(os.path.join(BODIES, "bodies.json")))
        topo = open(os.path.join(BODIES, "topology.bin"), "rb").read()
        t = m["topology"]["arrays"]

        def arr(b, table, name, kind):
            return np.frombuffer(b, kind, table[name][1], table[name][0])

        heads, trunks = [], []
        for n in bodies:
            b = m["bodies"][n]
            raw = open(os.path.join(BODIES, b["file"]), "rb").read()
            heads.append(arr(raw, b["arrays"], "head_pos", "<f4").reshape(-1, 3))
            trunks.append(arr(raw, b["arrays"], "body_pos", "<f4").reshape(-1, 3) - np.array(b["joints"]["head"]))
        self.pos = np.mean(heads, axis=0)
        trunk = np.mean(trunks, axis=0)
        tag = arr(topo, t, "head_tag", "u1")
        idx = arr(topo, t, "head_index", "<i4").reshape(-1, 3)
        idx = idx[(tag[idx] == TAG_SKIN).all(1)]
        self.scalp = arr(topo, t, "head_scalp", "u1") / 255.0
        self.beard = arr(topo, t, "head_beard", "u1") / 255.0
        info = m["bodies"][bodies[0]]["head"]
        heads_info = [m["bodies"][n]["head"] for n in bodies]
        self.scale = np.mean([h["scale"] for h in heads_info], axis=0)
        self.offset = np.mean([h["offset"] for h in heads_info], axis=0)
        self.mouth = np.mean([h["mouth"] for h in heads_info], axis=0)
        self.eyes = np.mean([h["eyes_mid"] for h in heads_info], axis=0)
        self.idx = idx
        bidx = arr(topo, t, "body_index", "<i4").reshape(-1, 3)
        c = trunk[bidx].mean(1)
        bidx = bidx[(c[:, 1] > -0.5) & (np.abs(c[:, 0]) < 0.24)]
        rng = np.random.default_rng(5)
        ps, ns = [], []
        for v, tri, each in ((self.pos, idx, 1.6e-6), (trunk, bidx, 6e-6)):
            a, b, c = v[tri[:, 0]], v[tri[:, 1]], v[tri[:, 2]]
            cr = np.cross(b - a, c - a)
            area = np.linalg.norm(cr, axis=1) * 0.5
            fn = cr / np.maximum(area[:, None] * 2.0, 1e-12)
            # Smooth over the points of the mesh.
            vn = np.zeros_like(v)
            for k in range(3):
                np.add.at(vn, tri[:, k], cr)
            vn = unit(vn)
            many = np.maximum(1, np.round(area / each)).astype(int)
            of = np.repeat(np.arange(len(tri)), many)
            r = np.sqrt(rng.random(len(of)))
            s = rng.random(len(of))
            w = np.stack([1 - r, r * (1 - s), r * s], 1)
            ps.append((v[tri[of]] * w[..., None]).sum(1))
            ns.append(unit((vn[tri[of]] * w[..., None]).sum(1)))
            if v is self.pos:
                self.skin_of, self.skin_w = tri[of], w
                self.skin_n = len(of)
        self.p = np.concatenate(ps)
        n = np.concatenate(ns)
        # The way out: which way the triangles are wound is seen from the crown.
        top = np.argmax(self.p[:self.skin_n, 1])
        if n[top, 1] < 0:
            n = -n
        self.n = n
        self.tree = cKDTree(self.p)
        self.verts = cKDTree(np.where((tag == TAG_SKIN)[:, None], self.pos, 9.0))
        # The middle of the skull.
        s = self.pos[self.scalp > 0.6]
        self.c = np.array([0.0, s[:, 1].max() - 0.085, (s[:, 2].min() + s[:, 2].max()) * 0.5])

    def out(self, q, pad=0.0):
        """How far each point of [q] lies outside the surface (metres), and
        the way out there; [pad] more over the shoulders, for clothes."""
        shape = q.shape[:-1]
        q = q.reshape(-1, 3)
        d, i = self.tree.query(q, k=12)
        w = 1.0 / (d + 0.002) ** 2
        w /= w.sum(1, keepdims=True)
        n = unit((self.n[i] * w[..., None]).sum(1))
        at = (self.p[i] * w[..., None]).sum(1)
        far = ((q - at) * n).sum(1)
        far -= pad * step01(-0.045, -0.075, q[:, 1])
        return far.reshape(shape), n.reshape(shape + (3,))

    def sculpt_y(self, y):
        """A height in the space helmets and bands are sculpted in."""
        return y * self.scale[1] + self.offset[1]

    def roots(self, amount, spacing, rng, least=0.35, only=None):
        """Points on the skin where [amount] (a value a vertex) says that hair
        grows, no two nearer than [spacing]; and how thick it is there."""
        a = (amount[self.skin_of] * self.skin_w).sum(1)
        p = self.p[:self.skin_n]
        ok = a > least
        if only is not None:
            ok &= only(p)
        at = np.flatnonzero(ok)
        rng.shuffle(at)
        tree = cKDTree(p[at])
        taken = np.zeros(len(at), bool)
        keep = []
        for k in range(len(at)):
            if taken[k]:
                continue
            keep.append(k)
            taken[tree.query_ball_point(p[at[k]], spacing)] = True
        at = at[keep]
        return p[at].copy(), self.n[at].copy(), a[at]


# --- growing ---------------------------------------------------------------------------------


def grow(head, p0, n0, length, flow, height, n=36, turn=0.35, weight=None, pad=0.0, least=0.0015, first=None):
    """Grows a lock from each root [p0]: [length] metres each, in [n] steps.
    [flow](p, out, s) is the way it is combed at a point, [height](p, s) how far from
    the skin it wants to lie, [weight](s) how much it falls. Points
    (locks, n + 1, 3)."""
    m = len(p0)
    h = (length / n)[:, None]
    p = p0 - n0 * 0.002
    d = unit(flow(p, n0, 0.0) if first is None else first)
    d = unit(d - n0 * (d * n0).sum(1, keepdims=True) + n0 * 0.55)
    pts = [p]
    for i in range(1, n + 1):
        s = i / n
        far, out = head.out(p, pad)
        want = flow(p, out, s)
        near = np.clip(1.0 - far / 0.035, 0.0, 1.0)[:, None]
        want = unit(want - out * (want * out).sum(1, keepdims=True) * near)
        lift = np.clip((height(p, s) - far)[:, None] / np.maximum(h, 1e-5), -0.45, 0.7) * near
        d = unit(d * (1.0 - turn) + (want + out * lift) * turn)
        if weight is not None:
            d = unit(d + np.array([0.0, -1.0, 0.0]) * weight(s) * (1.0 - 0.75 * near))
        p = p + d * h
        far, out = head.out(p, pad)
        p = p + out * np.maximum(least * min(1.0, s * 6.0) - far, 0.0)[:, None]
        pts.append(p)
    return np.stack(pts, 1)


def frames(head, pts, pad=0.0):
    """Along each lock: the way it runs, the way out of the head, and across."""
    t = unit(np.gradient(pts, axis=1))
    _, out = head.out(pts, pad)
    # Out in the air the way out is that from the middle of the skull.
    b = unit(np.cross(t, out))
    for _ in range(3):
        b[:, 1:-1] = unit(b[:, :-2] + b[:, 1:-1] * 2.0 + b[:, 2:])
    # (Never a sudden turn half round.)
    for i in range(1, b.shape[1]):
        flip = (b[:, i] * b[:, i - 1]).sum(1) < 0
        b[flip, i] *= -1
    return t, unit(np.cross(b, t)), b


def noise(p, f, seed):
    """A smooth field over space, about -1 to 1: neighbouring locks go together."""
    r = np.random.default_rng(seed)
    v = np.zeros(p.shape[:-1])
    for k in range(5):
        w = unit(r.normal(size=3)) * f * (0.6 + 0.8 * r.random())
        v += np.sin(p @ w * 2 * np.pi + r.random() * 6.28)
    return v / 2.6


class Groom:
    """The ribbons of one style."""

    def __init__(self, head):
        self.head = head
        self.v, self.n, self.t, self.uv, self.col, self.idx = [], [], [], [], [], []
        self.root = []
        self.count = 0

    def add(self, pts, width, segs, strip, rng, bulge=0.14, twist=None, taper=0.5, light=1.0, free=None, pad=0.0,
            tone=None, across=2, begin=0.0, end=1.0):
        """A ribbon along each lock [pts] (locks, steps, 3): [segs] long,
        [across] wide, [width] metres (a value a lock), drawn with strip
        [strip] of the strands (a value a lock)."""
        m, n = pts.shape[:2]
        # Evenly by length, a little closer at the root.
        seg = np.linalg.norm(np.diff(pts, axis=1), axis=2)
        run = np.concatenate([np.zeros((m, 1)), np.cumsum(seg, 1)], 1)
        run /= np.maximum(run[:, -1:], 1e-9)
        s = np.linspace(0.0, 1.0, segs + 1) ** 1.1
        at = np.zeros((m, segs + 1, 3))
        for k in range(m):
            for c in range(3):
                at[k, :, c] = np.interp(s, run[k], pts[k, :, c])
        t, o, b = frames(self.head, at, pad)
        if twist is not None:
            a = twist(s)[..., None] if callable(twist) else np.asarray(twist)[..., None]
            b, o = b * np.cos(a) + o * np.sin(a), o * np.cos(a) - b * np.sin(a)
        w = np.asarray(width)[:, None] * mix(0.72, 1.0, step01(0.0, 0.25, s))[None] * mix(1.0, taper, step01(0.55, 1.0, s))[None]
        _, away = self.head.out(at)
        tone = rng.random(m) if tone is None else tone
        free = np.zeros((m, segs + 1)) if free is None else free(at, s)
        flip = rng.random(m) < 0.5
        for j in range(across + 1):
            x = j / across * 2.0 - 1.0
            q = at + b * (x * w * 0.5)[..., None] + o * ((1.0 - x * x) * w * bulge)[..., None]
            # It is lit as the round of the whole head of hair, and a little
            # as itself.
            nn = unit(away * 0.75 + o * 0.35 + b * (x * 0.55))
            self.v.append(q)
            self.n.append(nn)
            self.t.append(t)
            u = (np.asarray(strip)[:, None] + 0.03 + 0.94 * np.where(flip[:, None], 1 - j / across, j / across)) / 8.0
            self.uv.append(np.stack([np.broadcast_to(u, (m, segs + 1)), np.broadcast_to(mix(begin, end, s), (m, segs + 1))], -1))
            self.col.append(np.stack([np.broadcast_to(np.asarray(light) * np.ones((m, 1)), (m, segs + 1)),
                np.broadcast_to(tone[:, None], (m, segs + 1)), np.broadcast_to(s, (m, segs + 1)), free], -1))
        # The points of this lot lie column by column.
        cols = []
        for arr in (self.v, self.n, self.t, self.uv, self.col):
            got = np.stack(arr[-(across + 1):], 2)
            del arr[-(across + 1):]
            arr.append(got.reshape(-1, got.shape[-1]))
        r = np.repeat(at[:, 0], (segs + 1) * (across + 1), axis=0)
        self.root.append(r)
        k = np.arange(m)[:, None, None] * ((segs + 1) * (across + 1))
        i = np.arange(segs)[None, :, None] * (across + 1)
        j = np.arange(across)[None, None, :]
        a = k + i + j
        quad = np.stack([a, a + across + 1, a + 1, a + 1, a + across + 1, a + across + 2], -1)
        self.idx.append(quad.reshape(-1) + self.count)
        self.count += m * (segs + 1) * (across + 1)

    def in_mouth(self, p, bearded):
        """Whether each point [p] of the skin is inside the mouth or throat,
        whose walls are skin to the body's mesh and lie among the points that
        hair is grown from."""
        x, y, z = (p - [0.0, self.head.mouth[1], self.head.mouth[2]]).T
        if bearded:
            return (np.abs(x) < 0.028) & (y > -0.02) & (y < 0.025) & (z > 0.015) & (z < 0.1)
        return (np.abs(x) < 0.045) & (y > -0.06) & (y < 0.035) & (z > 0.012) & (z < 0.115)

    def done(self, bearded=False):
        root = np.concatenate(self.root)
        # (Taken away when all is grown: the rest stays as it was.)
        keep = ~self.in_mouth(root, bearded)
        root = root[keep]
        v = np.concatenate(self.v)[keep]
        n = np.concatenate(self.n)[keep]
        col = np.concatenate(self.col)[keep]
        idx = np.concatenate(self.idx).reshape(-1, 3)
        idx = (np.cumsum(keep) - 1)[idx[keep[idx].all(1)]].reshape(-1)
        # How much of the sky each point sees: the hair that lies outside it.
        tree = cKDTree(v)
        d, i = tree.query(v, k=60, distance_upper_bound=0.02)
        ok = np.isfinite(d)
        nb = v[np.where(ok, i, 0)] - v[:, None]
        over = np.where(ok, np.clip(((nb * n[:, None]).sum(2) - 0.0015) / 0.006, 0.0, 1.0), 0.0)
        shut = np.clip(over.sum(1) / 16.0, 0.0, 1.0)
        col[:, 0] *= mix(1.0, 0.25, shut) * mix(0.8 if bearded else 0.6, 1.0, step01(0.0, 0.3, col[:, 2]))
        bind = self.head.verts.query(root if bearded else v)[1]
        return {"pos": v, "nrm": n, "tan": np.concatenate(self.t)[keep], "uv": np.concatenate(self.uv)[keep], "col": col,
                "bind": bind, "index": idx}


def waved(head, pts, length, size, wave, curl=0.0, phase=None, start=0.12, pad=0.0, least=0.0015, tight=None):
    """Waves the locks [pts]: [size] metres to the side, one wave every [wave]
    metres; [curl] 0 lies flat on the head, 1 is a corkscrew."""
    m, n = pts.shape[:2]
    t, o, b = frames(head, pts, pad)
    s = np.linspace(0.0, 1.0, n)[None]
    k = step01(0.0, start, s) * (np.ones_like(s) if tight is None else tight(s))
    run = s * np.asarray(length)[:, None]
    a = run / np.asarray(wave).reshape(-1, 1) * 2 * np.pi + (0.0 if phase is None else phase[:, None])
    size = np.asarray(size).reshape(-1, 1)
    q = pts + b * (np.sin(a) * size * k)[..., None] + o * ((np.cos(a) + 1.0) * 0.5 * size * k * (0.35 + 0.9 * curl))[..., None]
    far, out = head.out(q, pad)
    return q + out * np.maximum(least * np.minimum(1.0, s * 6.0) - far, 0.0)[..., None], a


def pressed(head, pts, low, high, most=0.0034, fade=0.009):
    """Lays the locks [pts] flat on the head, no more than [most] metres off
    it, where a band goes round between the heights [low] and [high]."""
    far, out = head.out(pts)
    under = step01(fade, 0.002, np.maximum(low - pts[..., 1], pts[..., 1] - high))
    return pts - out * (np.maximum(far - most, 0.0) * under)[..., None]


# --- the styles ------------------------------------------------------------------------------


def over_top(head, p):
    """The way back over the skull, from the brow to the nape."""
    r = p - head.c
    t = np.stack([np.zeros(len(p)), -r[:, 2], r[:, 1]], 1)
    return unit(t + 1e-6)


def curls(head, rng):
    """Short and curly, as on the kouroi and the riders of the Parthenon:
    locks from the crown, each ending in a curl; over the brow they fall
    forward."""
    g = Groom(head)
    crown = head.c + np.array([0.006, 0.075, 0.045])

    def flow(p, out, s):
        away = p - crown
        spin = np.cross(out, unit(away)) * 0.45
        return unit(unit(away) + spin + np.array([0.0, -0.25, 0.0]))

    for layer, (gap, long, high, wide, many, strips) in enumerate((
            (0.0095, 0.044, 0.004, 0.0125, 5, [0, 1]), (0.0085, 0.056, 0.009, 0.0095, 7, [1, 2]), (0.0090, 0.060, 0.0145, 0.0085, 8, [2, 3, 6]))):
        p, n, a = head.roots(head.scalp, gap, rng, 0.45 if layer else 0.3)
        # Shorter at the edges, down the nape and about the ears.
        low = step01(0.03, 0.10, p[:, 1])
        length = long * mix(0.5, 1.0, low) * mix(0.75, 1.2, rng.random(len(p))) * mix(0.6, 1.0, step01(0.3, 0.9, a))
        rise = high * mix(0.35, 1.0, low) * mix(0.55, 1.0, step01(0.35, 0.95, a)) * rng.uniform(0.75, 1.2, len(p))
        pts = grow(head, p, n, length, flow, lambda q, s: rise * np.sin(np.pi * min(0.5, s * 0.9)), n=26, turn=0.4)
        phase = noise(p, 14.0, 3) * 3.0 + rng.normal(size=len(p)) * 0.9
        pts, ang = waved(head, pts, length, rng.uniform(0.004, 0.0075, len(p)) * (0.6 + 0.25 * layer), rng.uniform(0.022, 0.034, len(p)),
            0.8, phase, 0.3)
        g.add(pts, wide * rng.uniform(0.75, 1.3, len(p)), many, rng.choice(strips, len(p)), rng, 0.2,
            lambda s, r=rng.normal(size=(len(p), 1)): r * 0.6 * s[None], taper=0.4, light=[0.55, 0.8, 1.0][layer], across=1 if layer == 0 else 2)
    # Single curls that stand off.
    p, n, a = head.roots(head.scalp, 0.024, rng, 0.25)
    length = rng.uniform(0.03, 0.055, len(p))
    pts = grow(head, p, n, length, flow, lambda q, s: 0.016 * s + 0.004, n=22, turn=0.35)
    pts, _ = waved(head, pts, length, rng.uniform(0.003, 0.007, len(p)), rng.uniform(0.02, 0.03, len(p)), 0.9, rng.random(len(p)) * 6.28, 0.3)
    g.add(pts, rng.uniform(0.008, 0.013, len(p)), 5, rng.choice([5, 7], len(p)), rng)
    return g.done()


def bare_crown(p):
    """Where a bald man's head is bare (1): brow, temples and crown, down to
    the wreath of hair that is left above his ears. (HairGroom and
    skin.gdshader have the same bounds: keep them so.)"""
    crown = step01(0.075, 0.045, p[:, 2]) * step01(0.150, 0.170, p[:, 1])
    temple = step01(-0.040, -0.062, p[:, 2]) * step01(0.112, 0.130, p[:, 1])
    return np.maximum(crown, temple)


def swept(head, rng, under=None, length=0.24, thin=0.0, wave=0.052, size=0.0055, front=1.0, bald=False):
    """The long-haired Achaeans: combed back from the brow, over the ears and
    down to the shoulders, in waves. [under] a height: only what comes out
    below a helmet's rim there; [thin] an old man's, gone back a
    little at the temples; [bald] only the wreath of it left."""
    g = Groom(head)
    # Where a band goes round it (see FigureMesh._hair_band): a cord at the
    # hairline, or a king's diadem on a bare brow.
    band = (head.sculpt_y(0.174), head.sculpt_y(0.200)) if thin else (head.sculpt_y(0.196), head.sculpt_y(0.208))

    def flow(p, out, s):
        side = step01(0.035, 0.068, np.abs(p[:, 0]))[:, None]
        back = step01(0.0, 0.045, p[:, 2])[:, None]
        way = mix(over_top(head, p), np.array([0.0, -0.62, 0.8]), side)
        way = mix(way, np.array([0.0, -1.0, 0.12]), np.maximum(back, step01(0.4, 0.0, p[:, 1:2] / 0.1) * 0.8))
        # Over to one side, as it was thrown back by hand; never a parting.
        lean = 0.32 + 0.5 * noise(p, 7.0, 77)
        way = way + np.stack([lean * (1 - side[:, 0]) * (1 - back[:, 0]), np.zeros(len(p)), np.zeros(len(p))], 1)
        return unit(way)

    amount = head.scalp
    if thin:
        x, z = np.abs(head.pos[:, 0]), head.pos[:, 2]
        amount = amount * (1.0 - thin * step01(-0.05, -0.075, z) * step01(0.022, 0.04, x))
    if bald:
        amount = amount * (1.0 - bare_crown(head.pos))
    layers = ((0.0125, 0.8, 0.003, 0.0165, 10, [0, 1]), (0.0125, 0.95, 0.007, 0.0155, 11, [0, 1, 2]), (0.0145, 1.0, 0.0115, 0.0145, 12, [1, 2, 3]),
        (0.026, 1.0, 0.016, 0.014, 12, [4, 5]))
    for layer, (gap, long, high, wide, many, strips) in enumerate(layers):
        only = None if under is None else (lambda p: p[:, 1] < under + 0.012)
        rng.random()  # (Used no more, but drawn, or every head of long hair would be another.)
        p, n, a = head.roots(amount, gap * (1.0 + 0.12 * thin), rng, 0.4 if layer else 0.3, only)
        # From its root it goes the way round the head to where it falls: the
        # longer that way is, the longer the lock.
        q = unit(p - head.c)
        way = 0.085 * np.arccos(np.clip(q @ unit(np.array([0.0, -0.45, 0.9])), -1, 1))
        lng = (way + length * mix(0.42, 0.7, step01(0.02, 0.05, p[:, 2]))) * long * rng.uniform(0.84, 1.08, len(p))
        if layer == 3:
            lng *= rng.uniform(0.55, 1.0, len(p))
        rise = high * mix(0.45, 1.0, step01(0.3, 0.95, a)) * (0.7 if under is not None else 1.0)

        brow = step01(-0.055, -0.095, p[:, 2]) * step01(0.05, 0.03, np.abs(p[:, 0])) * (under is None) * (1.0 - thin)

        def height(q, s, rise=rise, brow=brow):
            h = rise * (0.35 + 0.65 * step01(0.0, 0.25, s))
            # Off the brow it stands up before it lies down.
            h = h + front * 0.006 * np.exp(-((s - 0.16) / 0.10) ** 2) * brow
            return h if under is None else np.minimum(h, 0.006 + 0.012 * step01(under, under - 0.05, q[:, 1]))

        pts = grow(head, p, n, lng, flow, height, n=44, turn=0.3, weight=lambda s: 0.55 * s, pad=0.012)
        phase = noise(p, 9.0, 8) * 2.6 + rng.normal(size=len(p)) * 0.45 + p[:, 1] * 30.0
        pts, _ = waved(head, pts, lng, rng.uniform(0.75, 1.3, len(p)) * size, rng.uniform(0.9, 1.15, len(p)) * wave, 0.35, phase, 0.3, 0.012,
            tight=lambda s: 0.45 + 0.75 * s)
        if under is None:
            pts = pressed(head, pts, *band)
        g.add(pts, wide * rng.uniform(0.8, 1.25, len(p)), many, rng.choice(strips, len(p)), rng, 0.16,
            lambda s, r=rng.normal(size=(len(p), 1)): r * 0.5 * s[None], taper=0.6, light=[0.5, 0.75, 1.0, 1.0][layer], pad=0.012,
            free=falls, across=1 if layer in (0, 3) else 2)
    if under is None:
        # Down along the hairline, and a lock or two that has come loose.
        p, n, a = head.roots(amount, 0.0062, rng, 0.05, lambda q: (q[:, 2] < 0.0) | bald)
        few = a < 0.45
        p, n, a = p[few], n[few], a[few]
        lng = rng.uniform(0.016, 0.050, len(p))
        stray = rng.normal(size=(len(p), 3)) * 0.35
        pts = grow(head, p, n, lng, lambda q, out, s: unit(flow(q, out, s) + stray * (1 - s)), lambda q, s: 0.002 + 0.006 * s, n=16, turn=0.35)
        g.add(pts, rng.uniform(0.004, 0.009, len(p)), 4, rng.choice([4, 5, 5], len(p)), rng, 0.1, light=0.62, taper=0.5, across=1)
        if not thin:
            p, n, a = head.roots(head.scalp, 0.012, rng, 0.35, lambda q: (q[:, 2] < -0.045) & (np.abs(np.abs(q[:, 0]) - 0.052) < 0.014))
            lng = rng.uniform(0.07, 0.13, len(p))
            pts = grow(head, p, n, lng, lambda q, out, s: unit(np.stack([np.sign(q[:, 0]) * 0.5, -np.ones(len(q)), 0.35 * np.ones(len(q))], 1)),
                lambda q, s: 0.010 * step01(0, 0.4, s), n=26, turn=0.2, weight=lambda s: 0.6 * s)
            pts, _ = waved(head, pts, lng, 0.006, 0.045, 0.5, rng.random(len(p)) * 6.28, 0.3)
            pts = pressed(head, pts, *band)
            g.add(pts, rng.uniform(0.005, 0.009, len(p)), 9, rng.choice([5, 3, 4], len(p)), rng, 0.15, light=1.0, taper=0.35)
    return g.done()


def falls(at, s):
    """How free of the head hair is, 0 to 1: that which hangs below the skull
    goes with the shoulders it lies on."""
    return step01(0.045, -0.10, at[..., 1])


def parted(head, rng, knot=True, length=0.40, veiled=False):
    """A woman's: parted in the middle, in waves over the temples, and either
    drawn to a knot at the nape or falling loose behind the shoulders."""
    g = Groom(head)
    at = np.array([0.0, 0.066, 0.092]) + np.array([0.0, 0.0, 0.0])

    def flow(p, out, s):
        x = np.abs(p[:, 0])
        sx = np.where(p[:, 0] >= 0, 1.0, -1.0)
        top = step01(0.05, 0.015, x) * step01(0.135, 0.16, p[:, 1])
        side = np.stack([sx * 0.95, -0.35 * np.ones(len(p)), 0.5 * np.ones(len(p))], 1)
        temple = np.stack([sx * 0.1, -0.42 * np.ones(len(p)), 0.95 * np.ones(len(p))], 1)
        way = mix(temple, side, top[:, None])
        if knot:
            to = unit(at - p)
            near = step01(-0.03, 0.05, p[:, 2])[:, None]
            way = mix(way, to, np.maximum(near, 0.25 * s))
        else:
            back = np.maximum(step01(0.0, 0.055, p[:, 2]), step01(0.08, 0.02, p[:, 1]))[:, None]
            way = mix(way, np.array([0.0, -1.0, 0.10]), back)
        return unit(way)

    layers = ((0.0115, 0.0032, 0.016, 9, [0, 1]), (0.0115, 0.0075, 0.0155, 10, [0, 1]), (0.0135, 0.0125, 0.0145, 11, [0, 1, 2]), (0.028, 0.0165, 0.012, 10, [4, 5]))
    for layer, (gap, high, wide, many, strips) in enumerate(layers):
        only = (lambda p: p[:, 2] < 0.0) if veiled else None
        p, n, a = head.roots(head.scalp, gap, rng, 0.4 if layer else 0.28, only)
        if layer < 2:
            # A row close on each side of the parting, so that it is a line.
            row = head.roots(head.scalp, 0.0048, rng, 0.3, lambda q: (np.abs(np.abs(q[:, 0]) - 0.0022) < 0.0016) & (q[:, 2] < 0.03) & (q[:, 1] > head.c[1]))
            p, n, a = (np.concatenate(z) for z in zip((p, n, a), row))
        q = unit(p - head.c)
        if knot:
            lng = np.linalg.norm(p - at, axis=1) * 1.16 + 0.012
            if veiled:
                lng = np.minimum(lng, 0.11)
            if layer == 3:
                lng *= rng.uniform(0.35, 0.8, len(p))
        else:
            lng = 0.09 * np.arccos(np.clip(q @ unit(np.array([0.0, -0.45, 0.9])), -1, 1)) + length * rng.uniform(0.78, 1.05, len(p)) * (0.8 + 0.07 * layer)
        rise = high * mix(0.4, 1.0, step01(0.3, 0.95, a)) * (0.6 if veiled else 1.0)

        def height(q, s, rise=rise):
            h = rise * (0.4 + 0.6 * step01(0.0, 0.2, s))
            # The parting lies open to the skin.
            h = h * mix(0.45, 1.0, step01(0.0, 0.014, np.abs(q[:, 0])))
            return h * (mix(1.0, 0.55, step01(0.6, 1.0, s)) if knot else 1.0)

        pts = grow(head, p, n, lng, flow, height, n=44, turn=0.33, weight=(lambda s: 0.0) if knot else (lambda s: 0.55 * s), pad=0.012)
        phase = noise(p, 6.0, 21) * 1.8 + rng.normal(size=len(p)) * 0.35 + np.abs(p[:, 0]) * 35.0
        size = (0.0042 if knot else 0.0075) * rng.uniform(0.75, 1.25, len(p))
        pts, _ = waved(head, pts, lng, size, (0.036 if knot else 0.062) * rng.uniform(0.92, 1.1, len(p)), 0.4, phase, 0.25, 0.012,
            tight=(lambda s: 1.0 - 0.7 * step01(0.6, 1.0, s)) if knot else (lambda s: 0.5 + 0.8 * s))
        g.add(pts, wide * rng.uniform(0.85, 1.2, len(p)), many, rng.choice(strips, len(p)), rng, 0.16,
            lambda s, r=rng.normal(size=(len(p), 1)): r * 0.35 * s[None], taper=0.7 if knot else 0.55, light=[0.5, 0.78, 1.0, 1.0][layer],
            pad=0.012, free=None if knot else falls, across=1 if layer in (0, 3) else 2)
    if knot and not veiled:
        wound(g, at, rng)
    return g.done()


def wound(g, at, rng, r=(0.033, 0.029, 0.027)):
    """The knot itself, at [at]: locks wound round and round a ball."""
    r = np.array(r)
    for layer, (many, grown, wide) in enumerate(((16, 0.80, 0.017), (22, 0.92, 0.016), (22, 1.0, 0.014))):
        s = np.linspace(0.0, 1.0, 26)[None]
        # Each goes from the edge by the head round to the middle behind.
        a0 = (np.arange(many) / many * 2 * np.pi + rng.normal(size=many) * 0.12)[:, None]
        a = a0 + s * (3.4 + rng.random((many, 1)) * 0.8)
        lean = mix(1.75, 0.12, s ** 0.85) + rng.normal(size=(many, 1)) * 0.05
        q = np.stack([np.sin(lean) * np.cos(a), np.sin(lean) * np.sin(a), np.cos(lean)], -1)
        swell = grown * (1.0 + 0.035 * np.sin(a * 3.0 + lean * 7.0))[..., None]
        pts = at + np.array([0.0, 0.0, 0.017]) + q * r * swell
        g.add(pts, wide * rng.uniform(0.85, 1.2, many), 12, rng.choice([0, 1, 2] if layer < 2 else [1, 2, 3], many), rng, 0.2, taper=0.6,
            light=[0.45, 0.8, 1.0][layer])


def bearded(head, rng, long=0.03, full=1.0, gap=0.0085, wave=0.022, size=0.0036, old=False):
    """A beard and its moustache: curling locks, longest at the chin; short on
    the cheeks, where it thins into the skin."""
    g = Groom(head)
    mouth = head.mouth

    def lip(p):
        return (p[:, 1] > mouth[1] + 0.001) & (np.abs(p[:, 0]) < 0.036) & (p[:, 2] < mouth[2] + 0.036)

    def flow(p, out, s):
        x = np.clip(np.abs(p[:, 0]) / 0.05, 0, 1)
        sx = np.sign(p[:, 0])
        front = step01(0.03, -0.02, p[:, 2] - mouth[2] - 0.035)
        return unit(np.stack([sx * 0.10 * (1 - x) - sx * 0.12 * x, -np.ones(len(p)), -0.40 * (1 - x) * front - 0.18], 1))

    for layer, (dense, high, wide, many, strips) in enumerate(((0.95, 0.0016, 0.0072, 3, [1, 2]), (0.70, 0.0040, 0.0036, 5, [2, 4, 6]), (0.72, 0.0070, 0.0029, 5, [4, 4, 5, 6]))):
        p, n, a = head.roots(head.beard, gap * dense, rng, [0.2, 0.32, 0.5][layer], lambda q: ~lip(q))
        # Longest on the chin and along the jaw.
        chin = step01(mouth[1] + 0.012, mouth[1] - 0.028, p[:, 1]) * step01(0.062, 0.02, np.abs(p[:, 0])) * step01(-0.035, -0.085, p[:, 2])
        jaw = step01(mouth[1] + 0.02, mouth[1] - 0.03, p[:, 1])
        lng = mix(0.016, long * 0.8, jaw) + long * 0.55 * chin
        lng *= rng.uniform(0.75, 1.3, len(p)) * mix(0.42, 1.0, step01(0.2, 0.85, a)) * (0.85 + 0.16 * layer)
        rise = high * full * mix(0.2, 1.0, step01(0.3, 0.95, a)) * mix(0.6, 1.25, chin) * rng.uniform(0.7, 1.3, len(p))
        # Each a little its own way: a beard is never combed.
        stray = rng.normal(size=(len(p), 3)) * 0.24
        pts = grow(head, p, n, lng, lambda q, out, s: unit(flow(q, out, s) + stray), lambda q, s: rise * (0.4 + 0.6 * s), n=22, turn=0.35,
            weight=lambda s: 0.3 * s)
        phase = noise(p, 22.0, 31) * 2.8 + rng.normal(size=len(p)) * 1.1
        pts, _ = waved(head, pts, lng, size * rng.uniform(0.6, 1.4, len(p)) * step01(0.006, 0.026, lng), wave * rng.uniform(0.8, 1.25, len(p)), 0.7, phase, 0.3)
        g.add(pts, wide * rng.uniform(0.7, 1.35, len(p)) * mix(0.8, 1.0, jaw) * mix(0.5, 1.0, step01(0.25, 0.75, a)), many, rng.choice(strips, len(p)), rng, 0.18,
            lambda s, r=rng.normal(size=(len(p), 1)): r * 0.5 * s[None], light=[0.65, 0.88, 1.0][layer], taper=0.35, across=1,
            tone=np.clip(rng.normal(0.5, 0.2, len(p)), 0, 1))

    # The moustache: from under the nose out and down past the corners.
    def out_flow(p, out, s):
        sx = np.where(p[:, 0] >= 0, 1.0, -1.0)
        past = step01(0.014, 0.027, np.abs(p[:, 0]))
        return unit(np.stack([sx * mix(1.0, 0.35, past), -mix(0.42, 1.25, past), mix(0.05, 0.12, past)], 1))

    for layer, (dense, high, wide, strips) in enumerate(((0.0046, 0.0014, 0.0055, [1, 2]), (0.0036, 0.0030, 0.0030, [2, 4]), (0.0040, 0.0044, 0.0024, [4, 5, 6]))):
        p, n, a = head.roots(head.beard, dense, rng, 0.3, lip)
        lng = mix(0.016, 0.012, step01(0.0, 0.03, np.abs(p[:, 0]))) + (0.012 if old else 0.005) + 0.004 * full
        lng = lng * rng.uniform(0.8, 1.15, len(p))
        pts = grow(head, p, n, lng, out_flow, lambda q, s: high * full * (0.6 + 0.4 * s), n=14, turn=0.4)
        pts, _ = waved(head, pts, lng, 0.0014 * rng.uniform(0.5, 1.5, len(p)), 0.02 * rng.uniform(0.8, 1.2, len(p)), 0.5, rng.random(len(p)) * 6.28, 0.4)
        g.add(pts, wide * rng.uniform(0.75, 1.3, len(p)), 5, rng.choice(strips, len(p)), rng, 0.14, light=[0.7, 0.9, 1.0][layer], taper=0.4, across=1)
    return g.done(True)


def styles():
    """Style -> (the bodies it is grown on, how)."""
    return {
        "curls": (MEN, lambda h, r: curls(h, r)),
        "long": (MEN, lambda h, r: swept(h, r)),
        "nape": (MEN, lambda h, r: swept(h, r, under=h.sculpt_y(0.10), length=0.17)),
        "old": (["old_man"], lambda h, r: swept(h, r, length=0.15, thin=1.0, wave=0.04, size=0.005)),
        "bald": (["old_man"], lambda h, r: swept(h, r, length=0.13, thin=0.5, wave=0.04, size=0.005, bald=True)),
        "knot": (WOMEN, lambda h, r: parted(h, r)),
        "loose": (WOMEN, lambda h, r: parted(h, r, knot=False)),
        "veiled": (WOMEN, lambda h, r: parted(h, r, veiled=True)),
        "old_knot": (["old_woman"], lambda h, r: parted(h, r)),
        "old_veiled": (["old_woman"], lambda h, r: parted(h, r, veiled=True)),
        "beard_full": (MEN, lambda h, r: bearded(h, r, 0.036)),
        "beard_short": (MEN, lambda h, r: bearded(h, r, 0.017, 0.75, 0.0075, 0.018, 0.0026)),
        "beard_old": (["old_man"], lambda h, r: bearded(h, r, 0.078, 1.15, 0.0088, 0.034, 0.0052, True)),
    }


# --- the strands -----------------------------------------------------------------------------

# For each strip of the picture: how many strands, how far they draw together
# toward the tip, into how many points, how much each wanders, how even their
# ends are.
STRIPS = [(150, 0.35, 4, 0.35, 0.86), (120, 0.55, 3, 0.5, 0.74), (92, 0.78, 2, 0.7, 0.62), (66, 0.85, 1, 0.9, 0.56), (46, 0.55, 3, 1.1, 0.5),
          (24, 0.35, 3, 1.5, 0.45), (72, 0.88, 1, 1.7, 0.6), (9, 0.20, 2, 2.2, 0.45)]
STRAND_W, STRAND_L = 128, 768


def strands(rng):
    """Paints the strips: strand over strand, each its own tone, thinning to a
    tip. Across the picture eight strips, down it from root to tip."""
    over = 2
    w, h = STRAND_W * over, STRAND_L
    out = np.zeros((h, STRAND_W * len(STRIPS), 4))
    y = np.linspace(0.0, 1.0, h)
    px = np.arange(w)[None] + 0.5
    for k, (many, gather, points, wander, even) in enumerate(STRIPS):
        points = (np.arange(points) + 0.5) / points * 1.5 - 0.75
        img = np.zeros((h, w, 4))
        img[..., 0] = 0.45
        for j in range(many):
            deep = j / max(many - 1, 1)
            # Ordered from the bottom of the lock to its top.
            x0 = rng.uniform(-0.93, 0.93)
            if many < 60:
                x0 = rng.uniform(-0.85, 0.85)
            clump = points[np.argmin(np.abs(points - x0))]
            pull = gather * step01(0.25, 1.0, y)
            x = mix(x0, clump, pull)
            f, ph = rng.uniform(0.7, 2.4, 2), rng.random(2) * 6.28
            x = x + 0.035 * wander * (np.sin(y * 6.28 * f[0] + ph[0]) + 0.6 * np.sin(y * 6.28 * f[1] * 2.0 + ph[1])) * step01(0.0, 0.4, y)
            a, b = rng.random() * 0.05, mix(rng.uniform(even - 0.18, 1.0), 1.0, 0.25 * rng.random())
            thick = rng.uniform(1.5, 2.9) * over * 0.5 * mix(1.0, 0.72, deep)
            thick = thick * step01(1.0, 0.72, (y - a) / (b - a)) + 0.25
            cx = (np.clip(x, -0.985, 0.985) * 0.5 + 0.5) * w
            cov = np.clip(thick[:, None] + 0.5 - np.abs(px - cx[:, None]), 0.0, 1.0) * ((y > a) & (y < b))[:, None]
            # Round: lit along its middle.
            rnd = 1.0 - 0.45 * np.clip(np.abs(px - cx[:, None]) / np.maximum(thick[:, None], 0.5), 0, 1) ** 2
            tone = np.clip(rng.normal(0.62, 0.15), 0.25, 1.0) * mix(0.72, 1.06, deep) * rnd
            c = cov[..., None]
            own = rng.random()
            img[..., 0:1] = img[..., 0:1] * (1 - c) + tone[..., None] * c
            img[..., 1:2] = img[..., 1:2] * (1 - c) + (0.25 + 0.75 * deep) * c
            img[..., 2:3] = img[..., 2:3] * (1 - c) + own * c
            img[..., 3:4] = img[..., 3:4] + (1 - img[..., 3:4]) * c
        # Where there is none, the colour of what is beside it (or the picture's
        # smaller sizes would draw a dark edge round every strand).
        a = img[..., 3:4]
        mean = (img[..., :3] * a).sum((0, 1)) / a.sum()
        img[..., :3] = img[..., :3] * a + mean * (1 - a)
        img = img.reshape(h, STRAND_W, over, 4).mean(2)
        out[:, k * STRAND_W:(k + 1) * STRAND_W] = img
    return (out * 255).round().clip(0, 255).astype(np.uint8)


# --- writing ---------------------------------------------------------------------------------


def one(name):
    bodies, make = styles()[name]
    head = Head(bodies)
    return name, make(head, np.random.default_rng(abs(sum(ord(c) * 31 ** i for i, c in enumerate(name))) % 2 ** 31)), head


def main():
    args = [a for a in sys.argv[1:]]
    out_dir = args[0] if args and (os.sep in args[0]) else os.path.join(BODIES, "hair")
    pick = [a for a in args if os.sep not in a]
    os.makedirs(out_dir, exist_ok=True)
    from multiprocessing import Pool
    names = list(styles())
    with Pool(4) as pool:
        made = pool.map(one, names, 1)
    blob = bytearray()
    index = {}
    for name, g, head in made:
        arrays = {}

        def put(key, a, kind):
            while len(blob) % 4:
                blob.append(0)
            raw = np.ascontiguousarray(a).astype(kind).tobytes()
            arrays[key] = [len(blob), a.size]
            blob.extend(raw)

        # A 32nd of a millimetre is as fine as anyone sees; rounder numbers pack smaller.
        put("pos", np.round(g["pos"] * 32768) / 32768, "<f4")
        put("nrm", np.round(g["nrm"] * 127), "i1")
        put("tan", np.round(g["tan"] * 127), "i1")
        put("uv", np.round(g["uv"] * 4096) / 4096, "<f4")
        put("col", np.round(np.clip(g["col"], 0, 1) * 255), "u1")
        put("bind", g["bind"], "<i4")
        put("from", np.round(head.pos[g["bind"]] * 32768) / 32768, "<f4")
        put("index", g["index"], "<i4")
        index[name] = {"bodies": styles()[name][0], "vertices": len(g["pos"]), "arrays": arrays}
        print("%-12s %5d points %5d triangles" % (name, len(g["pos"]), len(g["index"]) // 3))
    open(os.path.join(out_dir, "hair.bin"), "wb").write(bytes(blob))
    json.dump({"about": "Hair and beards, grown by tools/makehuman/bake_hair.py; see that file for the format.", "file": "hair.bin", "styles": index},
              open(os.path.join(out_dir, "hair.json"), "w"), indent=1)
    Image.fromarray(strands(np.random.default_rng(11)), "RGBA").save(os.path.join(out_dir, "strands.png"), optimize=True)
    print("%.1f MB" % (len(blob) / 1e6))


if __name__ == "__main__":
    main()

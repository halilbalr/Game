#!/usr/bin/env python3
"""Shapes the game's horse: assets/animals/horse.bin and horse.json.

    python3 -I tools/animals/bake_horse.py [preview.obj]

The horse is a solid put together of its muscles and bones as rounded cones
and ellipsoids melted into each other (a signed distance field), so shoulder
runs into neck and haunch into flank without a seam; nothing is taken from any
model. The skin of that solid is found on a grid ("surface nets"), thinned to
TRIANGLES by Blender's decimator, and given its normals, the shadow in its own
folds, the way its hair lies and its weights to the joints of
src/world/team_horse.gd straight from the solid.

Metres; x to its right, y up, and f forward (the game's -z). A small thickset
horse of the Bronze Age, 1.36 m at the withers. The same script gives the same
horse. Needs numpy and bpy (Blender as a module).
"""
import json
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "animals"))
STEP = 0.008
TRIANGLES = 15000

# Joints as in team_horse.gd: name -> where it is at rest (x, y, f).
JOINTS = ["trunk", "neck", "head", "ear_l", "ear_r", "tail",
          "hind_l", "hock_l", "hoof_hl", "hind_r", "hock_r", "hoof_hr",
          "fore_l", "knee_l", "hoof_fl", "fore_r", "knee_r", "hoof_fr"]

# The head's own frame: along its length from the poll, and out of the forehead.
POLL = np.array([0.0, 1.70, 0.885])
ALONG = np.array([0.0, -0.74, 0.673])
ALONG /= np.linalg.norm(ALONG)
BROW = np.array([0.0, ALONG[2], -ALONG[1]])


def H(a, n, x=0.0):
    """A place on the head: [a] along it, [n] out of the forehead, [x] aside."""
    return POLL + ALONG * a + BROW * n + np.array([x, 0.0, 0.0])


def cone(p, a, b, ra, rb, flat=1.0):
    """Distance to a rounded cone from a to b; [flat] narrows it across."""
    a, b = np.asarray(a, np.float32), np.asarray(b, np.float32)
    cx = (a[0] + b[0]) * 0.5
    q = p.copy()
    q[..., 0] = cx + (q[..., 0] - cx) / flat
    ba = b - a
    t = np.clip(((q - a) @ ba) / max(float(ba @ ba), 1e-9), 0, 1)
    d = np.linalg.norm(q - (a + t[..., None] * ba), axis=-1)
    return (d - (ra + (rb - ra) * t)) * min(flat, 1.0) ** 0.5


def ball(p, c, r, turn=None):
    """Distance (nearly) to an ellipsoid; r is its half axes (x, y, f), or
    with [turn] its half axes along the rows of that basis."""
    q = p - np.asarray(c, np.float32)
    if turn is not None:
        q = q @ np.asarray(turn, np.float32).T
    r = np.asarray(r, np.float32)
    k0 = np.linalg.norm(q / r, axis=-1)
    k1 = np.linalg.norm(q / (r * r), axis=-1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)


HEADWISE = np.stack([np.array([1.0, 0, 0]), BROW, ALONG])


def parts():
    """The right half of the horse: (joint, k, what), added in order; k is how
    softly it melts into what is there (m); a joint beginning with "-" is cut
    away instead."""
    P = []

    def add(joint, k, fn, *args):
        P.append((joint, k, fn, args))
    # Barrel, breast, back and croup.
    add("trunk", 0.0, ball, (0, 1.055, 0.06), (0.235, 0.285, 0.50))
    add("trunk", 0.10, ball, (0, 1.00, -0.2), (0.235, 0.255, 0.36))
    add("trunk", 0.09, ball, (0, 1.02, 0.40), (0.165, 0.235, 0.23))
    add("trunk", 0.07, ball, (0.065, 0.955, 0.515), (0.075, 0.105, 0.09))
    add("trunk", 0.07, cone, (0, 1.265, 0.34), (0, 1.235, 0.05), 0.085, 0.10, 0.8)
    add("trunk", 0.07, cone, (0, 1.235, 0.05), (0, 1.24, -0.42), 0.10, 0.115, 1.35)
    add("trunk", 0.09, ball, (0, 1.135, -0.50), (0.19, 0.205, 0.26))
    add("trunk", 0.05, ball, (0.085, 1.17, -0.42), (0.085, 0.09, 0.16))
    # Shoulder blade, the muscle behind it, and the point of the shoulder.
    add("trunk", 0.05, cone, (0.085, 1.25, 0.24), (0.135, 0.985, 0.485), 0.062, 0.088, 0.8)
    add("trunk", 0.08, cone, (0.125, 1.09, 0.28), (0.13, 0.95, 0.33), 0.08, 0.055, 0.75)
    # Neck: deep and flat, thick at the breast, thin at the throat.
    add("neck", 0.10, cone, (0, 1.10, 0.42), (0, 1.35, 0.63), 0.185, 0.135, 0.66)
    add("neck", 0.05, cone, (0, 1.35, 0.63), (0, 1.60, 0.82), 0.14, 0.1, 0.64)
    add("neck", 0.05, cone, (0, 1.30, 0.38), (0, 1.565, 0.64), 0.055, 0.04, 0.8)
    add("neck", 0.05, cone, (0, 1.565, 0.64), (0, 1.70, 0.83), 0.04, 0.045, 0.8)
    add("neck", 0.035, cone, (0.062, 1.08, 0.58), (0.042, 1.52, 0.845), 0.045, 0.026, 0.8)
    # Tail bone.
    add("tail", 0.05, cone, (0, 1.24, -0.70), (0, 1.205, -0.79), 0.044, 0.036)
    add("tail", 0.02, cone, (0, 1.205, -0.79), (0, 1.04, -0.84), 0.036, 0.018)
    # Skull and jaw.
    t = HEADWISE
    add("head", 0.045, ball, H(0.055, -0.005), (0.068, 0.075, 0.095), t)
    add("head", 0.03, cone, H(0.12, 0.012), H(0.44, 0.008), 0.057, 0.037, 0.92)
    add("head", 0.025, ball, H(0.12, 0.028, 0.03), (0.042, 0.036, 0.075), t)
    add("head", 0.02, ball, H(0.125, -0.062, 0.04), (0.026, 0.078, 0.082), t)
    add("head", 0.03, cone, H(0.17, -0.085), H(0.43, -0.045), 0.032, 0.021, 1.0)
    add("head", 0.014, cone, H(0.165, -0.012, 0.055), H(0.30, -0.012, 0.043), 0.013, 0.009)
    add("head", 0.012, ball, H(0.152, 0.024, 0.064), (0.02, 0.027, 0.034), t)
    # (The hollow above the eye and the groove under the cheekbone.)
    add("-head", 0.02, ball, H(0.095, 0.048, 0.062), (0.014, 0.014, 0.022), t)
    add("-head", 0.02, cone, H(0.24, -0.04, 0.062), H(0.36, -0.03, 0.055), 0.013, 0.01)
    # Muzzle: nostril and its wing, the lips and the chin.
    add("head", 0.03, ball, H(0.478, -0.004), (0.046, 0.044, 0.05), t)
    add("head", 0.012, ball, H(0.478, 0.02, 0.031), (0.018, 0.02, 0.026), t)
    add("-head", 0.006, ball, H(0.489, 0.019, 0.043), (0.0125, 0.0105, 0.017), t)
    add("head", 0.015, ball, H(0.463, -0.05), (0.03, 0.02, 0.034), t)
    add("-head", 0.007, cone, H(0.515, -0.0335, 0.0), H(0.415, -0.036, 0.047), 0.0035, 0.0025)
    # The eye's socket.
    add("-head", 0.006, ball, H(0.153, 0.021, 0.082), (0.012, 0.0105, 0.0165), t)
    # Ear: a leaf, hollow in front.
    ear, tip = H(-0.012, 0.035, 0.042), H(-0.02, 0.035, 0.042) + np.array([0.022, 0.128, 0.035])
    way = (tip - ear) / np.linalg.norm(tip - ear)
    out = np.cross(way, [0.35, 0.0, 1.0])
    out /= np.linalg.norm(out)
    front = np.cross(out, way)
    E = np.stack([out, way, front])
    add("ear_r", 0.018, ball, ear + way * 0.055, (0.025, 0.072, 0.021), E)
    add("-ear_r", 0.006, ball, ear + way * 0.062 + front * 0.021 * np.sign(front[2]), (0.0165, 0.058, 0.0165), E)
    # Hind leg: haunch, second thigh, hock with its point, cannon, pastern, hoof.
    add("trunk", 0.10, ball, (0.075, 1.02, -0.26), (0.135, 0.19, 0.2))
    add("hind_r", 0.13, cone, (0.10, 1.10, -0.48), (0.128, 0.85, -0.40), 0.172, 0.108, 0.84)
    add("hind_r", 0.09, cone, (0.095, 1.10, -0.63), (0.125, 0.76, -0.53), 0.122, 0.066, 0.88)
    add("hind_r", 0.06, cone, (0.133, 0.84, -0.43), (0.137, 0.545, -0.625), 0.094, 0.040, 0.86)
    add("hind_r", 0.03, cone, (0.136, 0.74, -0.50), (0.138, 0.63, -0.60), 0.058, 0.038, 0.9)
    add("hind_r", 0.018, cone, (0.137, 0.70, -0.62), (0.138, 0.575, -0.688), 0.013, 0.017)
    add("hind_r", 0.02, ball, (0.138, 0.55, -0.665), (0.03, 0.05, 0.043))
    add("hock_r", 0.02, ball, (0.139, 0.505, -0.637), (0.036, 0.045, 0.042))
    add("hock_r", 0.02, cone, (0.139, 0.49, -0.635), (0.14, 0.15, -0.638), 0.029, 0.0235)
    add("hock_r", 0.008, cone, (0.139, 0.47, -0.672), (0.14, 0.16, -0.664), 0.015, 0.0145)
    # Foreleg: forearm, knee, cannon.
    add("fore_r", 0.09, cone, (0.122, 0.95, 0.42), (0.128, 0.73, 0.455), 0.092, 0.06, 0.85)
    add("fore_r", 0.03, cone, (0.128, 0.80, 0.455), (0.128, 0.50, 0.46), 0.058, 0.034, 0.92)
    add("fore_r", 0.02, ball, (0.125, 0.90, 0.335), (0.034, 0.055, 0.04))
    add("knee_r", 0.02, ball, (0.129, 0.47, 0.464), (0.0385, 0.052, 0.038))
    add("knee_r", 0.02, cone, (0.129, 0.45, 0.46), (0.13, 0.15, 0.46), 0.0265, 0.0215)
    add("knee_r", 0.008, cone, (0.129, 0.44, 0.432), (0.13, 0.16, 0.436), 0.0145, 0.0135)
    for joint, x, f in (("hoof_hr", 0.14, -0.64), ("hoof_fr", 0.13, 0.457)):
        add(joint, 0.018, ball, (x, 0.135, f), (0.031, 0.036, 0.037))
        add(joint, 0.014, cone, (x, 0.125, f + 0.004), (x, 0.065, f + 0.042), 0.0245, 0.03)
        add(joint, 0.012, ball, (x, 0.155, f - 0.034), (0.012, 0.02, 0.012))
        # The hoof: wider at the ground, cut flat (see hoof()).
        add(joint, 0.006, hoof, (x, f + 0.05))
    return P


def hoof(p, at):
    x, f = at
    y = p[..., 1]
    down = np.clip((0.072 - y) / 0.072, 0.0, 1.0)
    rx, rf = 0.040 + 0.013 * down, 0.045 + 0.017 * down
    q = np.sqrt(((p[..., 0] - x) / rx) ** 2 + ((p[..., 2] - f - 0.012 * down) / rf) ** 2)
    # The coronet slopes down to the heel.
    top = 0.074 + (p[..., 2] - f) * 0.22
    return np.maximum(np.maximum((q - 1.0) * 0.045, y - top), 0.002 - y)


P = parts()


def melt(a, b, k):
    if k <= 0.0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def solid(p):
    """The whole horse (p: any array of points; its left is its right mirrored)."""
    p = p.astype(np.float32).copy()
    p[..., 0] = np.abs(p[..., 0])
    d = np.full(p.shape[:-1], 9.0, np.float32)
    for joint, k, fn, args in P:
        e = fn(p, *args)
        d = -melt(-d, e, k) if joint[0] == "-" else melt(d, e, k)
    return d


def by_joint(p):
    """Per joint of JOINTS, how far [p] is from what hangs on it."""
    out = np.full((len(p), len(JOINTS)), 9.0, np.float32)
    for joint, _k, fn, args in P:
        if joint[0] == "-":
            continue
        if joint.endswith("r") and joint != "ear_r" or joint == "ear_r":
            left = {"ear_r": "ear_l", "hind_r": "hind_l", "hock_r": "hock_l", "hoof_hr": "hoof_hl", "fore_r": "fore_l", "knee_r": "knee_l", "hoof_fr": "hoof_fl"}.get(joint)
        else:
            left = None
        i = JOINTS.index(joint)
        out[:, i] = np.minimum(out[:, i], fn(p.astype(np.float32), *args))
        if left:
            m = p.astype(np.float32).copy()
            m[:, 0] *= -1
            j = JOINTS.index(left)
            out[:, j] = np.minimum(out[:, j], fn(m, *args))
        elif joint not in ("neck", "head", "tail", "trunk"):
            raise SystemExit(joint)
        else:
            m = p.astype(np.float32).copy()
            m[:, 0] *= -1
            out[:, i] = np.minimum(out[:, i], fn(m, *args))
    return out


def slope(p, h=0.002):
    g = np.zeros_like(p, np.float32)
    for i in range(3):
        e = np.zeros(3, np.float32)
        e[i] = h
        g[:, i] = solid(p + e) - solid(p - e)
    return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)


def surface():
    lo, hi = np.array([0.0, -0.016, -0.90]), np.array([0.32, 1.90, 1.32])
    n = np.ceil((hi - lo) / STEP).astype(int) + 1
    axes = [lo[i] + np.arange(n[i]) * STEP for i in range(3)]
    d = np.zeros(n, np.float32)
    # In slabs, or it takes all the memory there is.
    for a in range(0, n[1], 16):
        g = np.stack(np.meshgrid(axes[0], axes[1][a:a + 16], axes[2], indexing="ij"), -1)
        d[:, a:a + 16] = solid(g)
    # Mirrored to the left.
    d = np.concatenate([d[:0:-1], d], 0)
    lo = lo - np.array([(n[0] - 1) * STEP, 0, 0])
    inside = d < 0
    # Surface nets: one point in every cell the skin passes through.
    corner = [np.array([i & 1, (i >> 1) & 1, (i >> 2) & 1]) for i in range(8)]
    s = d.shape
    cells = [inside[c[0]:s[0] - 1 + c[0], c[1]:s[1] - 1 + c[1], c[2]:s[2] - 1 + c[2]] for c in corner]
    some = np.logical_or.reduce(cells) & ~np.logical_and.reduce(cells)
    idx = np.argwhere(some)
    number = np.full(some.shape, -1, np.int32)
    number[some] = np.arange(len(idx))
    total, count = np.zeros((len(idx), 3), np.float32), np.zeros(len(idx), np.float32)
    for a in range(8):
        for b in range(a + 1, 8):
            if np.abs(corner[a] - corner[b]).sum() != 1:
                continue
            va, vb = d[tuple((idx + corner[a]).T)], d[tuple((idx + corner[b]).T)]
            cross = (va < 0) != (vb < 0)
            t = np.where(cross, va / np.where(cross, va - vb, 1.0), 0.0)[:, None]
            total += np.where(cross[:, None], corner[a] + (corner[b] - corner[a]) * t, 0.0)
            count += cross
    verts = lo + (idx + total / count[:, None]) * STEP
    faces = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        e = np.zeros(3, int)
        e[axis] = 1
        lead = inside[:s[0] - e[0], :s[1] - e[1], :s[2] - e[2]]
        trail = inside[e[0]:, e[1]:, e[2]:]
        at = np.argwhere(lead != trail)
        ok = (at[:, u] > 0) & (at[:, v] > 0) & (at[:, u] < s[u] - 1) & (at[:, v] < s[v] - 1)
        at = at[ok]
        du, dv = np.zeros(3, int), np.zeros(3, int)
        du[u], dv[v] = 1, 1
        q = np.stack([number[tuple((at - du - dv).T)], number[tuple((at - dv).T)], number[tuple(at.T)], number[tuple((at - du).T)]], 1)
        flip = ~lead[tuple(at.T)]
        q[flip] = q[flip][:, ::-1]
        faces.append(q)
    return verts, np.concatenate(faces)


def thin(verts, faces):
    me = bpy.data.meshes.new("horse")
    me.from_pydata(verts.tolist(), [], faces.tolist())
    ob = bpy.data.objects.new("horse", me)
    bpy.context.collection.objects.link(ob)
    m = ob.modifiers.new("thin", "DECIMATE")
    m.ratio = TRIANGLES / (len(faces) * 2)
    m.use_symmetry = True
    m.symmetry_axis = "X"
    m.use_collapse_triangulate = True
    done = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    v = np.array([tuple(p.co) for p in done.vertices], np.float32)
    t = np.array([tuple(p.vertices) for p in done.polygons], np.int32)
    return v, t


def lies(p, n):
    """The way the hair lies: back along the trunk and neck, down the legs, up
    the face from the muzzle, all along the skin."""
    d = by_joint(p)
    w = np.exp(-(d - d.min(1, keepdims=True)) / 0.05)
    w /= w.sum(1, keepdims=True)
    way = np.zeros((len(JOINTS), 3), np.float32)
    for i, j in enumerate(JOINTS):
        way[i] = {"trunk": (0, -0.55, -1), "neck": (0, -0.75, -0.55), "head": tuple(-ALONG), "tail": (0, -1, -0.3)}.get(j.split("_")[0], (0, 1, 0) if j.startswith("ear") else (0, -1, -0.12))
    t = w @ way
    t -= n * (t * n).sum(1, keepdims=True)
    return t / np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-6)


def shadow(p, n):
    ao = np.ones(len(p), np.float32)
    for far, much in ((0.015, 0.5), (0.04, 0.5), (0.09, 0.45), (0.18, 0.4), (0.32, 0.3)):
        d = solid(p + n * far)
        ao -= much * np.clip(1.0 - d / far, 0.0, 1.0) * 0.55
    return np.clip(ao, 0.12, 1.0)


def on_skin(p, off):
    """[p] moved to [off] metres outside the skin."""
    for _ in range(4):
        p = p + slope(p) * (off - solid(p))[:, None]
    return p


def hang(roots, start, pull, length, rows, off, rng):
    """Locks that begin at [roots] going [start] and are drawn by [pull],
    lying on the skin where they meet it, [off] metres over it."""
    n = len(roots)
    line = np.zeros((n, rows, 3), np.float32)
    p, way = roots.copy(), start / np.linalg.norm(start, axis=1, keepdims=True)
    line[:, 0] = p
    each = (length / (rows - 1))[:, None]
    for r in range(1, rows):
        for _ in range(3):
            way = way + (pull - way) * 0.2
            way /= np.linalg.norm(way, axis=1, keepdims=True)
            p = p + way * each / 3
            d = solid(p)
            into = d < off
            out = slope(p)
            p = np.where(into[:, None], p + out * (off - d)[:, None], p)
            along = way - out * np.minimum((way * out).sum(1, keepdims=True), 0.0)
            way = np.where(into[:, None], along, way)
            way /= np.linalg.norm(way, axis=1, keepdims=True)
        line[:, r] = p + rng.normal(0, 0.0008, p.shape)
    return line


def hair(rng):
    """Mane, forelock and tail: lines, widths and which joints they go with."""
    out = {}
    # The crest from the withers to the poll, in two layers falling to the right.
    crest = np.array([(0, 1.33, 0.26), (0, 1.375, 0.36), (0, 1.455, 0.49), (0, 1.575, 0.62), (0, 1.69, 0.75), (0, 1.755, 0.845)], np.float32)
    n = 230
    u = (np.arange(n) + rng.uniform(0, 1, n)) / n * (len(crest) - 1.001)
    i = u.astype(int)
    roots = crest[i] + (crest[i + 1] - crest[i]) * (u - i)[:, None]
    roots[:, 0] = rng.uniform(-0.012, 0.014, n)
    roots = on_skin(roots, 0.0)
    way = np.tile(np.array([0.35, 0.8, -0.25], np.float32), (n, 1)) + rng.normal(0, 0.16, (n, 3))
    pull = np.tile(np.array([0.10, -1.0, -0.14], np.float32), (n, 1)) + rng.normal(0, 0.09, (n, 3))
    end = np.clip(u / (len(crest) - 1), 0, 1)
    length = (0.17 + 0.15 * np.sin(np.clip(end * 1.15, 0, 1) * np.pi)) * rng.uniform(0.7, 1.15, n)
    out["mane"] = hang(roots, way, pull, length, 8, 0.004 + 0.007 * (np.arange(n) % 3), rng)
    m = 26
    roots = np.stack([rng.uniform(-0.028, 0.028, m), np.full(m, 1.76), rng.uniform(0.86, 0.9, m)], 1).astype(np.float32)
    roots = on_skin(roots, 0.002)
    way = np.tile(np.array([0.0, 0.7, 0.8], np.float32), (m, 1)) + rng.normal(0, 0.15, (m, 3))
    pull = np.tile(ALONG.astype(np.float32), (m, 1)) + rng.normal(0, 0.13, (m, 3)) * np.array([1.6, 0.4, 0.4])
    out["forelock"] = hang(roots, way, pull, rng.uniform(0.12, 0.23, m), 7, 0.006 + 0.007 * (np.arange(m) % 2), rng)
    m = 84
    t = rng.uniform(0, 1, m) ** 0.8
    a = rng.uniform(-2.0, 2.0, m)
    dock = np.array([0, 1.215, -0.785]) + (np.array([0, 1.05, -0.84]) - np.array([0, 1.215, -0.785])) * t[:, None]
    round_ = np.stack([np.sin(a), 0.25 * np.cos(a), -0.8 * np.cos(a)], 1)
    roots = (dock + round_ * 0.03 * (1.1 - 0.4 * t)[:, None]).astype(np.float32)
    way = (round_ * 0.6 + np.array([0, -0.6, -0.75])).astype(np.float32)
    pull = np.tile(np.array([0.0, -1.0, 0.0], np.float32), (m, 1)) + rng.normal(0, 0.05, (m, 3)) + round_ * 0.05
    out["tail"] = hang(roots, way, pull, (0.80 - 0.1 * t) * rng.uniform(0.75, 1.08, m), 10, np.full(m, 0.01), rng)
    return out


def straps():
    """The bridle: bands round the head, as points on the skin and the way out."""
    out = {}

    def ring(a, tilt, off, sweep=(0.0, 1.0), count=40):
        th = np.linspace(sweep[0], sweep[1], count) * 2 * np.pi
        c = H(a, -0.02)
        d = np.stack([np.sin(th), np.zeros(count), np.zeros(count)], 1) + np.cos(th)[:, None] * (BROW + ALONG * tilt)
        d = (d / np.linalg.norm(d, axis=1, keepdims=True)).astype(np.float32)
        r = np.full(count, 0.16, np.float32)
        for _ in range(24):
            r = np.maximum(r - np.maximum(solid(c + d * r[:, None]) - off, -0.02) * 0.9, 0.02)
        return (c + d * r[:, None]).astype(np.float32)
    out["nose"] = ring(0.33, 0.0, 0.0035)
    out["poll"] = ring(0.045, -0.62, 0.004, (-0.27, 0.27), 28)
    out["brow"] = ring(0.05, 0.22, 0.0035, (-0.24, 0.24), 26)
    for side in (1, -1):
        # The cheek piece, from under the ear to the ring at the lips.
        line = np.stack([H(a, n_, side * 0.09) for a, n_ in zip(np.linspace(0.055, 0.425, 14), np.linspace(-0.035, -0.032, 14))]).astype(np.float32)
        for _ in range(10):
            line[:, 0] -= side * np.maximum(solid(line) - 0.0035, -0.01)
        out["cheek_r" if side > 0 else "cheek_l"] = line
    return out


def main():
    verts, faces = surface()
    print(len(verts), "points on the grid")
    v, t = thin(verts, faces)
    # Back onto the skin, where thinning cut a curve short.
    for _ in range(3):
        v -= slope(v) * np.clip(solid(v), -0.01, 0.01)[:, None]
    n = slope(v)
    # Wound outward, all alike (in the game's space, whose z runs the other way,
    # that is the engine's own way about).
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    face = np.cross(b - a, c - a)
    if ((face * (n[t].sum(1))).sum(1) < 0).mean() > 0.5:
        t = t[:, ::-1].copy()
    d = by_joint(v)
    soft = np.full(len(JOINTS), 0.03, np.float32)
    w = np.exp(-np.maximum(d - d.min(1, keepdims=True), 0.0) / 0.028)
    # The trunk gives way slowly, so shoulder and haunch slide under the skin.
    trunk = JOINTS.index("trunk")
    neck = JOINTS.index("neck")
    lowest = d.min(1)
    w[:, trunk] = np.exp(-np.maximum(d[:, trunk] - lowest, 0.0) / 0.06)
    w[:, neck] = np.exp(-np.maximum(d[:, neck] - lowest, 0.0) / 0.05)
    for i, j in enumerate(JOINTS):
        # Nothing on the left hangs on the right.
        if j.endswith(("_l", "hl", "fl")):
            w[v[:, 0] > 0.0, i] = 0.0
        elif j.endswith(("_r", "hr", "fr")):
            w[v[:, 0] < 0.0, i] = 0.0
        if j.startswith("ear"):
            w[:, i] = np.where(d[:, i] < d[:, JOINTS.index("head")] + 0.004, w[:, i], 0.0)
    order = np.argsort(-w, 1)[:, :4]
    top = np.take_along_axis(w, order, 1)
    top[top < 0.02] = 0.0
    top /= top.sum(1, keepdims=True)
    # What it is: bare dark skin, the dark points of a bay, hoof, shadow.
    la = (v - POLL) @ ALONG
    lx = np.abs(v[:, 0])
    ln = (v - POLL) @ BROW
    head = np.isin(d.argmin(1), [JOINTS.index("head")])
    bare = head * np.clip((la - 0.40) / 0.075, 0, 1)
    eye = np.linalg.norm(np.stack([la - 0.153, ln - 0.021, lx - 0.077], 1), axis=1)
    bare = np.maximum(bare, head * np.clip((0.029 - eye) / 0.012, 0, 1))
    ears = np.isin(d.argmin(1), [JOINTS.index("ear_l"), JOINTS.index("ear_r")])
    bare = np.maximum(bare, ears * np.clip(n[:, 2] * 1.2, 0, 0.8))
    legs = np.isin(d.argmin(1), [i for i, j in enumerate(JOINTS) if j.split("_")[0] in ("hock", "knee", "hoof", "hind", "fore")])
    points = legs * np.clip((0.62 - v[:, 1]) / 0.22, 0, 1)
    points = np.maximum(points, ears * np.clip((v[:, 1] - 1.80) / 0.04, 0, 1))
    points = np.maximum(points, bare * 0.6)
    horn = np.zeros(len(v), np.float32)
    for x, f in ((0.14, -0.64), (0.13, 0.457)):
        q = v.copy()
        q[:, 0] = np.abs(q[:, 0])
        horn = np.maximum(horn, (hoof(q, (x, f + 0.05)) < 0.0035) * 1.0)
    colour = np.stack([bare, points, horn, shadow(v, n)], 1)
    lie = lies(v, n)

    def game(p):
        # The game looks along -z.
        return np.stack([p[:, 0], p[:, 1], -p[:, 2]], 1).astype("<f4")
    os.makedirs(OUT, exist_ok=True)
    arrays = [("vertex", game(v)), ("normal", game(n)), ("lie", game(lie)), ("colour", (np.clip(colour, 0, 1) * 255 + 0.5).astype(np.uint8)),
              ("bones", order.astype(np.uint8)), ("weights", (top * 255 + 0.5).astype(np.uint8)), ("index", t.astype("<u2").reshape(-1, 3))]
    rng = np.random.default_rng(1037)
    for name, line in hair(rng).items():
        arrays.append((name, game(line.reshape(-1, 3))))
        # A lock goes with the skin it grows from.
        roots = line[:, 0]
        near = np.linalg.norm(v[None] - roots[:, None], axis=2).argmin(1)
        arrays.append((name + "_bones", order[near].astype(np.uint8)))
        arrays.append((name + "_weights", (top[near] * 255 + 0.5).astype(np.uint8)))
    for name, line in straps().items():
        arrays.append(("strap_" + name, game(line)))
        arrays.append(("strap_" + name + "_out", game(slope(line))))
    table, blob = {}, b""
    for name, a in arrays:
        table[name] = [len(blob), a.size]
        blob += a.tobytes()
        blob += b"\0" * (-len(blob) % 4)
    open(os.path.join(OUT, "horse.bin"), "wb").write(blob)
    json.dump({"_doc": "The horse shaped by tools/animals/bake_horse.py: where each array of horse.bin begins (bytes) and how many numbers it has.",
               "rows": {"mane": 8, "forelock": 7, "tail": 10}, "points": len(v), "triangles": len(t), "joints": JOINTS, "arrays": table}, open(os.path.join(OUT, "horse.json"), "w"), indent=1)
    print(len(v), "points", len(t), "triangles", len(blob) // 1024, "KB")
    if len(sys.argv) > 1 and sys.argv[-1].endswith(".obj"):
        with open(sys.argv[-1], "w") as o:
            for p in v:
                o.write("v %f %f %f\n" % tuple(p))
            for f in t:
                o.write("f %d %d %d\n" % tuple(f + 1))


if __name__ == "__main__":
    main()

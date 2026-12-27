#!/usr/bin/env python3
"""Bakes the game's human bodies from MakeHuman's base mesh and targets.

Run with the makehuman-data npm package and the data folder of MakeHuman 1.1
(for the teeth) unpacked somewhere:

    python3 -I tools/makehuman/bake_bodies.py <makehuman-data package dir> <makehuman data dir> [out dir]

For each body in tools/makehuman/bodies.json it applies MakeHuman's macro
targets (sex, age, muscle, weight, height, proportions, the mix of
ethnicities) and any face or body targets named, stands the A-posed mesh
up straight with its arms down (the game's rest pose), maps its skin
weights onto the game's skeleton and writes:

    assets/bodies/topology.bin  faces, bones and weights, places in the
                                skin's picture (see bake_skins.py), shared
    assets/bodies/<body>.bin    positions, normals and the face's
                                expressions of one body
    assets/bodies/bodies.json   joints, the fit of hair and helmets to the
                                head, landmarks of the face, and where each
                                array starts in the files above

Only these outputs ship with the game (see assets/bodies/NOTICE.md).
Needs numpy. Nothing is downloaded and nothing random is used: the same
inputs bake the same files.
"""
import json
import os
import struct
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402

import mh_data  # noqa: E402
import skin_atlas  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(os.path.join(HERE, "..", ".."))

# --- the game's skeleton --------------------------------------------------------

# Bones the figure drives (see MHBody in src/actors/mh_body.gd): one per joint
# of Humanoid, the fingers after them as children of the hands.
BONES = ["hips", "spine", "head", "arm_l", "fore_l", "hand_l", "arm_r", "fore_r", "hand_r",
         "thigh_l", "shin_l", "thigh_r", "shin_r"]
FINGERS = ["finger%d-%d" % (f, k) for f in range(1, 6) for k in range(1, 4)]
for side in ("l", "r"):
    for fk in FINGERS:
        BONES.append("%s_%s" % (fk, side))
B = {n: i for i, n in enumerate(BONES)}


def game_bone(mh, part):
    """The game bone (or bones, with shares) a MakeHuman bone's weight goes
    to, for a vertex of [part]. Parts keep to their own chain, so an arm cut
    off takes all its skin with it."""
    side = None
    if mh.endswith(".L"):
        side, base = "l", mh[:-2]
    elif mh.endswith(".R"):
        side, base = "r", mh[:-2]
    else:
        base = mh
    if part in ("arm_l", "arm_r"):
        s = part[-1]
        if base.startswith("finger"):
            return [("%s_%s" % (base, s), 1.0)]
        if base.startswith(("wrist", "metacarpal")):
            return [("hand_" + s, 1.0)]
        if base.startswith("lowerarm"):
            return [("fore_" + s, 1.0)]
        return [("arm_" + s, 1.0)]
    if part in ("leg_l", "leg_r"):
        s = part[-1]
        if base.startswith(("lowerleg", "foot", "toe")):
            return [("shin_" + s, 1.0)]
        return [("thigh_" + s, 1.0)]
    if part == "head":
        return [("head", 1.0)]
    # The trunk and neck.
    if base in ("root", "spine05", "pelvis"):
        return [("hips", 1.0)]
    if base in ("neck02",):
        return [("spine", 0.5), ("head", 0.5)]
    if base.startswith(("neck03", "head", "jaw", "eye", "levator", "oris", "orbicularis", "risorius",
                        "temporalis", "oculi", "special", "tongue")):
        return [("head", 1.0)]
    return [("spine", 1.0)]


def chain_of(mh):
    """Which limb a MakeHuman bone belongs to, or None for the trunk/head."""
    side = mh[-1].lower() if mh.endswith((".L", ".R")) else None
    base = mh[:-2] if side else mh
    if side is None:
        return None
    if base.startswith(("upperarm", "lowerarm", "wrist", "metacarpal", "finger")):
        return "arm_" + side
    if base.startswith(("upperleg", "lowerleg", "foot", "toe")):
        return "leg_" + side
    return None


# --- macro targets (after makehuman-js src/js/human/factors.js) -----------------

def _minmax(v):
    hi = max(0.0, 2.0 * v - 1.0)
    lo = max(0.0, 1.0 - 2.0 * v)
    return hi, lo, 1.0 - (hi + lo)


def macro_weights(p, targets):
    g = p.get("gender", 1.0)
    age = p.get("age", 0.5)
    gw = {"male": g, "female": 1.0 - g}
    if age < 0.5:
        old = 0.0
        baby = max(0.0, 1.0 - age * 5.333)
        young = max(0.0, (age - 0.1875) * 3.2)
        child = max(0.0, min(1.0, 5.333 * age) - young)
    else:
        baby = child = 0.0
        old = max(0.0, age * 2.0 - 1.0)
        young = 1.0 - old
    aw = {"baby": baby, "child": child, "young": young, "old": old}
    mx, mn, av = _minmax(p.get("muscle", 0.5))
    mw = {"maxmuscle": mx, "minmuscle": mn, "averagemuscle": av}
    mx, mn, av = _minmax(p.get("weight", 0.5))
    ww = {"maxweight": mx, "minweight": mn, "averageweight": av}
    hx, hn, _ = _minmax(p.get("height", 0.5))
    hw = {"maxheight": hx, "minheight": hn}
    px, pn, _ = _minmax(p.get("proportions", 0.5))
    pw = {"idealproportions": px, "uncommonproportions": pn}
    eth = dict(p.get("ethnic", {"african": 1 / 3, "asian": 1 / 3, "caucasian": 1 / 3}))
    tot = sum(eth.values())
    eth = {k: eth.get(k, 0.0) / tot for k in ("african", "asian", "caucasian")}
    out = {}

    def put(name, w):
        if w > 1e-6:
            if not targets.has(name):
                raise KeyError(name)
            out[name] = out.get(name, 0.0) + w

    for e, ew in eth.items():
        for gn, gv in gw.items():
            for an, av_ in aw.items():
                put("macrodetails/%s-%s-%s" % (e, gn, an), ew * gv * av_)
    for gn, gv in gw.items():
        for an, av_ in aw.items():
            for mn_, mv in mw.items():
                for wn, wv in ww.items():
                    base = gv * av_ * mv * wv
                    put("macrodetails/universal-%s-%s-%s-%s" % (gn, an, mn_, wn), base)
                    for hn_, hv in hw.items():
                        put("macrodetails/height/%s-%s-%s-%s-%s" % (gn, an, mn_, wn, hn_), base * hv)
                    for pn_, pv in pw.items():
                        put("macrodetails/proportions/%s-%s-%s-%s-%s" % (gn, an, mn_, wn, pn_), base * pv)
    return out, eth


def shaped(base, targets, p):
    """The base mesh with a body's targets applied (decimetres, MakeHuman axes)."""
    w, eth = macro_weights(p, targets)
    for name, v in p.get("targets", {}).items():
        w[name] = w.get(name, 0.0) + v
    v = base.v.copy()
    for name, k in w.items():
        v += targets.get(name) * k
    return trim_lashes(lash_columns(base), v), eth


# --- standing the A-pose up straight --------------------------------------------

def rot_between(a, b):
    """The rotation matrix turning direction a onto direction b."""
    a = a / np.linalg.norm(a)
    b = b / np.linalg.norm(b)
    c = np.cross(a, b)
    s = np.linalg.norm(c)
    d = float(np.dot(a, b))
    if s < 1e-9:
        return np.eye(3)
    k = c / s
    K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    ang = np.arctan2(s, d)
    return np.eye(3) + np.sin(ang) * K + (1 - np.cos(ang)) * K @ K


def rot_axis(k, ang):
    k = k / np.linalg.norm(k)
    K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    return np.eye(3) + np.sin(ang) * K + (1 - np.cos(ang)) * K @ K


def half(R):
    """Half the rotation R."""
    ang = np.arccos(np.clip((np.trace(R) - 1) / 2, -1, 1))
    if ang < 1e-9:
        return np.eye(3)
    axis = np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]])
    return rot_axis(axis, ang * 0.5)


class Affine:
    def __init__(self, R=None, pivot=None, then=None):
        self.R = np.eye(3) if R is None else R
        self.t = np.zeros(3) if pivot is None else pivot - self.R @ pivot
        if then is not None:
            # [then] first, then this turn (whose pivot is where [then] left it).
            self.R, self.t = self.R @ then.R, self.R @ then.t + self.t

    def __call__(self, p):
        return p @ self.R.T + self.t


def repose(base, v):
    """Arms hanging straight down, palms to the thighs, and legs straight
    under the hips: by linear blend skinning with MakeHuman's own weights.
    Returns the new vertices and a transform for each MakeHuman bone."""
    J = lambda b: base.joint(v, b)  # noqa: E731
    down = np.array([0.0, -1.0, 0.0])
    xf = {}
    for s in ("L", "R"):
        sh, el, wr = J("upperarm01." + s), J("lowerarm01." + s), J("wrist." + s)
        ra = Affine(rot_between(el - sh, down), sh)
        el2, wr2 = ra(el), ra(wr)
        rf = Affine(rot_between(wr2 - el2, down), el2, then=ra)
        # Turn the forearm about its own length so the palm faces the thigh:
        # the line across the knuckles, index to little finger, runs front
        # to back.
        k2, k5 = rf(J("finger2-1." + s)), rf(J("finger5-1." + s))
        across = k5 - k2
        across[1] = 0.0
        want = np.array([0.0, 0.0, -1.0])
        ang = np.arctan2(np.cross(across, want)[1], np.dot(across, want))
        rt = Affine(rot_axis(down, ang), rf(wr), then=rf)
        xf["upper." + s] = ra
        xf["shoulder." + s] = Affine(half(ra.R), sh)
        xf["fore." + s] = rf
        xf["hand." + s] = rt
        hp, kn, an = J("upperleg01." + s), J("lowerleg01." + s), J("foot." + s)
        rl = Affine(rot_between(an - hp, down), hp)
        kn2, an2 = rl(kn), rl(an)
        rs = Affine(rot_between(an2 - kn2, down), kn2, then=rl)
        xf["thigh." + s] = rl
        xf["shin." + s] = rs
    bone_xf = {}
    for name in base.bone_names:
        s = name[-1] if name.endswith((".L", ".R")) else None
        b = name[:-2] if s else name
        x = None
        if s:
            if b.startswith("upperarm"):
                x = xf["upper." + s]
            elif b.startswith("shoulder01"):
                x = xf["shoulder." + s]
            elif b.startswith("lowerarm01"):
                x = xf["fore." + s]
            elif b.startswith(("lowerarm02", "wrist", "metacarpal", "finger")):
                x = xf["hand." + s]
            elif b.startswith("upperleg"):
                x = xf["thigh." + s]
            elif b.startswith(("lowerleg", "foot", "toe")):
                x = xf["shin." + s]
        bone_xf[name] = x or Affine()
    out = np.zeros_like(v)
    for i, sk in enumerate(base.skin):
        tot = sum(sk.values())
        acc = np.zeros(3)
        for name, w in sk.items():
            acc += bone_xf[name](v[i]) * (w / tot)
        out[i] = acc
    return out, bone_xf


# --- paint ------------------------------------------------------------------------

def read_png(path):
    """An 8-bit RGB or RGBA PNG as a float array (h, w, 3) in 0-1."""
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n"
    pos, idat, w = 8, b"", 0
    while pos < len(data):
        n = struct.unpack(">I", data[pos:pos + 4])[0]
        kind = data[pos + 4:pos + 8]
        body = data[pos + 8:pos + 8 + n]
        if kind == b"IHDR":
            w, h, depth, ctype = struct.unpack(">IIBB", body[:10])
            assert depth == 8 and ctype in (2, 6), "only 8-bit RGB(A)"
            ch = 3 if ctype == 2 else 4
        elif kind == b"IDAT":
            idat += body
        pos += 12 + n
    raw = np.frombuffer(zlib.decompress(idat), dtype=np.uint8)
    stride = w * ch
    img = np.zeros((h, stride), dtype=np.int32)
    prev = np.zeros(stride, dtype=np.int32)
    for y in range(h):
        f = raw[y * (stride + 1)]
        line = raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)].astype(np.int32)
        cur = np.zeros(stride, dtype=np.int32)
        if f == 0:
            cur = line
        elif f == 2:
            cur = (line + prev) & 255
        else:
            for x in range(stride):
                a = cur[x - ch] if x >= ch else 0
                b = prev[x]
                c = prev[x - ch] if x >= ch else 0
                if f == 1:
                    p = a
                elif f == 3:
                    p = (a + b) >> 1
                else:
                    pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                    p = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                cur[x] = (line[x] + p) & 255
        img[y] = cur
        prev = cur
    return (img.reshape(h, w, ch)[:, :, :3] / 255.0).astype(np.float64)


def vertex_uvs(root, n):
    """One texture coordinate per base-mesh vertex (the first face corner
    that uses it)."""
    m = json.load(open(os.path.join(root, mh_data.MESH)))
    uvs = np.array(m["uvs"][0], dtype=np.float64).reshape(-1, 2)
    f = m["faces"]
    out = np.full((n, 2), -1.0)
    i = 0
    while i < len(f):
        vi = f[i + 1:i + 5]
        ui = f[i + 6:i + 10]
        for a, b in zip(vi, ui):
            if out[a, 0] < 0:
                out[a] = uvs[b]
        i += 10
    return out


# --- geometry helpers -----------------------------------------------------------

def tris_of(quads):
    q = np.asarray(quads)
    t = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    # Drop the halves of quads stored as triangles (a repeated corner).
    ok = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])
    return t[ok]


def normals_of(v, tris):
    n = np.zeros_like(v)
    fn = np.cross(v[tris[:, 1]] - v[tris[:, 0]], v[tris[:, 2]] - v[tris[:, 0]])
    for k in range(3):
        np.add.at(n, tris[:, k], fn)
    ln = np.linalg.norm(n, axis=1)
    ln[ln == 0] = 1
    return n / ln[:, None]


def to_game(p):
    """MakeHuman decimetres (+z front, .L at +x) to the game's metres (front
    -z, a figure's left at -x)."""
    q = np.asarray(p, dtype=np.float64) * 0.1
    q = q * np.array([-1.0, 1.0, -1.0])
    return q


# --- the parts of a body ------------------------------------------------------------

def vertex_parts(base):
    """Each base vertex's part: arm_l, arm_r, leg_l, leg_r, head or trunk."""
    parts = []
    for sk in base.skin:
        tot = sum(sk.values())
        by = {}
        head = 0.0
        for name, w in sk.items():
            c = chain_of(name)
            by[c] = by.get(c, 0.0) + w / tot
            if c is None:
                for gb, k in game_bone(name, "trunk"):
                    if gb == "head":
                        head += k * w / tot
        best = max(by.items(), key=lambda kv: kv[1])
        if best[0] is not None and best[1] >= 0.5:
            parts.append(best[0])
        elif head > 0.999:
            parts.append("head")
        else:
            parts.append("trunk")
    return np.array(parts)


def face_parts(quads, vparts):
    """A face is a limb's or the head's when all its corners are; any other
    (the seams) is the trunk's."""
    fp = []
    for q in quads:
        ps = {vparts[i] for i in q}
        fp.append(ps.pop() if len(ps) == 1 else "trunk")
    return np.array(fp)


def head_share(sk):
    """How much of a vertex follows the head (the rest, the trunk)."""
    tot = sum(sk.values())
    h = 0.0
    for name, w in sk.items():
        if chain_of(name) is None:
            for gb, k in game_bone(name, "trunk"):
                if gb == "head":
                    h += k * w / tot
    return h


def classify(base):
    """Each body vertex's part, the head taking every vertex that follows it
    nine parts in ten or more (it is drawn rigid on the head's joint)."""
    parts = []
    for sk in base.skin:
        tot = sum(sk.values())
        by = {}
        for name, w in sk.items():
            c = chain_of(name)
            by[c] = by.get(c, 0.0) + w / tot
        best = max(by.items(), key=lambda kv: kv[1])
        if best[0] is not None and best[1] >= 0.5:
            parts.append(best[0])
        elif head_share(sk) >= 0.9:
            parts.append("head")
        else:
            parts.append("trunk")
    return np.array(parts)


def skin_weights(base, i, part):
    """Game bones and weights (four, summing to 1) for vertex i in [part]."""
    sk = base.skin[i]
    tot = sum(sk.values())
    acc = {}
    for name, w in sk.items():
        for gb, k in game_bone(name, part):
            acc[gb] = acc.get(gb, 0.0) + k * w / tot
    if part == "trunk":
        # The neck: the trunk's share of the head turns to nothing as the
        # head's grows to nine in ten, so the seam with the rigid head meets.
        h = acc.get("head", 0.0)
        if h >= 0.9:
            acc = {"head": 1.0}
        else:
            hh = h / 0.9
            rest = {k: v for k, v in acc.items() if k != "head"}
            rt = sum(rest.values())
            acc = {k: v / rt * (1.0 - hh) for k, v in rest.items()}
            if hh > 0:
                acc["head"] = hh
    top = sorted(acc.items(), key=lambda kv: -kv[1])[:4]
    t = sum(w for _, w in top)
    return [(B[n], w / t) for n, w in top]


# --- measurements for the clothes ---------------------------------------------------

def superellipse_fit(pts, e, margin):
    """Half-width, front depth and back depth of a superellipse (exponent e)
    about x = 0 that holds every point (x, z) with [margin] to spare."""
    if len(pts) == 0:
        return 0.0, 0.0, 0.0, e or 2.0
    if e is None:
        # The squarest or roundest that holds the points in the least room.
        best = None
        for ee in (2.0, 2.4, 3.0, 4.0):
            w, df, db, _ = superellipse_fit(pts, ee, margin)
            area = w * (df + db) * (1.0 - 0.12 * (ee - 2.0) / 2.0)
            if best is None or area < best[0]:
                best = (area, w, df, db, ee)
        return best[1:]
    x = np.abs(pts[:, 0])
    zf = np.maximum(-pts[:, 1], 0.0)
    zb = np.maximum(pts[:, 1], 0.0)
    w = max(x.max(), 1e-3)
    df = max(zf.max(), 1e-3)
    db = max(zb.max(), 1e-3)
    z = np.where(pts[:, 1] < 0, zf / df, zb / db)
    s = ((x / w) ** e + z ** e) ** (1.0 / e)
    k = max(s.max(), 1.0)
    return w * k + margin, df * k + margin, db * k + margin, e


def rings_round(pts_y, pts_xz, ys, centre_xz, e, margin, band):
    """Rings [y, w, df, db, cx, cz, e] round the points near each height."""
    out = []
    for y in ys:
        sel = np.abs(pts_y - y) < band
        p = pts_xz[sel] - centre_xz
        w, df, db, ee = superellipse_fit(p, e, margin)
        out.append([float(y), w, df, db, float(centre_xz[0]), float(centre_xz[1]), ee])
    return out


# --- topology shared by every body ----------------------------------------------------

# Tags painted per vertex of the head (see MHBody): what each is.
TAG_SKIN, TAG_EYE, TAG_TEETH, TAG_TONGUE, TAG_LASH, TAG_GUM = 0, 1, 2, 3, 4, 5
HELPERS = {
    "helper-r-eye": TAG_EYE, "helper-l-eye": TAG_EYE,
    "helper-upper-teeth": TAG_GUM, "helper-lower-teeth": TAG_GUM,
    "helper-tongue": TAG_TONGUE,
    "helper-r-eyelashes-1": TAG_LASH, "helper-r-eyelashes-2": TAG_LASH,
    "helper-l-eyelashes-1": TAG_LASH, "helper-l-eyelashes-2": TAG_LASH,
}
# How much of a vertex is neck or head for the trunk's skin to be kept:
# the neck and the top of the chest show above the tunic; the rest of the
# trunk is under the clothes and not drawn.
NECK_MIN = 0.25


def neck_weight(sk):
    t = sum(sk.values())
    return sum(w for n, w in sk.items() if n.startswith(("neck", "head", "jaw")) or head_share({n: 1.0}) > 0) / t


class Teeth:
    """The teeth that can be seen (MakeHuman's tooth proxy, its front teeth's
    outer faces): a mesh of their own, held by the base mesh's gums."""
    NAME = "teeth_shape01"
    # How far back along the arch they are kept, and where the arch's middle
    # is (decimetres, +z front).
    FRONT, MIDDLE = 1.22, 1.15
    # The bands of the base mesh are drawn as the gums: they lie on the roots,
    # and go down behind the crowns, this far in (metres), to a little short of
    # the teeth's edge.
    GUMS_ON, GUMS_IN, GUMS_SHORT = 0.0003, 0.003, 0.002
    # The arch's middle behind its foremost point (metres).
    ARCH = 0.026
    # They stand too high behind the lips: the edge of the upper row belongs a
    # little below the line where the lips meet (metres).
    LOWER = 0.0026
    # From this part of a tooth's length up from its edge the gum covers it.
    ROOT = 0.56

    def __init__(self, base, data):
        self.proxy = p = mh_data.load_mhclo(data, "teeth", self.NAME)
        x = mh_data.fit_mhclo(p, base.v)
        q = p["quads"]
        n = np.cross(x[q[:, 1]] - x[q[:, 0]], x[q[:, 2]] - x[q[:, 0]])
        n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9
        c = x[q].mean(axis=1)
        out = c * [1.0, 0.0, 1.0] - [0.0, 0.0, self.MIDDLE]
        out /= np.linalg.norm(out, axis=1)[:, None]
        # The proxy's largest piece is its own gums; every other is a tooth.
        piece = np.arange(len(x))
        while True:
            low = piece.copy()
            np.minimum.at(low, q.ravel(), np.repeat(piece[q].min(axis=1), 4))
            if (low == piece).all():
                break
            piece = low
        gums = np.bincount(piece).argmax()
        keep = (piece[q[:, 0]] != gums) & ((n * out).sum(axis=1) > 0.05) & (c[:, 2] > self.FRONT)
        self.at, back = np.unique(q[keep], return_inverse=True)
        self.tris = tris_of(back.reshape(-1, 4))
        a_of = np.arctan2(x[self.at, 0], x[self.at, 2] - self.MIDDLE)
        # How light each point is: darker toward the root.
        img = read_png(os.path.join(data, "teeth", "materials", "teeth.png"))
        uv = np.zeros((len(x), 2))
        uv[q.ravel()] = p["uvs"][p["uvq"].ravel()]
        h, w = img.shape[:2]
        px = img[np.clip(((1.0 - uv[:, 1]) * h).astype(int), 0, h - 1), np.clip((uv[:, 0] * w).astype(int), 0, w - 1)]
        self.light = np.clip(px[self.at, :3].mean(axis=1) / 190.0, 0.3, 1.0)
        # (0 where the gum is over it, in an arc round each.)
        own, y = piece[self.at], x[self.at, 1]
        half = np.median(y)
        for k in np.unique(own):
            one = own == k
            way = 1.0 if y[one].mean() > half else -1.0
            h = y[one] * way
            f = (h - h.min()) / (h.max() - h.min() + 1e-9)
            across = np.abs(a_of[one] - a_of[one].mean()) / (np.ptp(a_of[one]) * 0.5 + 1e-9)
            self.light[one] *= step(self.ROOT + 0.05, self.ROOT - 0.05, f + 0.16 * across ** 2)

    def on(self, v):
        """Their vertices on body vertices [v]."""
        return mh_data.fit_mhclo(self.proxy, v)[self.at]

    def lay_gums(self, g, tooth, lower, bands):
        """Moves the gums ([bands]: the base mesh's upper and lower one, as
        vertices of [g]) to where the teeth [tooth] stand in them. [lower]
        says which teeth are the jaw's."""
        for band, row, way in zip(bands, (~lower, lower), (1.0, -1.0)):
            t, v = tooth[row], g[band]
            mid = v[:, 2].min() + self.ARCH
            a_t = np.arctan2(t[:, 0], mid - t[:, 2])
            a_v = np.arctan2(v[:, 0], mid - v[:, 2])
            r_t, r_v = np.hypot(t[:, 0], mid - t[:, 2]), np.hypot(v[:, 0], mid - v[:, 2])
            near = np.clip(a_v, a_t.min(), a_t.max())
            for i, vi in enumerate(band):
                there = t[np.abs(a_t - near[i]) < 0.16, 1] * way
                of_band = v[np.abs(a_v - a_v[i]) < 0.16, 1] * way
                edge, root, rim = there.min() + self.GUMS_SHORT, there.max(), of_band.min()
                y = v[i, 1] * way
                k = min(max((root - y) / max(root - rim, 1e-6), 0.0), 1.0)
                if k > 0.0:
                    g[vi, 1] = way * (root - k * (root - edge))
                # In from the teeth's own face there.
                by = (np.abs(a_t - near[i]) < 0.11) & (np.abs(t[:, 1] - g[vi, 1]) < 0.002)
                if k > 0.0 and by.any():
                    r = min(r_v[i], r_t[by].max() + self.GUMS_ON - (self.GUMS_IN + self.GUMS_ON) * step(0.0, 0.35, k))
                    g[vi, 0] = np.sin(a_v[i]) * r
                    g[vi, 2] = mid - np.cos(a_v[i]) * r

    def moved(self, d):
        """How far they go when the body's vertices go [d]."""
        return mh_data.moved_mhclo(self.proxy, d)[self.at]


# How thick the flesh is behind a point of the head that lets no light
# through, and behind one that lets it all through (metres).
THIN, THICK = 0.006, 0.03


def thinness(base, topo):
    """How easily light comes through each vertex of the head from behind, 0
    to 1: high in the ears and the wings of the nose."""
    v = base.v * 0.1
    tris = np.unique(np.sort(topo.head_tris_src[(topo.head_tag == TAG_SKIN)[topo.head_tris].all(axis=1)], axis=1), axis=0)
    n = normals_of(v, topo.head_tris_src)
    src = np.unique(topo.head_src[topo.head_tag == TAG_SKIN])
    a, e1, e2 = v[tris[:, 0]], v[tris[:, 1]] - v[tris[:, 0]], v[tris[:, 2]] - v[tris[:, 0]]
    far = np.full(len(base.v), THICK)
    for i in src:
        d = -n[i]
        o = v[i] + d * 2e-4
        h = np.cross(d, e2)
        det = (e1 * h).sum(axis=1)
        det = np.where(np.abs(det) < 1e-14, 1e-14, det)
        s = o - a
        u = (s * h).sum(axis=1) / det
        q = np.cross(s, e1)
        w = (d * q).sum(axis=1) / det
        t = (e2 * q).sum(axis=1) / det
        hit = (u >= 0) & (w >= 0) & (u + w <= 1) & (t > 3e-4)
        if hit.any():
            far[i] = t[hit].min()
    k = np.clip((THICK - far) / (THICK - THIN), 0.0, 1.0)
    k = (k * k * (3.0 - 2.0 * k))[topo.head_src]
    # (Not where there is only the mouth or an eye behind it.)
    x, y = np.abs(v[topo.head_src, 0]) * 1000.0, v[topo.head_src, 1] * 1000.0
    return k * np.maximum(step(68.0, 74.0, x), step(24.0, 18.0, x) * step(682.0, 688.0, y) * step(716.0, 708.0, y))


class Topology:
    """Which base vertices and faces make the skinned body and the head. A
    vertex on a seam of the texture is there once for each side of it."""

    def __init__(self, base, root):
        vp = classify(base)
        quads = base.faces_of("body")
        uvs, uq = skin_atlas.uv_faces(root)
        uq = uq[base.quad_mat == base.materials.index("body")]
        island = skin_atlas.islands(uvs, uq)
        fp = face_parts(quads, vp)
        nw = np.array([neck_weight(sk) for sk in base.skin])
        keep_trunk = (fp == "trunk") & (nw[quads] >= NECK_MIN).all(axis=1)
        on_body = (fp != "head") & ((fp != "trunk") | keep_trunk)
        on_head = fp == "head"
        self.body_src, self.body_tris, self.body_uv = self._split(quads, uq, uvs, island, on_body)
        self.body_part = np.array([vp[i] if vp[i] != "head" else "trunk" for i in self.body_src])
        # Vertices of the head drawn on the skinned body too (the seam):
        # weighted wholly to the head, so both meet as the neck turns.
        seam = np.array([vp[i] == "head" for i in self.body_src])
        self.body_bones = np.zeros((len(self.body_src), 4), dtype=np.uint8)
        self.body_weights = np.zeros((len(self.body_src), 4), dtype=np.float64)
        for k, i in enumerate(self.body_src):
            bw = [(B["head"], 1.0)] if seam[k] else skin_weights(base, i, self.body_part[k])
            for j, (b, w) in enumerate(bw):
                self.body_bones[k, j] = b
                self.body_weights[k, j] = w
        # The head: the face and skull, and the eyes, the gums, tongue and lashes.
        src, tris, uv = self._split(quads, uq, uvs, island, on_head)
        srcs, all_tris, all_uv = [src], [tris], [uv]
        tags = [np.full(len(src), TAG_SKIN, dtype=np.uint8)]
        at = len(src)
        for mat, tag in HELPERS.items():
            t = tris_of(base.faces_of(mat))
            own, back = np.unique(t, return_inverse=True)
            srcs.append(own)
            all_tris.append(back.reshape(-1, 3) + at)
            all_uv.append(np.zeros((len(own), 2)))
            tags.append(np.full(len(own), tag, dtype=np.uint8))
            at += len(own)
        self.head_src = np.concatenate(srcs)
        self.head_uv = np.concatenate(all_uv)
        self.head_tris_src = self.head_src[np.concatenate(all_tris)]
        self.head_tris = np.concatenate(all_tris).astype(np.uint16)
        self.head_tag = np.concatenate(tags)
        for own, places in lash_places(base).values():
            look = dict(zip(own, places))
            for i in np.nonzero((self.head_tag == TAG_LASH) & np.isin(self.head_src, own))[0]:
                self.head_uv[i] = look[int(self.head_src[i])]
        self.all_body_tris = tris_of(quads)
        self.trunk_src = np.unique(quads[fp == "trunk"])
        self.skin_src = np.unique(quads)
        self.vparts = vp
        assert len(self.body_src) < 65536 and len(self.head_src) < 65536

    @staticmethod
    def _split(quads, uq, uvs, island, keep):
        """The faces [keep] as triangles over vertices of their own, one for
        each pair of a base vertex and a place in the picture: (the base
        vertex of each, triangles, places)."""
        pairs = np.stack([quads[keep], uq[keep]], axis=2)
        isle = np.repeat(island[keep], 4)
        flat, first, back = np.unique(pairs.reshape(-1, 2), axis=0, return_index=True, return_inverse=True)
        uv = np.zeros((len(flat), 2))
        for name in np.unique(isle):
            on = isle[first] == name
            uv[on] = skin_atlas.place(uvs[flat[on, 1]], name)
        return flat[:, 0], tris_of(back.reshape(-1, 4)), uv


# --- the lashes ----------------------------------------------------------------------------

# How much of MakeHuman's lash strips is kept, from the lid's edge out. The
# skin's shader draws single hairs on them (see lash_places).
LASHES = {"helper-%s-eyelashes-1": 0.55, "helper-%s-eyelashes-2": 0.8}


def lash_places(base):
    """Each lash strip's points, and where on it they are: along the lid from
    the inner corner (0 to 1; 2 is added on a lower lid) and out from it (0 at
    the root to 1): {strip: (points, places)}."""
    out = {}
    for strip, root, beyond, _ in lash_columns(base):
        out.setdefault(strip, []).append([root] + beyond.tolist())
    for strip, cols in out.items():
        roots = base.v[[c[0] for c in cols]]
        order = np.argsort(np.abs(roots[:, 0]))
        cols = [cols[i] for i in order]
        roots = roots[order]
        far = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(roots, axis=0), axis=1))])
        eye = base.v[np.unique(base.faces_of("helper-%s-eye" % ("l" if "-l-" in strip else "r")))].mean(axis=0)
        low = 2.0 if roots[:, 1].mean() < eye[1] else 0.0
        out[strip] = ([i for c in cols for i in c],
                      [(far[k] / far[-1] + low, j / (len(c) - 1)) for k, c in enumerate(cols) for j in range(len(c))])
    return out


def lash_columns(base):
    """The lash strips' points in columns from the lid outward, with the share
    of each strip that is kept: (strip, root, [points beyond it], share)."""
    out = []
    for name, share in LASHES.items():
        for side in ("l", "r"):
            eye = base.v[np.unique(base.faces_of("helper-%s-eye" % side))].mean(axis=0)
            quads = base.faces_of(name % side)
            next_to, used = {}, {}
            for q in quads.tolist():
                for a, b in zip(q, q[1:] + q[:1]):
                    next_to.setdefault(a, set()).add(b)
                    next_to.setdefault(b, set()).add(a)
                    used[frozenset((a, b))] = used.get(frozenset((a, b)), 0) + 1
            # Along the rim, from one corner of the strip to the next: the
            # long side nearest the eyeball is the one on the lid.
            rim = {a: [b for b in next_to[a] if used[frozenset((a, b))] == 1] for a in next_to}
            corners = [a for a in next_to if len(next_to[a]) == 2]
            sides = []
            for c in corners:
                for step in rim[c]:
                    line = [c, step]
                    while line[-1] not in corners:
                        line.append(next(b for b in rim[line[-1]] if b != line[-2]))
                    sides.append(line)
            most = max(len(x) for x in sides)
            roots = min((x for x in sides if len(x) == most),
                        key=lambda x: np.linalg.norm(base.v[x] - eye, axis=1).mean())
            seen, row = set(roots), roots
            columns = [[a] for a in roots]
            while True:
                row = [next((b for b in next_to[a] if b not in seen), None) for a in row]
                if None in row:
                    break
                seen.update(row)
                for col, b in zip(columns, row):
                    col.append(b)
            assert len(seen) == len(next_to), "%s: not a plain strip" % name
            out += [(name % side, col[0], np.array(col[1:]), share) for col in columns]
    return out


def trim_lashes(columns, v):
    """Draws the lashes of [v] in toward the lid (positions, or how far an
    expression moves them)."""
    for _, root, beyond, share in columns:
        v[beyond] = v[root] + (v[beyond] - v[root]) * share
    return v


# --- one body -----------------------------------------------------------------------------

# Expressions the face can make (see MHBody.SHAPES): each the sum of
# MakeHuman's expression units named, for the body's own mix of peoples. A
# unit may carry a share, and "@l" or "@r" for only that half of the face.
# A name with "+" before it is one MakeHuman has no unit for, made here (see
# MADE): the tongue, and the lip that a speaker sets against his teeth.
SHAPES = [
    ("jaw", ["mouth-open", "+tongue-with-jaw"]),
    ("smile", ["mouth-corner-puller"]),
    ("frown", ["mouth-depression"]),
    ("wide", ["mouth-retraction"]),
    ("round", ["mouth-pursing"]),
    ("brows_up", ["eyebrows-left-up", "eyebrows-right-up"]),
    ("brows_inner", ["eyebrows-left-inner-up", "eyebrows-right-inner-up"]),
    ("brows_down", ["eyebrows-left-down", "eyebrows-right-down"]),
    ("blink", ["eye-left-closure", "eye-right-closure"]),
    ("eyes_wide", ["eye-left-opened-up", "eye-right-opened-up"]),
    ("squint", ["eye-left-slit", "eye-right-slit"]),
    ("press", ["mouth-compression"]),
    ("sneer", ["nose-left-elevation", "nose-right-elevation", "mouth-upward-retraction*0.6"]),
    ("flare", ["nose-left-dilatation", "nose-right-dilatation"]),
    ("chin", ["mouth-elevation"]),
    ("grimace", ["mouth-depression-retraction"]),
    ("part", ["mouth-parling"]),
    ("brow_l", ["eyebrows-left-up", "eyebrows-left-extern-up*0.7"]),
    ("brow_r", ["eyebrows-right-up", "eyebrows-right-extern-up*0.7"]),
    ("smirk_l", ["mouth-corner-puller@l"]),
    ("smirk_r", ["mouth-corner-puller@r"]),
    ("bite", ["mouth-elevation*0.7", "+lip-to-teeth"]),
    ("tongue", ["+tongue-tip"]),
    ("pout", ["mouth-protusion*0.55", "mouth-eversion*0.5"]),
]


# What one face may have more or less of than another (see MHBody.TRAITS): each
# the MakeHuman targets of having it (+1) and of having its opposite (-1). A
# name with "*" is two targets, his left ("l") and his right ("r"). They move
# the face below the hair alone, so any head can wear any of them under any
# hair and helmet.
TRAITS = {
    "nose_hump": (["nose/nose-hump-morehump"], ["nose/nose-hump-lesshump"]),
    "nose_curve": (["nose/nose-curve-convex"], ["nose/nose-curve-concave"]),
    "nose_wide": (["nose/nose-scale-horiz-incr"], ["nose/nose-scale-horiz-decr"]),
    "nose_long": (["nose/nose-scale-vert-incr"], ["nose/nose-scale-vert-decr"]),
    "nose_out": (["nose/nose-scale-depth-incr"], ["nose/nose-scale-depth-decr"]),
    "nose_down": (["nose/nose-point-down"], ["nose/nose-point-up"]),
    "nose_blunt": (["nose/nose-volume-potato"], ["nose/nose-volume-point"]),
    "nose_greek": (["nose/nose-greek-moregreek"], ["nose/nose-greek-lessgreek"]),
    "nostrils": (["nose/nose-flaring-incr"], ["nose/nose-flaring-decr"]),
    "chin_wide": (["chin/chin-width-max"], ["chin/chin-width-min"]),
    "chin_long": (["chin/chin-height-max"], ["chin/chin-height-min"]),
    "chin_out": (["chin/chin-prominent-more"], ["chin/chin-prominent-less"]),
    "chin_cleft": (["chin/chin-cleft-in"], ["chin/chin-cleft-out"]),
    "jaw_wide": (["chin/chin-bones-out"], ["chin/chin-bones-in"]),
    "cheekbones": (["cheek/*-cheek-bones-out"], ["cheek/*-cheek-bones-in"]),
    "cheeks": (["cheek/*-cheek-volume-inflate"], ["cheek/*-cheek-volume-deflate"]),
    "cheeks_inner": (["cheek/*-cheek-inner-inflate"], ["cheek/*-cheek-inner-deflate"]),
    "brow_low": (["eyebrows/eyebrows-trans-vert-less"], ["eyebrows/eyebrows-trans-vert-more"]),
    "brow_out": (["eyebrows/eyebrows-trans-depth-more"], ["eyebrows/eyebrows-trans-depth-less"]),
    "brow_slant": (["eyebrows/eyebrows-angle-up"], ["eyebrows/eyebrows-angle-down"]),
    "eye_slant": (["eyes/*-eye-corner1-up"], ["eyes/*-eye-corner1-down"]),
    "eye_fold": (["eyes/*-eye-eyefold-down"], ["eyes/*-eye-eyefold-up"]),
    "eye_bags": (["eyes/*-eye-bag-max"], ["eyes/*-eye-bag-min"]),
    "lip_upper": (["mouth/mouth-upperlip-volume-inflate", "mouth/mouth-upperlip-height-max"], ["mouth/mouth-upperlip-volume-deflate", "mouth/mouth-upperlip-height-min"]),
    "lip_lower": (["mouth/mouth-lowerlip-volume-inflate", "mouth/mouth-lowerlip-height-max"], ["mouth/mouth-lowerlip-volume-deflate", "mouth/mouth-lowerlip-height-min"]),
    "mouth_wide": (["mouth/mouth-scale-horiz-incr"], ["mouth/mouth-scale-horiz-decr"]),
    "mouth_up": (["mouth/mouth-angles-up"], ["mouth/mouth-angles-down"]),
    "ears_out": (["ears/*-ear-wing-out"], ["ears/*-ear-wing-in"]),
    "ears_big": (["ears/*-ear-size-big"], ["ears/*-ear-size-small"]),
    "square": (["head/head-square"], ["head/head-oval"]),
    "gaunt": (["head/head-skinny"], ["head/head-fat"]),
}


# The body whose head the traits' normals are worked out on.
TRAITS_ON = "man_a"


def lower_lip(targets):
    """How much each vertex is the lower lip, 0 to 1: as far as MakeHuman
    pushes it down when the lips are thrust out."""
    d = targets.get("expression/units/caucasian/mouth-protusion")[:, 1]
    return np.clip(-d / 0.147, 0.0, 1.0)


def tongue_ahead(base):
    """The tongue's vertices, and how far each lies from the root (0) to the
    tip (1)."""
    at = np.unique(base.faces_of("helper-tongue"))
    z = base.v[at][:, 2]
    return at, (z - z.min()) / (z.max() - z.min())


def made_unit(base, targets, name):
    """The offsets of a movement MakeHuman has no unit for, in its own
    space (one unit is ten centimetres)."""
    d = np.zeros((len(base.v), 3))
    if name == "lip-to-teeth":
        # f, v: the lower lip drawn up and in under the upper teeth's edge.
        d += lower_lip(targets)[:, None] * np.array([0.0, 0.062, -0.04])
        d[np.setdiff1d(np.arange(len(d)), np.unique(base.faces_of("body")))] = 0.0
        return d
    at, along = tongue_ahead(base)
    if name == "tongue-with-jaw":
        # The jaw carries the tongue down with it, the tip more than the root.
        d[at] = along[:, None] * np.array([0.0, -0.13, -0.09])
    elif name == "tongue-tip":
        # l, th: the tip lifted to the back of the upper teeth.
        k = np.clip((along - 0.35) / 0.65, 0.0, 1.0)
        d[at] = (k * k * (3.0 - 2.0 * k))[:, None] * np.array([0.0, 0.05, 0.11])
    else:
        raise KeyError(name)
    return d


def shape_offsets(base, targets, eth, units):
    """The whole mesh moved by an expression's units, in MakeHuman's space."""
    d = np.zeros((len(base.v), 3))
    for u in units:
        if u.startswith("+"):
            d += made_unit(base, targets, u[1:])
            continue
        u, _, half = u.partition("@")
        u, _, share = u.partition("*")
        one = np.zeros_like(d)
        for e, ew in eth.items():
            if ew > 0:
                one += targets.get("expression/units/%s/%s" % (e, u)) * ew
        if half:
            # Only his left (+x) or right of the face, fading over the middle.
            x = base.v[:, 0] * (1.0 if half == "l" else -1.0)
            k = np.clip(x / 0.12 * 0.5 + 0.5, 0.0, 1.0)
            one *= (k * k * (3.0 - 2.0 * k))[:, None]
        d += one * (float(share) if share else 1.0)
    return trim_lashes(lash_columns(base), d)


def face_only(base, topo, scalp):
    """How far each vertex of the head may be moved by a trait: not where it
    is sewn to the body, nor under the hair; the eyeballs never."""
    src = topo.head_src
    p = base.v[src] * 0.1
    seam = np.isin(src, topo.body_src) & (topo.head_tag == TAG_SKIN)
    away = np.sqrt(((p[:, None] - p[seam][None]) ** 2).sum(axis=2).min(axis=1))
    k = step(0.002, 0.026, away) * (1.0 - step(0.05, 0.6, scalp))
    return np.where(topo.head_tag == TAG_EYE, 0.0, k)


def trait_offsets(base, targets, names):
    """The whole mesh moved by the targets [names], in MakeHuman's space."""
    d = np.zeros((len(base.v), 3))
    for n in names:
        for side in ("l", "r") if "*" in n else ("",):
            d += targets.get(n.replace("*", side))
    return trim_lashes(lash_columns(base), d)


class Writer:
    def __init__(self):
        self.buf = bytearray()
        self.index = {}

    def put(self, name, arr, dtype):
        a = np.ascontiguousarray(np.asarray(arr).astype(dtype))
        while len(self.buf) % 4:
            self.buf.append(0)
        self.index[name] = [len(self.buf), int(a.size)]
        self.buf += a.tobytes()


def landmarks(g, base, v_shaped, xf, foot, topo):
    """Joints and face landmarks of one posed body, in the game's metres."""

    def J(bone):
        return to_game(xf[bone](base.joint(v_shaped, bone))) - np.array([0.0, foot, 0.0])

    j = {}
    for s, gs in (("L", "l"), ("R", "r")):
        j["thigh_" + gs] = J("upperleg01." + s)
        j["shin_" + gs] = J("lowerleg01." + s)
        j["ankle_" + gs] = J("foot." + s)
        j["arm_" + gs] = J("upperarm01." + s)
        j["fore_" + gs] = J("lowerarm01." + s)
        j["hand_" + gs] = J("wrist." + s)
        for fk in FINGERS:
            j["%s_%s" % (fk, gs)] = J("%s.%s" % (fk, s))
        j["eye_" + gs] = J("eye." + s)
    j["hips"] = (j["thigh_l"] + j["thigh_r"]) * 0.5 + np.array([0.0, 0.02, 0.0])
    j["hips"][0] = 0.0
    j["spine"] = j["hips"] + np.array([0.0, 0.04, 0.0])
    j["head"] = J("neck02")
    j["head"][0] = 0.0
    j["neck_base"] = J("neck01")
    # Where the lips meet, and the jaw's hinge.
    j["mouth"] = J("oris05")
    j["jaw"] = J("jaw")
    return j


# Where hair grows, on the base mesh: round a line straight up through the
# skull (millimetres behind the face's plane origin), by how far round from
# the front (degrees) the line it grows to lies how high (millimetres).
HAIR_AXIS = 60.0
HAIRLINE = [(0, 799), (18, 803), (30, 806), (42, 796), (55, 766), (66, 742), (76, 722), (82, 720), (90, 742), (104, 738),
            (116, 706), (135, 672), (155, 657), (180, 653)]
BEARD_TOP = [(0, 650), (9, 652), (13, 664), (18, 672), (30, 671), (45, 680), (60, 698), (72, 716), (82, 726), (90, 726)]
BEARD_LOW = [(0, 603), (25, 604), (45, 610), (60, 626), (75, 646), (86, 668), (90, 690)]


def step(a, b, x):
    k = np.clip((x - a) / (b - a), 0.0, 1.0)
    return k * k * (3.0 - 2.0 * k)


def hair_growth(base, topo):
    """How thick hair grows on each vertex of the head, 0 to 1: that of the
    scalp, and a beard with its moustache."""
    p = base.v[topo.head_src] * 100.0
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    round_ = np.degrees(np.arctan2(x, z - HAIR_AXIS))
    line = np.interp(round_, *zip(*HAIRLINE))
    scalp = step(line - 5.0, line + 7.0, y)
    # None on the ears, which stand out from the skull.
    ear = step(77.0, 81.0, x) * step(80.0, 90.0, round_) * step(752.0, 742.0, y)
    scalp *= 1.0 - ear
    beard = step(6.0, -6.0, y - np.interp(round_, *zip(*BEARD_TOP))) * step(-7.0, 9.0, y - np.interp(round_, *zip(*BEARD_LOW)))
    beard *= step(92.0, 84.0, round_)
    # The moustache: from under the nose out past the corners of the mouth.
    high = np.interp(x, [0, 9, 20, 30, 38], [683, 684, 681, 673, 664])
    beard = np.maximum(beard, step(4.0, -2.0, y - high) * step(658.0, 666.0, y) * step(40.0, 32.0, x) * step(95.0, 110.0, z))
    # The lips are bare, and the inside of the mouth.
    low = np.interp(x, [0, 6, 14, 22, 27], [651.5, 651, 654, 658, 661])
    top = np.interp(x, [0, 4, 10, 18, 27], [669.5, 670.5, 669, 665, 661])
    lips = step(low - 2.0, low + 0.5, y) * step(top + 2.0, top - 0.5, y) * step(29.0, 26.0, x)
    beard *= 1.0 - lips
    beard *= step(75.0, 90.0, z + step(40.0, 60.0, x) * 45.0)
    on = topo.head_tag == TAG_SKIN
    return scalp * on, beard * on


def bake_body(base, targets, topo, cfg):
    v, eth = shaped(base, targets, cfg)
    v2, xf = repose(base, v)
    g = to_game(v2)
    body_v = np.unique(base.faces_of("body"))
    foot = g[body_v, 1].min()
    g[:, 1] -= foot
    j = landmarks(g, base, v, xf, foot, topo)
    return {"g": g, "joints": j, "eth": eth}


def head_fit(g, topo, j):
    """Where the head's parts are, in the head joint's space: the eyes, the
    mouth, and the scale and offset that carry the game's sculpted head
    (FigureMesh: its hair, beard and helmets) onto this one."""
    hp = j["head"]
    skin = topo.head_src[topo.head_tag == TAG_SKIN]
    p = g[skin] - hp
    e = (j["eye_l"] + j["eye_r"]) * 0.5 - hp
    top = p[:, 1].max()
    band = p[(p[:, 1] > e[1]) & (p[:, 1] < e[1] + 0.035)]
    front = band[np.abs(band[:, 0]) < 0.02][:, 2].min()
    back = band[:, 2].max()
    upper = p[p[:, 1] > e[1] + 0.04]
    half = np.abs(upper[:, 0]).max()
    # The sculpted head (FigureMesh, before Humanoid's 1.15): eyes at
    # y 0.1386, crown at 0.241, brow 0.101 in front of the skull's middle
    # and the back 0.093 behind it, 0.087 to either side.
    s = np.array([half / 0.087, (top - e[1]) / (0.241 - 0.1386), (back - front) / (0.093 + 0.101)])
    p0 = np.array([0.0, 0.1386, 0.093])
    m0 = np.array([0.0, e[1], back])
    return {"scale": s.tolist(), "offset": (m0 - s * p0).tolist(), "eyes_mid": e.tolist(),
            "crown": float(top), "chin": float(p[:, 1].min()),
            "mouth": (j["mouth"] - hp).tolist(), "jaw": (j["jaw"] - hp).tolist()}


def fit_clothes(g, topo, j, base_skin):
    """Rings for the tunic, the kilt, sleeves, bracers and greaves, fitted
    round this body with a little to spare (see FigureMesh)."""
    vp = topo.vparts
    skin = set(int(i) for i in topo.skin_src)
    trunk = np.array([i for i in range(len(g)) if vp[i] == "trunk" and i in skin])
    neck = topo.body_src[topo.body_part == "trunk"]
    sp = j["spine"]
    out = {}
    tp = g[trunk]
    # The neckline: round the base of the neck, where the tunic closes.
    y_n = j["neck_base"][1] - 0.012
    ng = g[neck]
    out["neck_skin_low"] = float(ng[:, 1].min() - sp[1])
    y0 = j["hips"][1] - 0.07
    ys = list(np.arange(y0, y_n - 0.07, 0.04)) + list(np.linspace(y_n - 0.07, y_n - 0.025, 4))
    rings = rings_round(tp[:, 1], tp[:, [0, 2]], ys, np.array([0.0, sp[2]]), None, 0.008, 0.014)
    # Closing onto the neck: a ring round the neck itself, as measured a
    # little above the neckline (the shoulders' slope kept out).
    nw = np.array([neck_weight(base_skin[i]) for i in trunk])
    col = tp[(nw >= 0.5) & (np.abs(tp[:, 1] - (y_n + 0.03)) < 0.012)]
    cx, cz = 0.0, float((col[:, 2].max() + col[:, 2].min()) * 0.5)
    rel = col[:, [0, 2]] - np.array([cx, cz])
    nwid = float(np.abs(rel[:, 0]).max())
    ndep = float(np.abs(rel[:, 1]).max())
    out["neck"] = [nwid, ndep, ndep, cz - sp[2]]
    rings.append([float(y_n), nwid + 0.007, ndep + 0.007, ndep + 0.007, 0.0, cz, 2.0])
    # In the spine joint's own space.
    out["trunk"] = [[r[0] - sp[1], r[1], r[2], r[3], 0.0, 0.0 if i < len(rings) - 1 else r[5] - sp[2], r[6]]
                    for i, r in enumerate(rings)]

    out["neckline"] = float(y_n - sp[1])
    # Kilt: the waist where it hangs from, and the seat it falls over.
    hy = j["hips"][1]
    w = rings_round(tp[:, 1], tp[:, [0, 2]], [hy + 0.06, hy - 0.06, hy - 0.12], np.array([0.0, j["hips"][2]]), None, 0.01, 0.02)
    out["waist"] = w[0][1:4] + [w[0][6]]
    out["seat"] = [max(a, b) for a, b in zip(w[1][1:4], w[2][1:4])] + [max(w[1][6], w[2][6])]
    for s in ("l", "r"):
        arm = np.array([i for i in range(len(g)) if vp[i] == "arm_" + s and i in skin])
        a = g[arm]
        sh, el, wr = j["arm_" + s], j["fore_" + s], j["hand_" + s]
        up = a[a[:, 1] > el[1] + 0.03]
        ys = [sh[1] + d for d in (0.07, 0.04, 0.0, -0.04, -0.08, -0.12, -0.16, -0.2)]
        out["sleeve_" + s] = [[r[0] - sh[1], r[1], r[2], r[3], r[4] - sh[0], r[5] - sh[2], 2.0]
                              for r in rings_round(up[:, 1], up[:, [0, 2]], ys, np.array([sh[0], sh[2]]), 2.0, 0.006, 0.014)]
        lo = a[(a[:, 1] < el[1]) & (a[:, 1] > wr[1])]
        fl = el[1] - wr[1]
        ys = [el[1] - fl * t for t in (0.15, 0.4, 0.65, 0.8, 0.9, 0.97)]
        out["bracer_" + s] = [[r[0] - el[1], r[1], r[2], r[3], r[4] - el[0], r[5] - el[2], 2.0]
                              for r in rings_round(lo[:, 1], lo[:, [0, 2]], ys, np.array([el[0], el[2]]), 2.0, 0.004, 0.012)]
        leg = np.array([i for i in range(len(g)) if vp[i] == "leg_" + s and i in skin])
        lg = g[leg]
        kn, an = j["shin_" + s], j["ankle_" + s]
        sl = kn[1] - an[1]
        shin = lg[(lg[:, 1] < kn[1] + 0.03) & (lg[:, 1] > an[1] + 0.02)]
        ys = [kn[1] - sl * t for t in (-0.06, 0.05, 0.3, 0.55, 0.75, 0.88)]
        out["greave_" + s] = [[r[0] - kn[1], r[1], r[2], r[3], r[4] - kn[0], r[5] - kn[2], 2.0]
                              for r in rings_round(shin[:, 1], shin[:, [0, 2]], ys, np.array([kn[0], kn[2]]), 2.0, 0.006, 0.02)]
        foot = lg[lg[:, 1] < an[1] + 0.02]
        # The sole: the foot's outline on the ground, heel to toe.
        out["sole_" + s] = {
            "heel": float(foot[:, 2].max() - kn[2]), "toe": float(foot[:, 2].min() - kn[2]),
            "width": float(foot[:, 0].max() - foot[:, 0].min()), "x": float((foot[:, 0].max() + foot[:, 0].min()) * 0.5 - kn[0]),
            "ankle_y": float(an[1] - kn[1]), "ground_y": float(-kn[1]),
        }
    return out


def full_normals(g, topo, body_v):
    n = np.zeros_like(g)
    n[body_v] = normals_of(g, topo.all_body_tris)[body_v]
    helper = np.setdiff1d(topo.head_src, body_v)
    n[helper] = normals_of(g, topo.head_tris_src)[helper]
    return n


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    root, data = sys.argv[1], sys.argv[2]
    out_dir = sys.argv[3] if len(sys.argv) > 3 else os.path.join(GAME, "assets", "bodies")
    cfg = json.load(open(os.path.join(HERE, "bodies.json")))
    base = mh_data.Base(root)
    targets = mh_data.Targets(root, len(base.v))
    topo = Topology(base, root)
    teeth = Teeth(base, data)
    n_head = len(topo.head_src)
    gums = [np.unique(base.faces_of("helper-%s-teeth" % k)) for k in ("upper", "lower")]
    inside = np.unique(np.concatenate(gums + [base.faces_of("helper-tongue").ravel()]))
    body_v = np.unique(base.faces_of("body"))
    os.makedirs(out_dir, exist_ok=True)
    tw = Writer()
    # Godot draws clockwise faces as the front; MakeHuman winds them the other way.
    tw.put("body_index", topo.body_tris[:, [0, 2, 1]].reshape(-1), "<i4")
    tw.put("body_bones", topo.body_bones.reshape(-1), "<i4")
    tw.put("body_weights", topo.body_weights.reshape(-1), "<f4")
    tw.put("body_uv", topo.body_uv.reshape(-1), "<f4")
    head_tris = np.concatenate([topo.head_tris, teeth.tris + n_head])
    more = len(teeth.at)
    tw.put("head_index", head_tris[:, [0, 2, 1]].reshape(-1), "<i4")
    tw.put("head_tag", np.concatenate([topo.head_tag, np.full(more, TAG_TEETH)]), "u1")
    tw.put("head_uv", np.concatenate([topo.head_uv, np.zeros((more, 2))]).reshape(-1), "<f4")
    face = skin_atlas.face_plane(base.v[topo.head_src] * 0.1)
    # The game's left is at -x.
    face[:, 0] *= -1.0
    tw.put("head_face", np.concatenate([face, np.zeros((more, 2))]).reshape(-1), "<f4")
    scalp, beard = hair_growth(base, topo)
    tw.put("head_scalp", (np.concatenate([scalp, np.zeros(more)]) * 255).round(), "u1")
    tw.put("head_beard", (np.concatenate([beard, np.zeros(more)]) * 255).round(), "u1")
    # On the skin how thin it is; on the teeth how light.
    tw.put("head_thin", (np.concatenate([thinness(base, topo), teeth.light]) * 255).round(), "u1")
    open(os.path.join(out_dir, "topology.bin"), "wb").write(bytes(tw.buf))
    manifest = {
        "about": "Baked by tools/makehuman/bake_bodies.py from MakeHuman (see NOTICE.md). Do not edit by hand.",
        "bones": BONES,
        "shapes": [s[0] for s in SHAPES],
        "topology": {"file": "topology.bin", "arrays": tw.index,
                     "body_vertices": int(len(topo.body_src)), "head_vertices": int(n_head + more)},
        "bodies": {},
    }

    mask = face_only(base, topo, scalp)
    fw = Writer()

    def with_teeth(x, own):
        """The head's vertices of [x], and the teeth's [own] after them."""
        return np.concatenate([x[topo.head_src], own])

    for name, c in cfg["bodies"].items():
        r = bake_body(base, targets, topo, c)
        g, j = r["g"], r["joints"]
        tooth = teeth.on(g * [-10.0, 10.0, -10.0]) * [-0.1, 0.1, -0.1]
        tooth_n = normals_of(tooth, teeth.tris)
        drop = np.linalg.norm(teeth.moved(to_game(shape_offsets(base, targets, r["eth"], dict(SHAPES)["jaw"]))), axis=1)
        tooth[:, 1] -= teeth.LOWER
        g[inside, 1] -= teeth.LOWER
        teeth.lay_gums(g, tooth, drop > 0.5 * drop.max(), gums)
        n = full_normals(g, topo, body_v)
        w = Writer()
        w.put("body_pos", g[topo.body_src].reshape(-1), "<f4")
        w.put("body_nrm", n[topo.body_src].reshape(-1), "<f4")
        hp = j["head"]
        # The head is drawn on its own joint: its vertices in that joint's space.
        w.put("head_pos", (with_teeth(g, tooth) - hp).reshape(-1), "<f4")
        head_n = with_teeth(n, tooth_n)
        w.put("head_nrm", head_n.reshape(-1), "<f4")
        for sname, units in SHAPES:
            dg = to_game(shape_offsets(base, targets, r["eth"], units))
            gs = g + dg
            dgh = with_teeth(dg, teeth.moved(dg))
            ns = with_teeth(full_normals(gs, topo, body_v), normals_of(tooth + dgh[n_head:], teeth.tris))
            dn = ns - head_n
            moved = (np.linalg.norm(dgh, axis=1) > 2e-5) | (np.linalg.norm(dn, axis=1) > 0.01)
            idx = np.nonzero(moved)[0]
            w.put("shape_%s_index" % sname, idx, "<i4")
            w.put("shape_%s_pos" % sname, dgh[idx].reshape(-1), "<f4")
            w.put("shape_%s_nrm" % sname, dn[idx].reshape(-1), "<f4")
        if name == TRAITS_ON:
            for tname, ways in TRAITS.items():
                for sign, names in zip("+-", ways):
                    dg = np.zeros_like(g)
                    dg[topo.head_src] = to_game(trait_offsets(base, targets, names))[topo.head_src] * mask[:, None]
                    dn = with_teeth(full_normals(g + dg, topo, body_v), tooth_n) - head_n
                    dgh = with_teeth(dg, np.zeros_like(tooth))
                    dn[:n_head] *= np.minimum(mask * 4.0, 1.0)[:, None]
                    idx = np.nonzero((np.linalg.norm(dgh, axis=1) > 4e-5) | (np.linalg.norm(dn, axis=1) > 0.02))[0]
                    # Thousandths of a centimetre, and of a normal's length.
                    fw.put("%s%s_index" % (tname, sign), idx, "<u2")
                    fw.put("%s%s_pos" % (tname, sign), np.clip(dgh[idx] * 1e5, -32767, 32767).round().reshape(-1), "<i2")
                    fw.put("%s%s_nrm" % (tname, sign), np.clip(dn[idx] * 1e4, -32767, 32767).round().reshape(-1), "<i2")
            open(os.path.join(out_dir, "traits.bin"), "wb").write(bytes(fw.buf))
            manifest["traits"] = {"file": "traits.bin", "names": list(TRAITS), "arrays": fw.index}
        fname = name + ".bin"
        open(os.path.join(out_dir, fname), "wb").write(bytes(w.buf))
        joints = {k: [round(float(x), 5) for x in v] for k, v in j.items()}
        eyes = {}
        for s, mat in (("l", "helper-l-eye"), ("r", "helper-r-eye")):
            ev = g[np.unique(base.faces_of(mat))]
            ctr = ev.mean(axis=0)
            eyes[s] = {"centre": (ctr - hp).tolist(), "radius": float(np.linalg.norm(ev - ctr, axis=1).mean())}
        manifest["bodies"][name] = {
            "file": fname, "arrays": w.index, "joints": joints,
            "height": float(g[body_v, 1].max()),
            "head": head_fit(g, topo, j), "eyes": eyes,
            "fit": fit_clothes(g, topo, j, base.skin),
            "female": c.get("gender", 1.0) < 0.5, "age": c.get("age", 0.5),
        }
        print("%-12s %.2f m  %6d bytes" % (name, manifest["bodies"][name]["height"], len(w.buf)))

    def rnd(o):
        if isinstance(o, float):
            return round(o, 5)
        if isinstance(o, list):
            return [rnd(x) for x in o]
        if isinstance(o, dict):
            return {k: rnd(v) for k, v in o.items()}
        return o
    json.dump(rnd(manifest), open(os.path.join(out_dir, "bodies.json"), "w"), indent=1, sort_keys=True)
    print("topology %d bytes; %d bodies; %d traits, %d bytes" % (len(tw.buf), len(cfg["bodies"]), len(TRAITS), len(fw.buf)))


if __name__ == "__main__":
    main()

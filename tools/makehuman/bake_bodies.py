#!/usr/bin/env python3
"""Bakes the game's human bodies from MakeHuman's base mesh and targets.

Run with the makehuman-data package unpacked somewhere (its npm tarball):

    python3 -I tools/makehuman/bake_bodies.py <makehuman-data package dir> [out dir]

For each body in tools/makehuman/bodies.json it applies MakeHuman's macro
targets (sex, age, muscle, weight, height, proportions, the mix of
ethnicities) and any face or body targets named, stands the A-posed mesh
up straight with its arms down (the game's rest pose), maps its skin
weights onto the game's skeleton and writes:

    assets/bodies/topology.bin  faces, bones and weights, shared by all
    assets/bodies/<body>.bin    positions, normals, paint and the face's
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
TAG_SKIN, TAG_EYE, TAG_TEETH, TAG_TONGUE, TAG_LASH, TAG_CAVITY = 0, 1, 2, 3, 4, 5
HELPERS = {
    "helper-r-eye": TAG_EYE, "helper-l-eye": TAG_EYE,
    "helper-upper-teeth": TAG_TEETH, "helper-lower-teeth": TAG_TEETH,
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


def brow_density(root, n):
    """How much eyebrow lies over each base vertex (0-1): from the
    eyebrow proxy, whose every vertex is fixed to three of the body's."""
    p = mh_data.load_proxy(root, "eyebrows", "eyebrow001")
    d = np.zeros(n)
    for ref, w in zip(p["ref"], p["w"]):
        for r, k in zip(ref, w):
            d[r] += max(k, 0.0)
    return np.clip(d / max(np.percentile(d[d > 0], 70), 1e-6), 0.0, 1.0)


class Topology:
    """Which base vertices and faces make the skinned body and the head."""

    def __init__(self, base):
        vp = classify(base)
        quads = base.faces_of("body")
        fp = face_parts(quads, vp)
        nw = np.array([neck_weight(sk) for sk in base.skin])
        keep_trunk = (fp == "trunk") & (nw[quads] >= NECK_MIN).all(axis=1)
        body_q = quads[(fp != "head") & ((fp != "trunk") | keep_trunk)]
        head_q = quads[fp == "head"]
        self.body_tris_src = tris_of(body_q)
        self.body_src = np.unique(self.body_tris_src)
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
        remap = {int(s): k for k, s in enumerate(self.body_src)}
        self.body_tris = np.vectorize(remap.get)(self.body_tris_src).astype(np.uint16)
        # The head: the face and skull, and the eyes, teeth, tongue and lashes.
        head_t = [tris_of(head_q)]
        tags_by_src = {}
        for mat, tag in HELPERS.items():
            hq = base.faces_of(mat)
            head_t.append(tris_of(hq))
            for i in np.unique(hq):
                tags_by_src[int(i)] = tag
        self.head_tris_src = np.concatenate(head_t)
        self.head_src = np.unique(self.head_tris_src)
        self.head_tag = np.array([tags_by_src.get(int(i), TAG_SKIN) for i in self.head_src], dtype=np.uint8)
        remap = {int(s): k for k, s in enumerate(self.head_src)}
        self.head_tris = np.vectorize(remap.get)(self.head_tris_src).astype(np.uint16)
        self.all_body_tris = tris_of(quads)
        self.trunk_src = np.unique(quads[fp == "trunk"])
        self.skin_src = np.unique(quads)
        self.vparts = vp
        assert len(self.body_src) < 65536 and len(self.head_src) < 65536


# --- the lashes ----------------------------------------------------------------------------

# How much of MakeHuman's lash strips is kept, from the lid's edge out: they
# are five millimetres wide and meant to carry a picture of single hairs.
# Drawn whole, as here, they must be the fine dark line that lashes make.
LASHES = {"helper-%s-eyelashes-1": 0.13, "helper-%s-eyelashes-2": 0.34}


def lash_columns(base):
    """The lash strips' points in columns from the lid outward, with the
    share of each strip that is kept: (root, [points beyond it], share)."""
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
            out += [(col[0], np.array(col[1:]), share) for col in columns]
    return out


def trim_lashes(columns, v):
    """Draws the lashes of [v] in toward the lid (positions, or how far an
    expression moves them)."""
    for root, beyond, share in columns:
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


# Skins painted on MakeHuman's bodies, by people and age (for lips, blush,
# the darker skin round the eyes): the per-vertex paint is taken from them.
SKINS = {
    ("caucasian", "young"): "young_caucasian_male/textures/young_lightskinned_male_diffuse.png",
    ("caucasian", "middleage"): "middleage_caucasian_male/textures/middleage_lightskinned_male_diffuse.png",
}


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


def bake_body(base, targets, topo, root, cfg, skin_cache):
    v, eth = shaped(base, targets, cfg)
    v2, xf = repose(base, v)
    g = to_game(v2)
    body_v = np.unique(base.faces_of("body"))
    foot = g[body_v, 1].min()
    g[:, 1] -= foot
    j = landmarks(g, base, v, xf, foot, topo)
    # Normals over the whole skin, so the seams between parts match.
    n = np.zeros_like(g)
    n_all = normals_of(g, topo.all_body_tris)
    n[body_v] = n_all[body_v]
    helper_v = np.setdiff1d(topo.head_src, body_v)
    if len(helper_v):
        ht = topo.head_tris_src
        hn = normals_of(g, ht)
        n[helper_v] = hn[helper_v]
    # Paint from MakeHuman's skin for this age.
    age = cfg.get("age", 0.5)
    key = ("caucasian", "middleage" if age > 0.62 else "young")
    paint = skin_cache.get(key)
    if paint is None:
        img = read_png(os.path.join(root, "public/data/skins", SKINS[key]))
        uv = skin_cache.setdefault("uv", vertex_uvs(root, len(base.v)))
        h, w, _ = img.shape
        px = np.clip((uv[:, 0] * (w - 1)).round().astype(int), 0, w - 1)
        py = np.clip(((1.0 - uv[:, 1]) * (h - 1)).round().astype(int), 0, h - 1)
        col = img[py, px]
        # Relative to the skin's middle tone: 1 is as the figure's own skin.
        ref = np.median(col[body_v], axis=0)
        # Softened: the painted texture's lashes and stubble would read as
        # soot round the eyes and on the jaw at the game's distances.
        paint = np.clip(1.0 + (col / ref - 1.0) * 0.6, 0.6, 1.6)
        skin_cache[key] = paint
    # Expressions, as offsets of the head's vertices and normals.
    shapes = []
    hs = topo.head_src
    head_n = n[hs]
    for name, units in SHAPES:
        dg = to_game(shape_offsets(base, targets, eth, units))[hs]
        moved = np.linalg.norm(dg, axis=1) > 2e-5
        gs = g.copy()
        gs[hs] += dg
        ns = normals_of(gs, topo.head_tris_src)[hs]
        dn = ns - head_n
        moved |= np.linalg.norm(dn, axis=1) > 0.01
        idx = np.nonzero(moved)[0]
        shapes.append((name, idx, dg[idx], dn[idx]))
    return {"g": g, "n": n, "paint": paint, "joints": j, "shapes": shapes, "eth": eth, "xf": xf, "v": v}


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
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    root = sys.argv[1]
    out_dir = sys.argv[2] if len(sys.argv) > 2 else os.path.join(GAME, "assets", "bodies")
    cfg = json.load(open(os.path.join(HERE, "bodies.json")))
    base = mh_data.Base(root)
    targets = mh_data.Targets(root, len(base.v))
    topo = Topology(base)
    body_v = np.unique(base.faces_of("body"))
    os.makedirs(out_dir, exist_ok=True)
    tw = Writer()
    # Godot draws clockwise faces as the front; MakeHuman winds them the other way.
    tw.put("body_index", topo.body_tris[:, [0, 2, 1]].reshape(-1), "<i4")
    tw.put("body_bones", topo.body_bones.reshape(-1), "<i4")
    tw.put("body_weights", topo.body_weights.reshape(-1), "<f4")
    tw.put("head_index", topo.head_tris[:, [0, 2, 1]].reshape(-1), "<i4")
    tw.put("head_tag", topo.head_tag, "u1")
    tw.put("head_brow", (brow_density(root, len(base.v))[topo.head_src] * 255).round(), "u1")
    open(os.path.join(out_dir, "topology.bin"), "wb").write(bytes(tw.buf))
    manifest = {
        "about": "Baked by tools/makehuman/bake_bodies.py from MakeHuman (see NOTICE.md). Do not edit by hand.",
        "bones": BONES,
        "shapes": [s[0] for s in SHAPES],
        "topology": {"file": "topology.bin", "arrays": tw.index,
                     "body_vertices": int(len(topo.body_src)), "head_vertices": int(len(topo.head_src))},
        "bodies": {},
    }
    skin_cache = {}
    for name, c in cfg["bodies"].items():
        r = bake_body(base, targets, topo, root, c, skin_cache)
        g, j = r["g"], r["joints"]
        n = full_normals(g, topo, body_v)
        w = Writer()
        w.put("body_pos", g[topo.body_src].reshape(-1), "<f4")
        w.put("body_nrm", n[topo.body_src].reshape(-1), "<f4")
        w.put("body_paint", (r["paint"][topo.body_src] * 127.5).clip(0, 255).reshape(-1), "u1")
        hp = j["head"]
        # The head is drawn on its own joint: its vertices in that joint's space.
        w.put("head_pos", (g[topo.head_src] - hp).reshape(-1), "<f4")
        w.put("head_nrm", n[topo.head_src].reshape(-1), "<f4")
        w.put("head_paint", (r["paint"][topo.head_src] * 127.5).clip(0, 255).reshape(-1), "u1")
        head_n = n[topo.head_src]
        for sname, units in SHAPES:
            dg = to_game(shape_offsets(base, targets, r["eth"], units))
            gs = g + dg
            ns = full_normals(gs, topo, body_v)[topo.head_src]
            dgh = dg[topo.head_src]
            dn = ns - head_n
            moved = (np.linalg.norm(dgh, axis=1) > 2e-5) | (np.linalg.norm(dn, axis=1) > 0.01)
            idx = np.nonzero(moved)[0]
            w.put("shape_%s_index" % sname, idx, "<i4")
            w.put("shape_%s_pos" % sname, dgh[idx].reshape(-1), "<f4")
            w.put("shape_%s_nrm" % sname, dn[idx].reshape(-1), "<f4")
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
    print("topology %d bytes; %d bodies" % (len(tw.buf), len(cfg["bodies"])))


if __name__ == "__main__":
    main()

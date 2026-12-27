"""Reads the MakeHuman base mesh, its skeleton and its targets (the
makehuman-data package) into numpy arrays. Used by bake_bodies.py; never
shipped with the game."""
import json
import os

import numpy as np

# Where things live inside the makehuman-data package.
MESH = "public/data/models/human_full_size.json"
TARGETS = "public/data/targets/targets.bin"
TARGET_LIST = "src/json/targets/target-list.json"
PROXIES = "public/data/proxies"


class Base:
    """The base mesh: vertices (decimetres, MakeHuman axes: +y up, +z front,
    .L at +x), faces as quads with a material each, skin weights by bone
    name, and the vertex groups whose centres place the joints."""

    def __init__(self, root):
        m = json.load(open(os.path.join(root, MESH)))
        self.v = np.array(m["vertices"], dtype=np.float64).reshape(-1, 3)
        self.materials = [mt.get("DbgName") for mt in m["materials"]]
        f = m["faces"]
        quads, mats = [], []
        i = 0
        while i < len(f):
            t = f[i]
            if t != 11:
                raise ValueError("unexpected face type %d at %d" % (t, i))
            quads.append(f[i + 1:i + 5])
            mats.append(f[i + 5])
            i += 10
        self.quads = np.array(quads, dtype=np.int64)
        self.quad_mat = np.array(mats, dtype=np.int64)
        names = [b["name"] for b in m["bones"]]
        ipv = m["influencesPerVertex"]
        si = np.array(m["skinIndices"], dtype=np.int64).reshape(-1, ipv)
        sw = np.array(m["skinWeights"], dtype=np.float64).reshape(-1, ipv)
        self.bone_names = sorted({n.replace("____head", "") for n in names if not n.endswith("____tail")})
        # Each vertex: its bones by name and the weights.
        self.skin = []
        for row_i, row_w in zip(si, sw):
            d = {}
            for b, w in zip(row_i, row_w):
                if w > 0.0:
                    nm = names[b].replace("____head", "")
                    d[nm] = d.get(nm, 0.0) + float(w)
            self.skin.append(d)
        self.joint_idx = {k: np.array(v, dtype=np.int64) for k, v in m["metadata"]["joint_pos_idxs"].items()}

    def faces_of(self, material):
        k = self.materials.index(material)
        return self.quads[self.quad_mat == k]

    def joint(self, v, bone, end="head"):
        return v[self.joint_idx["%s____%s" % (bone, end)]].mean(axis=0)


# Decimetres: a target that moves a point further than this is wrong there.
FAR = 15.0


class Targets:
    """Every target as int16 offsets (thousandths of a decimetre), in the
    order of their sorted paths, read lazily from the one dense file."""

    def __init__(self, root, n_verts):
        tl = json.load(open(os.path.join(root, TARGET_LIST)))["targets"]
        self.paths = sorted(tl.keys())
        self.index = {self.short(p): i for i, p in enumerate(self.paths)}
        self.data = np.memmap(os.path.join(root, TARGETS), dtype="<i2", mode="r").reshape(len(self.paths), n_verts, 3)
        # The makehuman-js loader's own check on the file.
        assert int(self.data[3].astype(np.int64).sum()) == 2952, "targets.bin is not the file expected"

    @staticmethod
    def short(path):
        return path.replace("data/targets/", "").replace(".target", "")

    def has(self, name):
        return name in self.index

    def get(self, name):
        d = self.data[self.index[name]].astype(np.float64) * 1e-3
        # One target of the package is broken: eyes/r-eye-bag-max throws the
        # lashes of both eyes two metres to the side. No other moves a point
        # further than FAR.
        d[np.abs(d).max(axis=1) > FAR] = 0.0
        return d

    def names(self, prefix):
        return [n for n in self.index if n.startswith(prefix)]


def load_proxy(root, kind, name):
    """A proxy (hair, eyes, eyebrows...): its own vertices are placed on the
    body by three reference vertices, barycentric weights and an offset."""
    d = json.load(open(os.path.join(root, PROXIES, kind, name, name + ".json")))
    f = d["faces"]
    quads = []
    i = 0
    while i < len(f):
        t = f[i]
        # three.js JSON 3: bit 0 quad, bit 1 material, bit 3 face-vertex uv.
        quad = t & 1
        n = 4 if quad else 3
        idx = f[i + 1:i + 1 + n]
        i += 1 + n
        if t & 2:
            i += 1
        uv = None
        if t & 8:
            uv = f[i:i + n]
            i += n
        if t & 16:
            i += 1
        if t & 32:
            i += n
        if t & 64:
            i += 1
        if t & 128:
            i += n
        quads.append((idx, uv))
    uvs = np.array(d["uvs"][0], dtype=np.float64).reshape(-1, 2) if d.get("uvs") and d["uvs"][0] else None
    return {
        "ref": np.array(d["ref_vIdxs"], dtype=np.int64),
        "w": np.array(d["weights"], dtype=np.float64),
        "off": np.array(d["offsets"], dtype=np.float64),
        "faces": quads,
        "uvs": uvs,
        "name": name,
        "license": d.get("metadata", {}).get("license", {}),
        "textures": os.path.join(root, PROXIES, kind, name, "textures"),
    }


def fit_proxy(p, v):
    """The proxy's vertices on body vertices [v] (as makehuman-js does)."""
    return (p["w"][:, :, None] * v[p["ref"]]).sum(axis=1) + p["off"]


def load_mhclo(data, kind, name):
    """A proxy as MakeHuman 1.1's own data has it (<data>/<kind>/<name>/):
    three reference vertices, weights and an offset for each of its vertices,
    what the offsets are measured by, its faces and their texture places."""
    base = os.path.join(data, *kind.split("/"), name, name)
    refs, w, off, scale, on = [], [], [], {}, False
    for line in open(base + ".mhclo"):
        t = line.split()
        if not t or t[0].startswith("#"):
            continue
        if t[0] in ("x_scale", "y_scale", "z_scale"):
            scale["xyz".index(t[0][0])] = (int(t[1]), int(t[2]), float(t[3]))
        elif t[0] == "verts":
            on = True
        elif on and t[0][0].isdigit():
            if len(t) >= 9:
                refs.append([int(x) for x in t[:3]])
                w.append([float(x) for x in t[3:6]])
                off.append([float(x) for x in t[6:9]])
            elif len(t) == 1:
                refs.append([int(t[0])] * 3)
                w.append([1.0, 0.0, 0.0])
                off.append([0.0, 0.0, 0.0])
        elif t[0] in ("weights", "delete_verts"):
            on = False
    z = np.load(base + ".npz", allow_pickle=False)
    return {"ref": np.array(refs), "w": np.array(w), "off": np.array(off), "scale": scale,
            "quads": z["fvert"].astype(np.int64), "uvq": z["fuvs"].astype(np.int64), "uvs": z["texco"].astype(np.float64)}


def fit_mhclo(p, v):
    """The vertices of proxy [p] on body vertices [v]."""
    k = np.array([abs(v[p["scale"][a][0], a] - v[p["scale"][a][1], a]) / p["scale"][a][2] if a in p["scale"] else 1.0
                  for a in range(3)])
    return (p["w"][:, :, None] * v[p["ref"]]).sum(axis=1) + p["off"] * k


def moved_mhclo(p, d):
    """How far the vertices of proxy [p] go when the body's go [d]."""
    return (p["w"][:, :, None] * d[p["ref"]]).sum(axis=1)

"""How MakeHuman's skin pictures are laid out for the game: where each island
of the body's texture layout goes in the game's own picture, and the plane the
folds and brows of a face are drawn on. Shared by bake_bodies.py (which gives
every vertex its place) and bake_skins.py (which cuts the pictures).

MakeHuman's pictures are 2048 x 2048 with half of them the trunk, which the
game's figures keep under their clothes. Here the head, hands and feet keep
(nearly) every pixel they have and the rest is small."""
import json
import os

import numpy as np

import mh_data

SOURCE = 2048
# The game's picture (width, height), pixels.
SIZE = (1536, 1376)
# Pixels kept round every island, so that no neighbour bleeds in.
MARGIN = 5
# Each island: a box it lies in (x0, y0, x1, y1, as shares of the picture, y
# down), then where the box's corner goes and how much smaller it is drawn.
ISLANDS = {
    "head": ((0.641, 0.182, 0.994, 0.851), (3, -3), 1.0),
    "hand_l": ((0.361, 0.803, 0.554, 0.988), (735, 1), 0.97),
    "hand_r": ((0.570, 0.804, 0.763, 0.989), (1133, 1), 0.97),
    "foot_l": ((0.023, 0.831, 0.191, 0.990), (735, 386), 0.9),
    "foot_r": ((0.198, 0.831, 0.366, 0.990), (1058, 386), 0.9),
    "ear_l": ((0.012, 0.367, 0.077, 0.453), (1384, 386), 1.0),
    "ear_r": ((0.086, 0.367, 0.151, 0.453), (1384, 576), 1.0),
    "mouth": ((0.758, 0.864, 0.924, 0.988), (735, 700), 0.9),
    "body": ((0.009, 0.026, 0.752, 0.862), (1054, 772), 0.31),
}

# The plane of the face: how far out from the middle (metres on MakeHuman's
# base mesh, the same for every body made from it) and from where to where up.
FACE_HALF = 0.096
FACE_LOW, FACE_HIGH = 0.610, 0.802


def uv_faces(root):
    """The base mesh's texture layout: (uvs with v up, four uv numbers a face)."""
    m = json.load(open(os.path.join(root, mh_data.MESH)))
    f = np.array(m["faces"], dtype=np.int64).reshape(-1, 10)
    return np.array(m["uvs"][0], dtype=np.float64).reshape(-1, 2), f[:, 6:10]


def islands(uvs, uq):
    """The name of the island each face [uq] of the body lies on: faces that
    hang together in the picture are one island, whatever boxes they cross
    (an arm of the body reaches into the corner of the head's)."""
    n = len(uvs)
    group = np.arange(n)
    while True:
        low = group[uq].min(axis=1)
        after = group.copy()
        np.minimum.at(after, uq.ravel(), np.repeat(low, 4))
        after = after[after]
        if (after == group).all():
            break
        group = after
    of = group[uq[:, 0]]
    out = np.full(len(uq), "", dtype=object)
    for g in np.unique(of):
        c = uvs[uq[of == g]].reshape(-1, 2) * [1.0, -1.0] + [0.0, 1.0]
        low, high = c.min(axis=0), c.max(axis=0)
        # The smallest box that holds all of it.
        for name, ((x0, y0, x1, y1), _, _) in sorted(ISLANDS.items(), key=lambda i: -(i[1][0][2] - i[1][0][0]) * (i[1][0][3] - i[1][0][1])):
            if low[0] > x0 - 0.0015 and low[1] > y0 - 0.0015 and high[0] < x1 + 0.0015 and high[1] < y1 + 0.0015:
                out[of == g] = name
    assert (out != "").all(), "a face lies on no island"
    return out


def place(uv, name):
    """Where points [uv] (v up) of island [name] are in the game's picture
    (shares of it, v down as Godot reads it)."""
    (x0, y0, _, _), (px, py), k = ISLANDS[name]
    x = px + MARGIN + (uv[:, 0] - x0) * SOURCE * k
    y = py + MARGIN + (1.0 - uv[:, 1] - y0) * SOURCE * k
    return np.stack([x / SIZE[0], y / SIZE[1]], axis=1)


def face_plane(v):
    """Points [v] of the base mesh (metres) on the plane of the face: across
    (-1 to 1, his left positive as MakeHuman has it) and down (0 to 1)."""
    return np.stack([v[:, 0] / FACE_HALF, (FACE_HIGH - v[:, 1]) / (FACE_HIGH - FACE_LOW)], axis=1)

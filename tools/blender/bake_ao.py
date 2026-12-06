#!/usr/bin/env python3
"""Bakes ambient occlusion onto the game's human bodies with Blender (Cycles).

Run with Blender's Python module (`pip install bpy`, the same program as
Blender itself) after tools/makehuman/bake_bodies.py:

    <python with bpy> -I tools/blender/bake_ao.py [game dir]

For every body in assets/bodies/bodies.json it rebuilds the meshes the game
draws (the skin: neck, arms with the hands, legs with the feet; and the head
with its eyes, teeth and tongue) and lets Cycles trace how much of the sky
each vertex sees: the folds of the ear, the nostrils, the eye sockets, the
corners of the lips, the gaps between the fingers and toes, the inside of
the mouth. Each limb is baked alone, as the game moves it alone, so an arm
hanging at the side darkens nothing on the hip. The lashes are left out
(fine hair cards, they would shade the lids like a hood) and get none.

Writes:

    assets/bodies/ao.bin   one byte per vertex: how occluded it is, 0 open
                           to the sky, 255 shut in
    assets/bodies/ao.json  where each body's arrays start, the settings,
                           and the MD5 of each body file it was baked from
                           (a test checks the bake is not stale)

Nothing random beyond Cycles' own seeded sampling (fixed here): the same
inputs and Blender version bake the same files.
"""
import hashlib
import json
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", ".."))
BODIES = os.path.join(GAME, "assets", "bodies")

# How far (m) a ray looks for something in the way. Long enough for the eye
# socket and the gap under the toes, short enough that a curved limb does not
# shade itself all over.
DISTANCE = 0.06
SAMPLES = 256
SEED = 0
# Head vertex tags (see MHBody): the lashes are not baked.
TAG_LASH = 4

# Which chain a game bone moves: each is baked alone.
def chain(bone):
    if bone in ("thigh_l", "shin_l"):
        return "leg_l"
    if bone in ("thigh_r", "shin_r"):
        return "leg_r"
    if bone.endswith("_l"):
        return "arm_l"
    if bone.endswith("_r"):
        return "arm_r"
    return "neck"


def array(buf, at, dtype, width):
    return np.frombuffer(buf, dtype=dtype, count=at[1], offset=at[0]).reshape(-1, width) if width > 1 \
        else np.frombuffer(buf, dtype=dtype, count=at[1], offset=at[0])


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.seed = SEED
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 4
    world = bpy.data.worlds.new("sky")
    scene.world = world
    world.light_settings.distance = DISTANCE
    scene.render.bake.target = "VERTEX_COLORS"
    scene.render.bake.margin = 0
    return scene


def bake_piece(pos, nrm, tris):
    """Ambient occlusion (1 open, 0 shut in) at each vertex of one piece."""
    used = np.unique(tris)
    remap = np.full(len(pos), -1, dtype=np.int64)
    remap[used] = np.arange(len(used))
    reset()
    mesh = bpy.data.meshes.new("piece")
    # Godot's triangles wind clockwise seen from the front, Blender's the
    # other way: turned round, or every face would look inward.
    mesh.from_pydata(pos[used].tolist(), [], remap[tris[:, ::-1]].tolist())
    mesh.update()
    mesh.shade_smooth()
    # The game's own normals (the bake traces from the shaded surface).
    mesh.normals_split_custom_set_from_vertices(nrm[used].tolist())
    ob = bpy.data.objects.new("piece", mesh)
    bpy.context.scene.collection.objects.link(ob)
    attr = mesh.color_attributes.new("ao", "FLOAT_COLOR", "POINT")
    mesh.color_attributes.active_color = attr
    mat = bpy.data.materials.new("plain")
    mesh.materials.append(mat)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.bake(type="AO")
    col = np.zeros(len(used) * 4, dtype=np.float32)
    attr.data.foreach_get("color", col)
    out = np.ones(len(pos), dtype=np.float32)
    out[used] = col.reshape(-1, 4)[:, 0]
    return out


def md5(path):
    with open(path, "rb") as f:
        return hashlib.md5(f.read()).hexdigest()


def main():
    man = json.load(open(os.path.join(BODIES, "bodies.json")))
    topo = man["topology"]
    ta = topo["arrays"]
    tb = open(os.path.join(BODIES, topo["file"]), "rb").read()
    names = man["bones"]
    body_tris = array(tb, ta["body_index"], "<i4", 3)
    bones = array(tb, ta["body_bones"], "<i4", 4)
    weights = array(tb, ta["body_weights"], "<f4", 4)
    top = bones[np.arange(len(bones)), np.argmax(weights, axis=1)]
    part = np.array([chain(names[b]) for b in top])
    tri_part = part[body_tris[:, 0]]
    head_tris = array(tb, ta["head_index"], "<i4", 3)
    tags = array(tb, ta["head_tag"], "u1", 1)
    lash = tags == TAG_LASH
    head_keep = head_tris[~(lash[head_tris].any(axis=1))]

    blob = bytearray()
    index = {}
    for body, info in man["bodies"].items():
        path = os.path.join(BODIES, info["file"])
        buf = open(path, "rb").read()
        a = info["arrays"]
        occ_body = np.zeros(topo["body_vertices"], dtype=np.float32)
        pos = array(buf, a["body_pos"], "<f4", 3)
        nrm = array(buf, a["body_nrm"], "<f4", 3)
        for p in sorted(set(part.tolist())):
            ao = bake_piece(pos, nrm, body_tris[tri_part == p])
            on = part == p
            occ_body[on] = 1.0 - ao[on]
        hpos = array(buf, a["head_pos"], "<f4", 3)
        hnrm = array(buf, a["head_nrm"], "<f4", 3)
        occ_head = 1.0 - bake_piece(hpos, hnrm, head_keep)
        occ_head[lash] = 0.0
        entry = {"source_md5": md5(path)}
        for name, occ in (("body_ao", occ_body), ("head_ao", occ_head)):
            entry[name] = [len(blob), len(occ)]
            blob += (np.clip(occ, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8).tobytes()
        index[body] = entry
        print("%s: skin %.3f, head %.3f mean occlusion" % (body, occ_body.mean(), occ_head.mean()), flush=True)
    with open(os.path.join(BODIES, "ao.bin"), "wb") as f:
        f.write(bytes(blob))
    about = {
        "about": "Baked by tools/blender/bake_ao.py with Blender %s (Cycles). Do not edit by hand." % bpy.app.version_string,
        "file": "ao.bin",
        "distance": DISTANCE,
        "samples": SAMPLES,
        "bodies": index,
    }
    with open(os.path.join(BODIES, "ao.json"), "w") as f:
        json.dump(about, f, indent=1, sort_keys=True)
        f.write("\n")


main()

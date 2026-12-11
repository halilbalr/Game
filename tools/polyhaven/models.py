"""Builds the Poly Haven photoscanned stones the world scatters.

    <python with bpy> -I tools/polyhaven/models.py [set ...]

Run with Blender's Python module (`pip install bpy`, as for
tools/blender/bake_ao.py) and Pillow. For each set in
tools/polyhaven/models.json (or only the sets named) it downloads the 1K
glTF of the Poly Haven model (https://polyhaven.com, CC0), keeps its finest
level of detail, reduces it to the set's triangle count and writes:

    assets/polyhaven/models/<set>/mesh.glb    the reduced mesh: normals, UVs
                                              and tangents, no material; Y up,
                                              its widest side across the
                                              ground 0.6 m (as the stone the
                                              game drew before), centred, set
                                              down to its waist (at least a
                                              fifth of its height below 0); a
                                              scan with a front (a face of
                                              rock) turned to face +Z
    assets/polyhaven/models/<set>/albedo.jpg  colour, at the set's size
    assets/polyhaven/models/<set>/normal.jpg  OpenGL normal map (at most 512,
                                              as the texture sets' are)
    assets/polyhaven/models/<set>/arm.jpg     occlusion, roughness, metal (512)
    assets/polyhaven/models.json              per set: asset, authors, role,
                                              triangles, size in metres and
                                              mean colour

The scan's own normal map is kept: Poly Haven's levels of detail share one,
and at the counts used here the stones keep their shape. Godot makes its own
coarser levels of detail on import. The same assets give the same files.
"""
import io
import json
import math
import os
import sys
import tempfile
import urllib.request

import bpy
import mathutils
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(GAME, "assets", "polyhaven", "models")
API = "https://api.polyhaven.com"
HEADERS = {"User-Agent": "odyssey-asset-fetch/1.0"}
ARM_SIZE = 512
NORMAL_SIZE = 512
# The widest side across the ground (m), and how deep a stone is set in it:
# down to its waist, the lowest height where it is WAIST as broad as at its
# broadest, so a rounded stone does not show the dark undercut of its
# underside as if it floated; never less than SUNK, nor more than SUNK_MAX, of
# its height.
FOOTPRINT = 0.6
SUNK = 0.2
SUNK_MAX = 0.45
WAIST = 0.85
SLICES = 24
# How one-sided (mean normal across the ground over the area) a scan must be
# to count as having a front.
FACING = 0.12

sys.path.insert(0, HERE)
from fetch import mean_linear  # noqa: E402  (the same mean the texture sets carry)


def _get(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=HEADERS), timeout=120) as r:
        return r.read()


def _download(asset: str, into: str) -> str:
    gltf = json.loads(_get(f"{API}/files/{asset}"))["gltf"]["1k"]["gltf"]
    path = os.path.join(into, asset + ".gltf")
    open(path, "wb").write(_get(gltf["url"]))
    for rel, v in gltf.get("include", {}).items():
        p = os.path.join(into, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, "wb").write(_get(v["url"]))
    return path


def _finest(objs: list) -> list:
    """The objects of the finest level of detail: LOD0, or all if none is named."""
    lod = [o for o in objs if "_LOD" in o.name]
    return [o for o in objs if "_LOD" not in o.name or o.name.endswith("_LOD0")] if lod else objs


def _area(points: list) -> float:
    """The area of the convex hull of the 2D points."""
    if len(points) < 3:
        return 0.0
    hull = [points[i] for i in mathutils.geometry.convex_hull_2d(points)]
    return abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(hull, hull[1:] + hull[:1]))) * 0.5


def _waist(me, lo: mathutils.Vector, hi: mathutils.Vector) -> float:
    """How deep, as a share of its height, the stone is set: to its waist."""
    tall = max(hi.z - lo.z, 1e-9)
    band = tall / SLICES
    areas = []
    for k in range(SLICES):
        z = lo.z + (k + 0.5) * band
        areas.append(_area([(v.co.x, v.co.y) for v in me.vertices if abs(v.co.z - z) <= band]))
    broadest = max(areas)
    k = next(k for k, a in enumerate(areas) if a >= WAIST * broadest)
    return min(max(k * band / tall, SUNK), SUNK_MAX)


def _reduce(path: str, tris: int, glb: str) -> dict:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # Merged: the glTF splits every vertex on a seam, and a reduction cannot
    # collapse across a split.
    bpy.ops.import_scene.gltf(filepath=path, merge_vertices=True)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    keep = _finest(meshes)
    for o in meshes:
        if o not in keep:
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in keep:
        o.select_set(True)
    bpy.context.view_layer.objects.active = keep[0]
    if len(keep) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    me = ob.data
    before = sum(len(p.vertices) - 2 for p in me.polygons)
    # The scan's split normals would not survive the reduction: smooth shading
    # and the normal map carry the surface instead.
    if me.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    if before > tris:
        mod = ob.modifiers.new("reduce", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = tris / before
        mod.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.shade_smooth()
    # A face of rock is scanned from the front only. Turn it about the
    # vertical so the way it faces (its area-weighted normal across the
    # ground) is Godot's +Z, which is Blender's -Y: the scatter then turns
    # that side downhill and buries the open back in the slope.
    lean = mathutils.Vector((0.0, 0.0))
    for p in me.polygons:
        lean += mathutils.Vector((p.normal.x, p.normal.y)) * p.area
    area = sum(p.area for p in me.polygons)
    facing = lean.length / max(area, 1e-9)
    if facing > FACING:
        turn = mathutils.Matrix.Rotation(math.atan2(-1.0, 0.0) - math.atan2(lean.y, lean.x), 4, "Z")
        me.transform(turn)
    # Blender is Z up: the ground is XY.
    lo = mathutils.Vector((min(v.co[i] for v in me.vertices) for i in range(3)))
    hi = mathutils.Vector((max(v.co[i] for v in me.vertices) for i in range(3)))
    real = hi - lo
    scale = FOOTPRINT / max(real.x, real.y)
    sunk = _waist(me, lo, hi)
    shift = mathutils.Vector(((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, lo.z + sunk * real.z))
    for v in me.vertices:
        v.co = (v.co - shift) * scale
    me.update()
    after = sum(len(p.vertices) - 2 for p in me.polygons)
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_materials="NONE",
                              export_normals=True, export_texcoords=True, export_tangents=True, export_yup=True,
                              export_animations=False, export_skins=False, export_morph=False)
    # Real size in Godot's axes (x, y up, z).
    return {"triangles": after, "scan_triangles": before, "size_m": [round(real.x, 3), round(real.z, 3), round(real.y, 3)],
            "front": facing > FACING, "facing": round(facing, 3), "sunk": round(sunk, 3)}


def _texture(src: str, dst: str, size: int) -> Image.Image:
    img = Image.open(src).convert("RGB")
    if img.size[0] != size:
        img = img.resize((size, size), Image.LANCZOS)
    img.save(dst, quality=92)
    return img


def build(name: str, spec: dict, info: dict, tmp: str) -> dict:
    asset = spec["id"]
    d = os.path.join(OUT, name)
    os.makedirs(d, exist_ok=True)
    work = os.path.join(tmp, asset)
    os.makedirs(work, exist_ok=True)
    gltf = _download(asset, work)
    made = _reduce(gltf, int(spec["tris"]), os.path.join(d, "mesh.glb"))
    tex = os.path.join(work, "textures")
    found = {k: next(os.path.join(tex, f) for f in os.listdir(tex) if k in f) for k in ("_diff_", "_nor_gl_", "_arm_")}
    size = int(spec["tex"])
    albedo = _texture(found["_diff_"], os.path.join(d, "albedo.jpg"), size)
    _texture(found["_nor_gl_"], os.path.join(d, "normal.jpg"), min(size, NORMAL_SIZE))
    _texture(found["_arm_"], os.path.join(d, "arm.jpg"), min(size, ARM_SIZE))
    made.update({
        "asset": asset,
        "name": info.get("name", asset),
        "authors": sorted(info.get("authors", {}).keys()),
        "url": f"https://polyhaven.com/a/{asset}",
        "role": spec["role"],
        "mean_albedo": mean_linear(albedo),
    })
    return made


def write_notice(models: dict) -> None:
    lines = [
        "# Poly Haven models",
        "",
        "The photoscanned stones in this folder come from Poly Haven",
        "(https://polyhaven.com) and are dedicated to the public domain under",
        "CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/). No credit",
        "is required; it is given here all the same. Reduced from the 1K glTF by",
        "`tools/polyhaven/models.py`.",
        "",
        "| Set | Poly Haven asset | Authors | Triangles (scan) |",
        "|---|---|---|---|",
    ]
    for name, m in models.items():
        lines.append(f"| `{name}` | [{m['name']}]({m['url']}) | {', '.join(m['authors'])} | {m['triangles']} ({m['scan_triangles']}) |")
    open(os.path.join(OUT, "NOTICE.md"), "w").write("\n".join(lines) + "\n")


def main(argv: list) -> int:
    wanted = json.load(open(os.path.join(HERE, "models.json")))
    wanted.pop("_doc", None)
    only = [a for a in argv if not a.startswith("-")]
    index = os.path.join(GAME, "assets", "polyhaven", "models.json")
    done = json.load(open(index)) if os.path.exists(index) else {}
    catalogue = json.loads(_get(f"{API}/assets?t=models"))
    with tempfile.TemporaryDirectory() as tmp:
        for name, spec in wanted.items():
            if only and name not in only:
                continue
            done[name] = build(name, spec, catalogue.get(spec["id"], {}), tmp)
            print(name, spec["id"], done[name]["scan_triangles"], "->", done[name]["triangles"], flush=True)
    done = {k: done[k] for k in wanted if k in done}
    json.dump(done, open(index, "w"), indent=1, sort_keys=True)
    write_notice(done)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

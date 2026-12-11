#!/usr/bin/env python3
"""Downloads the Poly Haven texture sets the world's materials are made of.

    python3 -I tools/polyhaven/fetch.py            download every set
    python3 -I tools/polyhaven/fetch.py --imports  set the import options
                                                   after Godot's first import

For each set in tools/polyhaven/sets.json it takes the 1K JPEG maps from
Poly Haven (https://polyhaven.com, CC0) and writes:

    assets/polyhaven/<set>/albedo.jpg   colour (1024 px)
    assets/polyhaven/<set>/normal.jpg   OpenGL normal map (halved to 512 px:
                                        a normal map takes twice a colour
                                        map's room on the graphics card, and
                                        the web build carries two copies)
    assets/polyhaven/<set>/arm.jpg      ambient occlusion, roughness, metal
                                        (halved to 512 px: they change slowly)
    assets/polyhaven/sets.json          per set: the asset, its authors, the
                                        metres one repeat covers and its mean
                                        colour, which the shaders divide by to
                                        keep the game's own palette

and assets/polyhaven/NOTICE.md. Needs Pillow. The same assets give the same
files; nothing random is used.

The maps are imported VRAM-compressed with mipmaps, the normal maps as
normal maps; run with --imports once Godot has written the .import files
(godot --headless --import), then import again.
"""
import io
import json
import os
import sys
import urllib.request

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(GAME, "assets", "polyhaven")
API = "https://api.polyhaven.com"
# Poly Haven's front refuses Python's default client name.
HEADERS = {"User-Agent": "odyssey-asset-fetch/1.0"}
ARM_SIZE = 512
NORMAL_SIZE = 512


def _get(url: str) -> bytes:
    with urllib.request.urlopen(urllib.request.Request(url, headers=HEADERS), timeout=60) as r:
        return r.read()


def _srgb_to_linear(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def mean_linear(img: Image.Image) -> list:
    """Mean colour of [img] in linear light, as the shader sees an sRGB texture."""
    small = img.convert("RGB").resize((64, 64), Image.BOX)
    lut = [_srgb_to_linear(i / 255.0) for i in range(256)]
    sums = [0.0, 0.0, 0.0]
    raw = small.tobytes()
    for i in range(0, len(raw), 3):
        for k in range(3):
            sums[k] += lut[raw[i + k]]
    n = 64 * 64
    return [round(s / n, 4) for s in sums]


def fetch_set(name: str, asset: str, info: dict) -> dict:
    files = json.loads(_get(f"{API}/files/{asset}"))
    d = os.path.join(OUT, name)
    os.makedirs(d, exist_ok=True)
    albedo = _get(files["Diffuse"]["1k"]["jpg"]["url"])
    open(os.path.join(d, "albedo.jpg"), "wb").write(albedo)
    normal = Image.open(io.BytesIO(_get(files["nor_gl"]["1k"]["jpg"]["url"]))).convert("RGB")
    normal.resize((NORMAL_SIZE, NORMAL_SIZE), Image.LANCZOS).save(os.path.join(d, "normal.jpg"), quality=92)
    arm = Image.open(io.BytesIO(_get(files["arm"]["1k"]["jpg"]["url"]))).convert("RGB")
    arm.resize((ARM_SIZE, ARM_SIZE), Image.LANCZOS).save(os.path.join(d, "arm.jpg"), quality=92)
    dims = info.get("dimensions") or [2000, 2000]
    return {
        "asset": asset,
        "name": info.get("name", asset),
        "authors": sorted(info.get("authors", {}).keys()),
        "url": f"https://polyhaven.com/a/{asset}",
        "size_m": round(float(dims[0]) / 1000.0, 3),
        "mean_albedo": mean_linear(Image.open(io.BytesIO(albedo))),
    }


def write_notice(sets: dict) -> None:
    lines = [
        "# Poly Haven textures",
        "",
        "The photographed materials in this folder come from Poly Haven",
        "(https://polyhaven.com) and are dedicated to the public domain under",
        "CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/). No credit",
        "is required; it is given here all the same. Fetched with",
        "`tools/polyhaven/fetch.py` at 1K.",
        "",
        "| Set | Poly Haven asset | Authors |",
        "|---|---|---|",
    ]
    for name, s in sets.items():
        lines.append(f"| `{name}` | [{s['name']}]({s['url']}) | {', '.join(s['authors'])} |")
    open(os.path.join(OUT, "NOTICE.md"), "w").write("\n".join(lines) + "\n")


def fix_imports() -> int:
    """Imports every map VRAM-compressed with mipmaps; normal maps as such."""
    changed = 0
    for root, _dirs, files in os.walk(OUT):
        for f in files:
            if not f.endswith(".jpg.import"):
                continue
            p = os.path.join(root, f)
            text = open(p).read()
            want = {
                "compress/mode": "2",
                "compress/high_quality": "false",
                "compress/normal_map": "1" if f.startswith("normal") else "2",
                "mipmaps/generate": "true",
                "detect_3d/compress_to": "0",
                "roughness/mode": "0",
            }
            out = []
            for line in text.splitlines():
                key = line.split("=", 1)[0]
                if key in want:
                    line = f"{key}={want.pop(key)}"
                out.append(line)
            for key, val in want.items():
                out.append(f"{key}={val}")
            new = "\n".join(out) + "\n"
            if new != text:
                open(p, "w").write(new)
                changed += 1
    return changed


def main() -> None:
    if "--imports" in sys.argv:
        print(f"import options set on {fix_imports()} maps")
        return
    wanted = json.load(open(os.path.join(HERE, "sets.json")))
    catalog = json.loads(_get(f"{API}/assets?t=textures"))
    os.makedirs(OUT, exist_ok=True)
    sets = {}
    for name, spec in wanted.items():
        if name.startswith("_"):
            continue
        sets[name] = fetch_set(name, spec["id"], catalog[spec["id"]])
        print(name, sets[name]["asset"], sets[name]["size_m"], "m", sets[name]["mean_albedo"])
    json.dump(sets, open(os.path.join(OUT, "sets.json"), "w"), indent=2)
    write_notice(sets)


if __name__ == "__main__":
    main()

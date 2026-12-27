#!/usr/bin/env python3
"""Sets how Godot imports the pictures of skin and hair in assets/bodies/:
with mipmaps, and packed small (WebP) rather than in the desktop's and the
phone's own formats, which would be ten times the download. Run once Godot
has written the .import files (godot --headless --import), then import again.

    python3 -I tools/makehuman/imports.py
"""
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
BODIES = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "bodies"))
# Folder -> how its pictures are kept: 0 exactly, 1 as WebP, and how good.
# Maps of heights and single hairs are kept exactly.
EXACT = ("folds.png", "brows.png")


def main():
    n = 0
    for folder in ("skins", "hair"):
        at = os.path.join(BODIES, folder)
        for f in sorted(os.listdir(at)) if os.path.isdir(at) else []:
            if not f.endswith(".import"):
                continue
            path = os.path.join(at, f)
            old = open(path).read()
            new = old
            for key, value in (("compress/mode", "0" if f[:-7] in EXACT else "1"), ("compress/lossy_quality", "0.88"),
                               ("mipmaps/generate", "true"), ("detect_3d/compress_to", "0"), ("process/fix_alpha_border", "true")):
                new = re.sub(r"(?m)^%s=.*$" % re.escape(key), "%s=%s" % (key, value), new)
            if new != old:
                open(path, "w").write(new)
                n += 1
    print("import options set on %d pictures" % n)


main()

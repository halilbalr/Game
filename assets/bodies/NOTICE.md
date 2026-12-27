# The bodies: where they come from

The files in this folder (`topology.bin`, one `<body>.bin` per body,
`traits.bin` and `bodies.json`) are human bodies generated from **MakeHuman**
data by `tools/makehuman/bake_bodies.py`; the pictures of their skin in
`skins/` are made from MakeHuman's by `tools/makehuman/bake_skins.py`. They
are output, not source: they are rebuilt by running those scripts, never
edited by hand.

## What went in

- **The MakeHuman base mesh, skeleton and targets** (the shape of the body and
  face for sex, age, muscle, weight, height, proportions and people, and the
  expression units used for the face's blend shapes), from the
  `makehuman-data` npm package (version 0.0.2) that the owner's fork of
  makehuman-js loads. The script reads it from a local copy. Nothing is
  downloaded when the game is built or played.
- **Targets of the face** (brow, eyes, nose, cheeks, jaw, mouth, ears): each
  way one face can differ from the next, in `traits.bin`.
- **From the data folder of MakeHuman 1.1.1**: the front teeth of the tooth
  proxy `teeth_shape01` and their light and dark; the painted skins, made over
  into pictures of our own layout whose middle tone the game tints; the
  strands of four eyebrow pictures; and one picture of an eye.

The folds a feeling cuts into a face (`skins/folds.png`) and the pores are
drawn by the same script and come from nowhere else.

None of MakeHuman's code or raw data ships with the game: not the base mesh,
not the targets, not makehuman-js. Only the baked bodies and pictures do.

## The shading in the folds (`ao.bin`, `ao.json`)

The ambient occlusion of every body's vertices, traced from the files above
by **Blender**'s Cycles renderer, run as Blender's Python module (`bpy`), by
`tools/blender/bake_ao.py`. Blender is GPL; what it renders from our own
data is ours, and no part of Blender ships with the game.

## The clothes (`clothes.bin`, `clothes.json`)

Tunics and robes draped over the bodies above by our own cloth simulation in
`tools/makehuman/bake_clothes.py` (numpy, scipy and numba, which run it and do
not ship). The pattern, the simulation and the output are the project's own; no
garment of MakeHuman's or anyone else's went in.

## The hair and the beards (`hair/`)

Grown lock by lock on the bodies above, and their strands painted, by our own
`tools/makehuman/bake_hair.py` (numpy, scipy and pillow, which run it and do
not ship). No hair of MakeHuman's or anyone else's went in.

## Licence

MakeHuman's code is under the AGPL 3. Its assets (base mesh, targets,
proxies, skins) are marked "AGPL3 (see also
http://www.makehuman.org/doc/node/makehuman_mesh_license.html)". That page
grants an exception for models made with MakeHuman: they may be used under
CC0. The makehuman-js README says the same ("outputs are CC0, the
data/models remain under the makehuman project licence").

Since September 2020 MakeHuman's own licence text (`LICENSE.md` in its
repository, section C) goes further: the base mesh, the targets, the skins
and the other assets themselves are released under CC0, whatever older
headers in the files still say. The versions used here are older than that
text and carry the older headers.

These bodies and pictures were made by our own scripts from the data, not
exported from the MakeHuman application. We treat them as covered by the CC0
release and by that exception. Whoever publishes the game commercially should
confirm it against MakeHuman's current licence text first.

## Credit

MakeHuman (www.makehuman.org) by Manuel Bastioni, Jonas Hauquier, Thomas
Larsson and the MakeHuman team and contributors; makehuman-js by Mike Clark
(wassname).

## Rebuilding

```bash
# the makehuman-data tarball and MakeHuman 1.1.1's data folder, unpacked to
# some folder of your own
python3 -I tools/makehuman/bake_bodies.py <makehuman-data>/package <makehuman>/data
python3 -I tools/makehuman/bake_skins.py <makehuman-data>/package <makehuman>/data
python3 -I tools/makehuman/bake_hair.py
python3 -I tools/makehuman/bake_clothes.py
godot --headless --import && python3 -I tools/makehuman/imports.py && godot --headless --import
```

They need numpy, scipy, numba and pillow. The bodies are listed in
`tools/makehuman/bodies.json`. The same inputs always give the same files.

Then the shading, with Blender's Python module (5.3 was used; it needs the
Python that build was made for, 3.13 here):

```bash
python3 -m venv bpyenv && bpyenv/bin/pip install bpy numpy
bpyenv/bin/python -I tools/blender/bake_ao.py
```

The test `tests/unit/actors/mh_body_ao_test.gd` fails when the bodies were
rebaked and the shading was not.

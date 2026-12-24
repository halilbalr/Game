# The bodies: where they come from

The files in this folder (`topology.bin`, one `<body>.bin` per body and
`bodies.json`) are human bodies generated from **MakeHuman** data by
`tools/makehuman/bake_bodies.py`. They are output, not source: they are
rebuilt by running that script, never edited by hand.

## What went in

- **The MakeHuman base mesh, skeleton and targets** (the shape of the body and
  face for sex, age, muscle, weight, height, proportions and people, and the
  expression units used for the face's blend shapes), from the
  `makehuman-data` npm package (version 0.0.2) that the owner's fork of
  makehuman-js loads. The script reads it from a local copy. Nothing is
  downloaded when the game is built or played.
- **The eyebrow proxy `eyebrow001`**: only the vertices it attaches to, which
  decide where the brows are painted.
- **The skins `young_lightskinned_male_diffuse` and
  `middleage_lightskinned_male_diffuse`**, sampled once per vertex for the
  skin's own light and dark (lips, the skin round the eyes). The textures are
  not shipped.

None of MakeHuman's code or raw data ships with the game: not the base mesh,
not the targets, not makehuman-js. Only the baked bodies do.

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

## Licence

MakeHuman's code is under the AGPL 3. Its assets (base mesh, targets,
proxies, skins) are marked "AGPL3 (see also
http://www.makehuman.org/doc/node/makehuman_mesh_license.html)". That page
grants an exception for models made with MakeHuman: they may be used under
CC0. The makehuman-js README says the same ("outputs are CC0, the
data/models remain under the makehuman project licence").

These bodies were made by our own script from the data, not exported from
the MakeHuman application. We treat them as generated models covered by
that exception. If the game is ever distributed under terms where this
matters, confirm it against MakeHuman's current licence text first.

## Credit

MakeHuman (www.makehuman.org) by Manuel Bastioni, Jonas Hauquier, Thomas
Larsson and the MakeHuman team and contributors; makehuman-js by Mike Clark
(wassname).

## Rebuilding

```bash
# the makehuman-data tarball, unpacked to some folder of your own
python3 -I tools/makehuman/bake_bodies.py <makehuman-data>/package
```

It needs numpy. The bodies it makes are listed in
`tools/makehuman/bodies.json`. The same inputs always give the same files.

Then the shading, with Blender's Python module (5.3 was used; it needs the
Python that build was made for, 3.13 here):

```bash
python3 -m venv bpyenv && bpyenv/bin/pip install bpy numpy
bpyenv/bin/python -I tools/blender/bake_ao.py
```

The test `tests/unit/actors/mh_body_ao_test.gd` fails when the bodies were
rebaked and the shading was not.

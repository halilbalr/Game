# Evidence: Blender bakes the shading in the bodies' folds

The owner's request (2026-12-06): "use my Blender fork from GitHub too".

## What the fork is

`halilbalr/blender` is a fork of Blender. Its `main` is the same commit as
Blender's own `main` (2c94f41, compared with `git ls-remote` on both), so it
holds no changes of its own. The bake runs Blender as a Python module (`bpy`
5.3.0, the released build of the same program, installed with pip in a
scratch environment). Building the fork from source would take hours and
tens of gigabytes of libraries for the same program.

## What it does

The bodies were lit only by the shader: the folds of an ear, the nostrils,
the eye sockets and the inside of the mouth were as bright as a cheek.
`tools/blender/bake_ao.py` rebuilds each body's skin (by limb) and head in
Blender and has Cycles trace, at every vertex, how much of the sky it sees
(rays of 6 cm, 256 samples, a fixed seed). The game reads that from
`assets/bodies/ao.bin` (0.1 MB, one byte a vertex) into UV2.y, and the
figure shader turns it into `AO`: 85 % of the sky's light and 35 % of the
sun's taken away where it is fully shut in (`tuning.json`, `bodies`).

- Each limb is baked alone, as the game moves it alone: an arm hanging at
  the side does not darken the hip it will leave.
- The lashes are left out (fine cards that would shade the lids like a
  hood) and get none.
- Eight bodies bake in about 20 s. Baking twice gives byte-identical files.
- Nothing changes for drawing cost: one more vertex attribute and one
  multiply in the shader. Phones, tablets and the browser get it too.

## Checks

- `tests/unit/actors/mh_body_ao_test.gd` (5 tests): every vertex of every
  body has a value from 0 to 1; the bake's recorded MD5 of each body file
  matches the file shipped (it fails if the bodies are rebaked without the
  shading); teeth and tongue are mostly shut in (over 0.8), the eyes more
  than the face, the face mostly open (under 0.5), the lashes 0; a bake of
  the wrong size is ignored; the meshes carry the values in UV2.y and the
  material takes its strength from tuning. Seen failing with `ao.json`
  removed (no bake), passing with it.
- Measured on `man_a`: face skin 0.24 on average where it faces out, teeth
  0.97, tongue 0.99, eyes 0.56.

## Pictures

Same camera, same light, `--scene=bodies` (Forward+), before and after:

- `face-front-before.png`, `face-front-after.png`: the change is quiet from
  the front in full sun: the line of the mouth darkens (the teeth in its
  shade), the eyes sit deeper under the lids, the ear's folds read.
- `face-front-difference-x4.png`: where the two differ, four times
  brightened: the eyes, the ears, the mouth, the sides of the nose and the
  eye sockets; nothing on the open skull or cheeks.
- `face-three-quarter-before-after.png`: three-quarter view, the ear's bowl
  and the eye sockets.
- `hand-before-after.png`: the crease between thumb and hand.
- `face-compat-renderer.png`: the browser's renderer (gl_compatibility)
  draws the figure shader with the change. Its sky is black, and the
  shaded side darker for want of sky light. **Correction (monster pass):**
  this note first blamed the capture's virtual display. That was wrong. The
  sky shader itself failed to compile in this renderer, in browsers and on
  phones with Full detail on as well: a helper function read `TIME`, which
  that renderer declares only inside `sky()`. Fixed in the monster pass,
  with `tests/unit/world/sky_shader_test.gd` to keep it fixed.

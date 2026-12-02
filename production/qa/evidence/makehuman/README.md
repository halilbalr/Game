# Evidence: MakeHuman bodies

From the owner's request (2026-12-02): use the makehuman-js repository to make
the characters more lifelike. Scope chosen by the owner: **whole bodies**,
every figure a skinned MakeHuman body driven by the game's animation.

Captured on the Linux engine (Forward+, desktop) unless marked. "Before" is
the same build with the sculpted figures forced on (`--nomh`), so everything
but the bodies is identical.

| File | What it shows |
|---|---|
| `01-line-up-before-after.jpg` | The line-up of outfits (`--scene=figures`), sculpted and MakeHuman |
| `02-faces-before-after.jpg` | Odysseus, Deiphobus and Priam close up, before and after |
| `03-face-blend-shapes.jpg` | One face making five of its eleven blend shapes (`--scene=bodies --face=<shape>`) |
| `04-the-eight-bodies-bare.jpg` | The eight bodies without clothes, at rest and with the joints bent (`--scene=bodies [--pose]`). The trunk is not drawn: it is always under the tunic |
| `05-hands.jpg` | A fist closed on a spear shaft, and the hands before and after |
| `06-in-the-browser.jpg` | The web build in headless Chromium: the Bow, Eumaeus and the suitors drawn as MakeHuman bodies |
| `07-shield-bearer-spring-fix.jpg` | A bug found on the way, in the old code: a man bracing behind his shield flew apart below about 25 fps |

## What was built

- **The bake** (`tools/makehuman/bake_bodies.py`, run offline): reads
  MakeHuman's base mesh, skeleton and targets from the makehuman-data package
  the owner's makehuman-js fork uses. For each of the eight bodies in
  `tools/makehuman/bodies.json` it applies the macro targets (sex, age, muscle,
  weight, height, proportions, a mix of peoples) and a few face targets. It
  then stands the A-pose up into the game's rest pose (arms down, palms to the
  thighs, legs straight), maps MakeHuman's skin weights onto the game's 13
  joints plus 30 finger bones, and measures the body for the clothes. It
  writes `assets/bodies/` (4.8 MB): shared topology, then each body's
  positions, normals, skin paint and eleven expression blend shapes.
- **In the game** (`src/actors/mh_body.gd`, `Humanoid._setup_mh`):
  - The figure's joints are placed where the body's are.
  - The skin is skinned to a skeleton whose bones mirror the joints. Each
    animated frame copies the joints' transforms to the bones.
  - The head is drawn rigid on its joint, with blend shapes for speech,
    moods and blinks.
  - Hair and beards are grown as shells over the scalp and jaw.
  - Helmets are fitted to the skull.
  - Tunic, kilt, sleeves, bracers, greaves, sandals and armour are cut to the
    body's measured rings.
  - Fingers close round what the hand holds.
  - A cut-off arm takes its skin; a cut-off head leaves the neck.
- **Kept sculpted:** the Cyclops (no human body fits him), and everyone on a
  phone or in a browser at the Low setting (the default is Medium, which
  uses the bodies).

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 214 tests, 4007 checks, 0 failed |
| New: `tests/unit/actors/mh_body_test.gd` (12 tests) | Pass. Checks that: the baked data is whole; weights sum to one on a skeleton of 43 bones; the head has the 11 blend shapes; looks get a body of their sex and age; joints drive the skin; the joints stand where the body's do; hands close on a grip and rest half-open; the face speaks and blinks; a cut head leaves a neck that still bends with the trunk; a cut arm takes its skin; clothes are cut to the body |
| Regression tests watched failing first | Three tests failed against the unfixed code and pass now. **Spring:** the stiff spring of a man bracing behind his shield, at 20 fps, settled at 4×10¹⁴ m in the old code. **Arm:** an arm cut off left its skin 0.47 m behind. **Head:** after the head was cut off, the neck stopped following the trunk |
| Older tests brought up to date | `figure_face_test`, `figure_life_test` and `sword_grip_test` read the face and hands from the blend shapes and the skin's hand bone when the figure is a MakeHuman body. `body_physics_test` (a hand reaching for a point) needed the reach to aim the real grip point |
| `--bot --god`: the Cicones, the Bow, gate, horse `--noalarm`, cyclops, sirens; gate `--mobile --phone` | All seven complete, no script errors |
| Cost, CPU (`--bench`, gate battle, `--mobile --phone`, headless, three runs each) | Whole frame 2.42 to 2.60 ms (before 2.34 to 2.65). Figures' share 0.54 to 0.62 ms (before 0.52 to 0.58). A first version drove each bone with a BoneAttachment3D and cost 3.15 to 4.26 ms. Copying the joints in one pass a frame removed that |
| Cost, drawing, phone path (Mobile renderer, gate battle) | 385 draw calls (before 385), 556k triangles (before 543k) |
| Cost, drawing, the line-up (19 figures, desktop) | 1,102 draw calls (before 958), 510k triangles (before 449k). Close up, up to 70 % more triangles, from the MakeHuman heads and hands at full detail |
| Web build in headless Chromium: the Bow | Boots and plays to Eumaeus's first line. The figures are MakeHuman bodies, skinned (WebGL 2). No page errors. The game data (`index.pck`) is 30 MB, about 5 MB more for the bodies |
| Building the cast, headless | Gate 5.7 s (before 8.0), horse 6.7 s (8.1), Cicones 5.4 s (6.3), cyclops 4.4 s (4.2), sirens 3.6 s (3.4), gate on a phone 4.1 s (4.8) |

## Not verified

- **By a person:** how the faces and bodies read in play. Judged from stills
  and by scripts.
- **On a real phone:** the frame rate. GPU skinning and blend shapes cost
  nothing on this machine's CPU bench and could not be timed on its software
  renderer.
- **Motion:** the bodies were checked in still poses (walking, blows, a fall,
  bent joints), not watched moving.

## Known limits

- Hands: the fist sits on the shaft, but the thumb and fingers do not wrap a
  shaft as tightly as a real grip.
- The skin is painted per vertex from MakeHuman's skin texture, not textured,
  so there are no pores or stubble up close.
- Hair and beards are shells, not strands. Long hair falls down the nape only;
  the sculpted heads' long locks are not used on MakeHuman heads.
- The hero's own arms in first person are still sculpted.
- Licence: see `assets/bodies/NOTICE.md`. These are generated models made by
  our own script, which we treat as covered by MakeHuman's exception for
  generated models.

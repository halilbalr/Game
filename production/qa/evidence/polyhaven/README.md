# Evidence: the photographed world (Poly Haven)

Captured on 2026-12-11. The owner asked for their five most recently fetched
repositories (map-anything, HunyuanVideo-I2V, Hunyuan3D-2.1, UniRig and
polyhavenassets) to be used to raise the game's look.

| Repository | What became of it |
|---|---|
| polyhavenassets (Poly Haven) | **In.** Eleven CC0 photographed texture sets and eight photoscanned stones draw the city, the plain and the islands |
| map-anything (Meta) | **Not run.** A feed-forward 3D reconstruction model: it needs a graphics card with CUDA and its weights from huggingface.co, which this machine's network does not reach |
| Hunyuan3D-2.1 | **Not run.** Image-to-mesh generation needs about 10 GB of video memory for the shape and 21 GB with the texture model; this machine has none (Mesa's software renderer, 4 CPUs) |
| HunyuanVideo-I2V | **Not run.** Image-to-video needs 60 to 80 GB of video memory |
| UniRig | **Not run.** Automatic rigging by a learned model on a CUDA graphics card; the game's bodies are already rigged from MakeHuman |

The four learned models need a CUDA graphics card and weights from
huggingface.co; on a machine with both they could make further props and
scans, but nothing from them is in the game. Everything below is Poly
Haven's, licensed CC0, listed in `THIRD_PARTY.md`,
`assets/polyhaven/NOTICE.md` and `assets/polyhaven/models/NOTICE.md`.

All pictures were rendered with Mesa's software renderer (llvmpipe) on a
machine with no graphics card, from the game's own mission cameras or fixed
world cameras, 1280 x 720. "Before" is the same build with `--nophoto`,
which draws the procedural surfaces and stones the game had until now.

## What went in

- **Eleven texture sets** (`tools/polyhaven/fetch.py`, `tools/polyhaven/sets.json`):
  grass, earth and scree for the plain, cobbles for the squares, mud brick,
  timber, fieldstone, the faces of the citadel's and the great houses'
  blocks, and the islands' cliffs and sand. 1K colour maps; 512 px normal,
  occlusion and roughness maps. Each picture is toned to the game's own
  colour for that surface (its colour divided by its mean, times the
  surface's colour), so the palette holds. Ground is read twice at drifting
  offsets and cross-faded so it shows no repeat.
- **Eight photoscanned stones** (`tools/polyhaven/models.py`, run in
  Blender): three field stones reduced from 5,600 to 12,400 triangles to
  700, three boulders from 64,800 to 98,000 to 2,400 to 2,800, and two faces
  of rock from 20,200 and 29,600 to 3,000 (3 to 15 % of the scans). They
  replace the procedural stones of the plain and the islands
  (`src/world/scans.gd`). On the Cyclops' island 71 faces of rock and 102
  boulders are laid, 173 stones.
- **16 MB** on disk (`assets/polyhaven/`). The browser build's game data
  grows from 35 to 79 MB.

## The city and the plain

| File | What it shows |
|---|---|
| `01-square-before.jpg` | Before: the square before the citadel, flat procedural flagstones |
| `02-square-after.jpg` | After, same frame: photographed cobbles with grass in the joints; the citadel's blocks read the limestone photograph |
| `03-plain-ground-before.jpg` | Before: the plain at the foot of the walls, smooth earth with grey dots for stones |
| `04-plain-ground-after.jpg` | After: cracked dry earth and gravel, the field stones photoscanned |
| `05-gate-plain-before.jpg` | Before: the gate battle, the plain before the Scaean gate |
| `06-gate-plain-after.jpg` | After, same frame |

## The islands

| File | What it shows |
|---|---|
| `07-island-bay-before.jpg` | Before: the Cyclops' island from the bay, smooth grey slopes |
| `08-island-bay-after.jpg` | After: limestone cliffs, grass on the shoulders, sand on the beach |
| `09-headland-before.jpg` | Before: a headland from the sea |
| `10-headland-after.jpg` | After, same frame: bedded limestone down to the waterline |
| `11-stony-slope-before.jpg` | Before: a stony slope above the beach |
| `12-stony-slope-after.jpg` | After: the cliff photograph on the rock, grass below |
| `13-landing-before.jpg` | Before: the landing, from the bow |
| `14-landing-after.jpg` | After, same frame: cliffs either side of the path to the cave |
| `15-boulder-on-slope-before-after.jpg` | Above, before: a procedural boulder, grey and lit evenly. Below, after: a scanned boulder leaning with the slope, soil at its foot, no gap under it |

## Phones, the browser's renderer, and the size

| File | What it shows |
|---|---|
| `16-phone-square.jpg` | Phone (Mobile renderer, `--mobile --phone`): the square, cobbles and blocks photographed |
| `17-phone-landing.jpg` | Phone: the landing on the Cyclops' island |
| `18-browser-renderer-white-before-fix.jpg` | The browser's renderer (Compatibility, OpenGL) before the fix below: every photographed surface white |
| `19-browser-renderer-fixed.jpg` | The same frame after the fix: cobbles and limestone in their own colours |
| `19b-browser-renderer-landing-procedural-vs-photo.jpg` | The browser's renderer at the landing, procedural (left) and photographed after the fix (right): the same brightness. Both are paler than under Vulkan (`13`, `14`); that is the renderer's own lighting and was so before this pass |
| `20-normal-maps-1k-vs-512.jpg` | The square's cobbles with 1K normal maps (left) and 512 px (right): no difference to see at play distance. Halving them took the browser's game data from 113 to 79 MB |
| `21-web-build.jpg` | The packed browser build, in headless Chromium, in the city |

## Defects found and fixed

- **White world in the browser's renderer** (`18`). The Compatibility
  renderer hands a shader a colour picture as stored, in sRGB, where
  Forward+ and Mobile hand it linear. Measured with a probe: the same
  picture read 0.44 in both, a constant 0.2 drew 0.20 under OpenGL and 0.49
  under Vulkan. The sets' mean colours are linear, so dividing a picture
  by its mean made it about 2.5 times too bright. Every division by a mean
  now goes through `photo_ratio()` in `world_common.gdshaderinc`, which
  moves the mean into sRGB under that renderer.
  `test_every_picture_is_divided_by_its_mean_in_the_renderers_colour_space`
  failed on the unfixed shaders (seven checks) and passes now.
- **Boulders floating on the islands' slopes.** 4 of 173 stones stood up
  to 0.58 m above the ground as drawn, because they were set on the smooth
  height between the terrain grid's corners, not on its triangles. Placed
  on `Island.drawn_height()`, none floats; the deepest is 3 cm in.
  `test_stones_are_set_on_the_ground_as_it_is_drawn` failed with the
  smooth height.
- **A dark undercut under rounded boulders.** A lens-shaped scan cut at a
  fixed fifth of its height showed its underside. Each scan is now set down
  to its waist (`models.py`, at most 45 % of its height);
  `test_no_stone_shows_an_undercut_where_it_meets_the_ground` failed on the
  old meshes ("boulder_a ... 59 %").
- **Boulders sitting upright on slopes.** They now lean back with the slope
  (`Island.bed()`); the test failed with the tilt removed and with it
  reversed.
- **Kaleidoscope cobbles.** A mirrored read of the paving photograph, tried
  to hide its repeat, made symmetric patterns. Reverted to the plain read.
- **The browser build at 113 MB.** Normal maps take twice a colour map's
  room on the graphics card and the browser build carries every texture
  twice (desktop and mobile compression). At 512 px they cost no visible
  detail (`20`), and the game data is 79 MB.

## Run results

- **Run result: OBSERVED**: unit tests, 331 tests, 5,020 checks, 0 failed. New:
  `photo_materials_test.gd` (6) and `scans_test.gd` (12), each check seen
  failing first, by mutation or on the old assets.
- **Run result: OBSERVED**: fourteen bot playthroughs (`--fixed-fps 60 --
  --mission=<id> --bot --god`, headless) all reach MISSION COMPLETE with no
  script errors:

  | Mission | Computer | Phone (`--mobile --phone`) | Web (`--web`) |
  |---|---|---|---|
  | sirens | 560 s game time | 560 s | 560 s |
  | cyclops | 546 s | 543 s | 544 s |
  | gate | 400 s, 25 kills | 441 s, 23 kills | 350 s, 21 kills |
  | duel | 234 s | 228 s | |
  | ithaca | 338 s, 4 kills | | |
  | ismarus | 293 s, 11 kills | | |
  | horse (`--noalarm`) | 429 s, 29 kills | | |

  Headless runs build the world but draw nothing, so they prove the
  missions still play, not how it looks.
- **Run result: OBSERVED**: every shot above drew with no shader or script
  errors under Forward+ (Vulkan), Mobile (phone) and Compatibility (OpenGL).
- **Run result: OBSERVED**: frame time in the square before the citadel
  (`--mission=roam --autoplay --bench=10 --bench_wait=6`, Vulkan on
  llvmpipe, alternating, two rounds each):

  | World | Frame ms (avg, two rounds) | Draw calls | Triangles |
  |---|---|---|---|
  | Photographed | 789.6, 754.9 | 1,626 to 1,629 | 1.95 million |
  | Procedural (`--nophoto`) | 741.4, 711.9 | 1,624 to 1,626 | 1.95 million |

  About 6 % more per frame on a processor drawing every pixel itself, with
  the same draw calls and triangles. The cost on a graphics card is **not
  verified**.
- **Run result: OBSERVED**: all 18 shaders in `assets/shaders/` compile with no errors
  under Forward+, Mobile and Compatibility, each with its photographs on.
  A first bench run printed `No matching function found for:
  'photo_ratio'`: it had started while the fix above was being written and
  loaded the new plaster shader with the old include. It was stopped and
  rerun.
- **Run result: OBSERVED**: the browser build (game data 79.5 MB in seven
  parts) boots from the packed Artifact page in headless Chromium (WebGL
  2.0, Compatibility), builds the city and draws the square with its
  photographed cobbles and limestone (`21-web-build.jpg`), with no console
  errors.
- **Run result: NOT VERIFIED**: anything on a real graphics card: the
  frame cost of the photographed surfaces there, and how the 512 px normal
  maps hold up at 4K.

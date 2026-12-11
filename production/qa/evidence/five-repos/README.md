# Evidence: five Godot projects tried in the game

Captured on 2026-12-11. The owner asked for five of their forks to be used to
improve the game: GodotOceanWaves, SunshineClouds2, Waterways, Spatial
Gardener and Godot Rapier. Each one was ported or tried, then measured or
looked at. Three went in, one of them switched off; two were measured and
left out. Code taken from them is listed with its licence in
`THIRD_PARTY.md`.

| Project | What became of it |
|---|---|
| GodotOceanWaves | **In.** Three FFT wave fields lay chop over the sea's six long waves (Forward+ and Mobile renderers at Medium and High) |
| Waterways | **In.** The Scamander runs across the plain with flowing water and foam |
| SunshineClouds2 | **Ported, switched off** (`clouds.enabled: false`): it blacks the frame on this machine |
| Spatial Gardener | **Left out.** Thinning the grass with distance saved at most 2.2 % of the triangles and added draw calls |
| Godot Rapier | **Left out.** Physics took about 47 % longer than Jolt, one test failed, and it cannot load in the browser |

All pictures were rendered with Mesa's software renderer (llvmpipe) on a
machine with no graphics card, from fixed world or ship cameras, 1280 x 720.

## The sea

| File | What it shows |
|---|---|
| `01-sea-before.jpg` | Before: the ship sailing for the Sirens' island; the six long waves with a fine speckle of ripples |
| `02-sea-after-fft-chop.jpg` | After, same frame: wind-driven chop in real wave shapes, darker troughs, foam where it folds |
| `03-sea-before-near.jpg` | Before, from beside the ship |
| `04-sea-after-near.jpg` | After, from beside the ship: crests with foam fraying off them; the ship still rides the same long waves |

The chop is drawn only. `Sea.height()`, which the ships and thrown rocks
ride, is unchanged, so the game plays the same. Phones, Low quality and the
browser (no compute shaders there) keep the sea as it was.

## The river

| File | What it shows |
|---|---|
| `05-scamander-across-the-plain.jpg` | The Scamander from its west bank, in its channel, meadows beyond |
| `06-scamander-downstream.jpg` | Looking downstream toward the barrow: the surface ripples along the flow, no seam |
| `07-scamander-before-fix-seam-and-foam.jpg` | The first version, for comparison: a seam across the water where the flow phase jumped from one row of the mesh to the next, and blobs of foam mid-stream |
| `08-scamander-compatibility-renderer.jpg` | The browser's Compatibility renderer (OpenGL): the plainer, see-through water path; the lighter strip on the left is the shallow bank showing through |

Two defects seen in `07`, both fixed and covered by tests that failed first:

- **The seam**: each row of the mesh drew its own random flow phase. The
  phase now drifts smoothly with the distance downstream
  (`river.phase_length`, 240 m).
  `test_the_flow_phase_drifts_smoothly_down_the_river` (largest step between
  rows 0.922 before, now under 0.05).
- **Foam blobs**: the foam noise was inverted cellular noise, which gives
  spots; it is now smooth fractal noise. Mid-stream foam also came from
  treating any stretch narrower than 16 m as rapids, which is most of the
  river; the threshold is now 10 m (`river.wide`).

A third test was added when a mutation survived: removing the mesh's tangents
left every test green, though the normal map then lights the water from the
wrong side. `test_the_tangents_run_across_the_river_for_its_normal_map`
(failed at −0.71 with them removed).

The Simois, the second river of the plain, is not drawn.

## The clouds

| File | What it shows |
|---|---|
| `09-clouds-on-black-frame.jpg` | The clouds switched on, same camera as `05`: everything but the river (a see-through surface, drawn later) is black |

Narrowed down on a copy of the original SunshineClouds2 project: its own demo
scene, untouched, turns the whole frame black under the game's 2x MSAA, and
the ground black without MSAA. The colour handed to the effect is right; the
fog colour it computes comes out black, most likely a NaN in llvmpipe. The
game's own settings and the noise textures made in code are not the cause.
Whether it works on a real graphics card is **not verified**, so it ships off;
`clouds.enabled` in `tuning.json` turns it on.

## The grass (Spatial Gardener)

The distance rule from Spatial Gardener (each level of detail starts at
R·sqrt(k/(n−1)), the far ones faded out by Godot's visibility ranges) was
built into `src/world/clutter.gd` and measured from three cameras on the
plain:

| Camera | Triangles before | After | Draw calls before | After |
|---|---|---|---|---|
| Camera 1, at (−250, 200) | 587,584 | 574,516 (−2.2 %) | 294 | 296 |
| Camera 2, at (−240, 240) | 616,301 | 611,405 (−0.8 %) | 267 | 271 |
| Camera 3, at (−150, 330) | 1,610,556 | 1,604,712 (−0.4 %) | 1,355 | 1,357 |

The grass is already batched per 64 m tile and dropped by tile, so the gain
was within noise and every view drew more. Reverted.

## Physics (Godot Rapier)

Rapier 0.36.1 was built from the fork for Godot 4.6 and loaded in a copy of
the game in place of Jolt. The gate battle, headless at 60 fps for 20 s,
two rounds each, alternating:

| Engine | Physics ms (avg, two rounds) | Frame ms (avg) | Ragdolls falling (avg) |
|---|---|---|---|
| Jolt | 7.91, 6.95 | 3.83, 3.74 | 0.80, 0.45 |
| Rapier | 11.45, 10.36 | 7.06, 7.11 | 0.82, 0.75 |

The full test suite under Rapier: 316 tests, 1 failed
(`test_a_blow_turns_the_last_few_degrees_onto_the_man_in_reach`, ended
0.076 rad off). A native extension cannot load in the web build either.
Jolt stays.

## Run results

- **Run result: OBSERVED**: unit tests, 313 tests, 4,646 checks, 0 failed.
  New: `sea_chop_test.gd` (6), `cloud_layer_test.gd` (7),
  `river_flow_test.gd` (6), each seen failing under a mutation first.
- **Run result: OBSERVED**: eight bot playthroughs (`--fixed-fps 60 --
  --mission=<id> --bot --god`, headless) all reach MISSION COMPLETE with no
  script errors:

  | Mission | Computer | Phone (`--mobile --phone`) | Web (`--web`) |
  |---|---|---|---|
  | sirens | 560 s game time | 560 s | 560 s |
  | cyclops | 543 s | | |
  | gate | 399 s, 27 kills | 508 s, 20 kills | |
  | duel | 228 s | 228 s | |

  Headless runs build the river and the sea but draw nothing, so they prove
  the missions still play, not how the water looks.
- **Run result: OBSERVED**: the web build, now four parts of game data,
  boots from the packed Artifact page in headless Chromium to the menu with
  the city behind it, with no console errors (`10-web-build-boots.jpg`).
- **Run result: OBSERVED**: the river and sea draw without shader errors in
  Forward+ (Vulkan) and in Compatibility (OpenGL); the only error in the
  logs is the missing sound device.
- **Run result: NOT VERIFIED**: anything on a real graphics card: the chop's
  cost per frame, how the clouds look there, and the frame rate.

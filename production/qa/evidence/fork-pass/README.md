# Evidence: the five forked repositories, and what the game took from them

The owner's request (2026-12-06), with a picture of five repositories they had
just forked (Jolt Physics, Terrain3D, Effekseer, "Voxel Tools for Godot",
Recast Navigation): "use these to upgrade the game to AAA quality, upgrade
everything".

## What each repository is, against this game

| Fork | What it is | What the game does with it |
|---|---|---|
| `JoltPhysics` | The physics engine | Already the game's 3D physics: Godot 4.6 ships Jolt as a module and `project.godot` selects it. **New in this pass:** deaths are played by it (ragdolls, below). |
| `recastnavigation` | Navmesh building (Recast) and path queries (Detour) | Already inside the game: Godot's `NavigationServer3D` bakes its navmeshes with Recast. Troy (11186 polygons), the hall and the islands are baked this way, and soldiers path on them. Nothing changed. |
| `Effekseer` | A particle effect runtime and its editor | No Godot integration in the fork (that is the separate EffekseerForGodot project), and its effects are files made in Effekseer's own editor, against the code-only asset rule. **Not used.** Its job, impact effects, is done in this pass with Godot's own GPU particles (`Impact`, below). |
| `spatio_temporal_voxel_layer` | A ROS 2 costmap layer for mobile robots, on OpenVDB (LGPL 2.1) | Not "Voxel Tools for Godot" (Zylann's `godot_voxel`). It is robot navigation software and does not apply to the game. **Not used.** |
| `Terrain3D` | A GDExtension terrain (C++, clipmap LOD, texture painting) | **Not used in this pass.** It needs a native build (SCons and godot-cpp) per platform, and the browser build needs Emscripten and Godot's "dlink" web templates, neither installed here; its own docs call web export "very experimental". It would also replace the code-built terrain that the city, the navmesh and the missions stand on (`TroyLayout.height`). Left for the owner to decide. |

## What changed

| Area | Change |
|---|---|
| Deaths (Jolt) | `src/actors/ragdoll.gd`: at death the figure becomes eleven rigid parts joined by `Generic6DOFJoint3D` limits taken from the body at rest. The blow throws the trunk and head; the legs buckle. Parts rest on the world and on other dead men (layer 6, "corpses"), not on the living. When still for 0.6 s (or after 7 s) the parts are freed and the figure keeps the pose. At most 8 at once (5 in the lighter tier of a phone, tablet or browser); beyond that, and past 60 m from the eye, the drawn fall plays. Values in `tuning.json` under `ragdoll`. |
| Blood pool | Placed under the hips where the body came to lie, not where the man stood. |
| Impact effects | `src/combat/impact.gd`: sparks where a blow is blocked (a soldier's shield, the hero's shield, a parry, a thrown spear on a shield, bronze on stone) and a puff of dust where a falling body first strikes the ground. Warmed up behind the loading screen like the blood. |
| Harness | `--noragdoll` (every death drawn, to compare); `--td_kind=sparks` on the takedown stage; the bench prints how many bodies were falling. |

A sixth fork came after: **`blender`**. It is Blender itself, and the fork
is the same commit as Blender's own `main` (2c94f41, checked with
`git ls-remote` on both), so it holds nothing of its own. It is used through
Blender's Python module (`bpy` 5.3, the released build of the same program;
building the fork from source takes hours and tens of gigabytes of
libraries, and would give the same thing) to bake the bodies' ambient
occlusion. Evidence for that in `../blender-ao/`.

## Mobile: the same game as on a computer

The owner's request (same day): "the mobile version should have full
functionality, it should manage the same as the computer".

- Deaths fall in the physics engine on phones, tablets and in browsers too
  (at most 5 bodies at once there, 8 on a computer). Sparks and dust
  everywhere.
- A new option, **Full detail, as on a computer** (Options, shown only on a
  phone, tablet or browser), turns off every reduction of the lighter tier:
  the whole crowd, full shader detail, full resolution, shadows and the
  sculpted detail of a computer. Off by default, since a weak phone may not
  hold its frame rate with it on; the adaptive resolution still works on
  top.
- Nothing in the game itself was ever cut on mobile: every mission, weapon,
  blow, takedown and goal is the same. Only drawing detail differed.

## Runs

Raw lines in `run-outcomes.txt`. All bot runs with `--bot --god`, headless.

| Run | Result |
|---|---|
| `diomedes`, computer | complete in 127 s, 9 kills, 0 script errors |
| `ismarus`, computer | complete in 278 s, 16 kills, 0 script errors |
| `gate`, computer | complete in 400 s, 24 kills, 0 script errors |
| `gate`, `--mobile` (the lighter tier, with physics deaths) | complete in 383 s, 19 kills, 0 script errors |
| Full test suite | 262 tests, 4338 checks, 0 failed (with the fix below and the Blender tests) |

Bench of the gate battle (`--autoplay --stop=battle --bench=20`, headless,
fixed 60 fps; CPU only, no drawing):

| | frame ms avg / p95 | physics ms avg / p95 | bodies falling avg / most |
|---|---|---|---|
| Physics deaths | 4.46 / 6.59 | 7.78 / 11.08 | 0.78 / 2 |
| Drawn falls (`--noragdoll`) | 4.34 / 6.33 | 8.72 / 12.10 | 0 / 0 |
| `--mobile`, physics deaths | 4.10 / 8.97 | 9.02 / 10.32 | 0.35 / 1 |

The difference between physics and drawn deaths is within the noise of one
run (0.1 ms a frame): a few bodies of eleven capsules each cost Jolt little.

**A fix found by the suite.** One full-suite run failed a mobile ragdoll
test that passed alone. A falling body's clock (when to give it up) counted
real time, so one long frame (a stall while something loads) could end the
fall before the physics, held to a few steps a frame, had played it. Its
clock now counts at most 0.1 s a frame (`Humanoid.RAG_FRAME_MAX`); a test
plays an eight-second frame and the body still falls
(`ragdoll_test.gd`, seen failing before the fix).

## Pictures

- `ragdoll-falls_0..3.png`: two men struck, falling limp and coming to rest
  on the ground and over each other.
- `ragdoll-sever_0..1.png`: a head taken by a finishing blow flies on its
  own; the body falls without it.
- `options-mobile-full-detail.png`: the menu's options as a phone or
  tablet shows them (`--mobile --menu=options`), with the new "Full detail,
  as on a computer" switch, off by default.
- `impact-compat_0..2.png` (the browser's renderer): sparks off two
  shields and dust at the feet, frames before, during and after. The sky
  is black. **Correction (monster pass):** this note first blamed the
  capture's virtual display. That was wrong: the sky shader failed to
  compile in this renderer everywhere (browsers, and phones with Full
  detail on), because a helper function read `TIME`, which that renderer
  declares only inside `sky()`. Fixed in the monster pass, with
  `tests/unit/world/sky_shader_test.gd` to keep it fixed.

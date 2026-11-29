# Evidence: more blows, finishing blows that take heads and arms, more stamina, faster frames

From the owner's notes (2026-11-29): more ways to strike with sword and
spear; finishing moves and critical hits, a head or an arm flying off;
better fighting dynamics and more stamina; the game has become laggy, and
the phone is powerful enough, so fix it.

Captured on the Linux engine. The new `--td_kind=finish` and
`--td_kind=sever` of the takedown stage strike finishing blows; the new
`--fp_gallery=<blows> --fp_hold=wind|hit` pictures the hero's arm at each
blow; `--strike=<blow>` in the figure line-up holds the soldiers' blows.

| File | What it shows |
|---|---|
| `01-finishing-blow-takes-the-head-first-person.jpg` | Through the hero's eyes, a spent Trojan in front: "[Strike] Finish him"; the sword drawn out flat to the right; "FINISHING BLOW", the cut at the neck; the head flies with its helmet on; the body falls; it lies headless |
| `02-four-finishing-cuts-heads-and-arms-fly.jpg`, `03-severed-closer.jpg` | Four men cut down from four sides: two heads and two arms fly as rigid bodies with blood, and lie where they land |
| `04-sword-blows-wound-up.jpg`, `05-sword-blows-landing.jpg` | The sword's six blows, drawn back and landing: slash, backhand, chop from above, cleave, running lunge, beheading sweep |
| `06-spear-blows-landing.jpg` | The spear's: thrust, overhand thrust at the face, sweep of the shaft, drive, running charge, impaling heave |
| `07-soldiers-strike-new-blows.jpg` | Soldiers holding their new blows: chop from above, backhand, overhand spear thrust, sweep |
| `08-web-build-finishing-blow.jpg` | The web build in headless Chromium (Compatibility renderer), with real clicks: "Finish him", the sweep and "FINISHING BLOW", the body down, the head lying beyond it in its helmet |

## The blows

Each weapon has a chain of three light blows, a heavy blow, a running blow
(strike while sprinting) and a finishing blow (`assets/data/combat_moves.json`):

| Weapon | Chain | Heavy | Running | Finishing |
|---|---|---|---|---|
| Sword | slash, backhand, chop | cleave (two men) | lunge | behead |
| Spear | thrust, thrust at the face, sweep (three men) | drive | charge | impale |
| Dagger | stab, cut, stab | stab | stab | throat |

- **What each blow decides:** its own reach, arc, damage, aim (a chop or a
  thrust at the face comes down on the head), how hard it knocks a man back,
  and how long it leaves him reeling.
- **Hit reactions:** a struck man is turned the way the blow went.
- **The soldiers:** they strike every blow of their weapon's chain, and its
  heavy.
- **Crits:**
  - **Chance:** 8 %, and more on a reeling man, from behind, with a heavy
    blow and on the head.
  - **Effect:** double damage and a moment of slow motion.
  - **When he lives:** he is left reeling.
- **Finishing blows:**
  - **Who:** a man who reels or is down to 30 % of his life.
  - **What happens:** it always kills and the world slows for 0.45 s.
  - **Severing:** the sword's takes the head, and a critical killing cut can
    take an arm.
  - **With Blood off in Options:** nothing is cut off.
- **Stamina:**
  - **Pool:** 150 (was 100), refilling at 36 a second (was 24) after 0.6 s
    (was 0.9).
  - **Blows:** 8 / 11 / 5 for the sword, spear and dagger (were 10 / 14 / 6).
  - **Running:** sprint 7 a second (was 10).

## Why it lagged, and what changed

There was no single regression. Measured on the battle before the Scaean
Gate, on the phone path (`--mobile --phone`), at each of the last five
versions:
- **Script, physics and animation work per frame** (`--bench`, headless,
  three runs each): 2.37, 2.30, 2.34, 2.60 and 2.62 ms. It grew 11 % with
  the bodies-with-weight round, and nothing else did.
- **Drawing** (`--bench`, Mobile renderer): 569 draw calls and about 590,000
  triangles in the oldest version and the latest alike.

But a phone plays the game in a browser, where everything runs on one
thread and scripts run several times slower than here, and each draw call
costs the processor. So the frame was cut where it costs most:

| Measure (same battle, phone path) | Before | Now |
|---|---|---|
| Draw calls a frame | 569 | 379 (-33 %) |
| Triangles a frame | 585,000 | 524,000 (-10 %) |
| Script, physics and animation per frame (ms, avg of 3 runs) | 2.62 | 2.28 (-13 %) |
| Soldiers' share of it (ms), just before and after their own changes | 1.24 | 0.95 (-23 %) |
| Bot run, gate (wall seconds, as fast as it goes) | 49.7 | 39.5 |
| Bot run, horse | 76.5 | 50.6 |
| Bot run, gate on a phone | 41.8 | 29.3 |

- **Shadows:** on a phone only figures within 18 m of the eye cast them
  (each figure drew six shadow casters into two cascades).
- **Animation rate:** figures beyond 12 m animate every other frame.
  - Skipped time is now caught up. Before, a distant figure animating every
    third frame also moved at a third of the speed. A new test watched that
    fail, then pass.
- **Soldiers:** men beyond 30 m step every other physics step. A man
  standing still is not swept against the world. Living men's positions are
  gathered once per step to keep them apart (before, every man looked at
  every other, the dead included).
- **Faces:** they move within 6 m on a phone, and their materials are only
  sent what changed (each send re-uploads a material).
- **Tuning lookups:** `Data.tune`, asked for numbers every frame, now
  remembers its answers.
- **Shader warm-up:** the blood effects are drawn once behind the loading
  screen, so the browser compiles their shaders there, not at the first
  blow.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 171 tests, 0 failed |
| New: `combat_moves_test.gd` (11: which blow, every weapon's set exists and animates in both views, aim, crit chance, who can be finished, what is cut off) | Pass |
| New: `combat_finish_test.gd` (8: a finishing blow takes the head, none on a strong man, none cut with Blood off, a spear sweep strikes two men, a running blow lunges, Trojans vary their blows, a crit leaves a man reeling, the dead push no one aside) | Pass |
| New: a figure animated on alternate frames keeps time | Failed with the skipped time not caught up (0.17 s against 0.33 s), passes now |
| New: tuning lookups answer the same when asked again | Pass |
| `--bot --god`: gate, horse `--noalarm`, cyclops, sirens; gate `--mobile --phone` | All five complete, no script errors |
| Web build in headless Chromium: the gate battle, and a finishing blow struck with real clicks | Boots, plays, severs; no page errors |
| Fixed on the way: "Lambda capture ... was freed" logged by the web build | A timer's closure outlived the blood emitter of a wound cleared away (and the freeze timer of debris cleared by the 24-piece limit, which more flying pieces now reach). They now call the node's own method, which goes with it. The headless gate start logs the error on the old code and not on the new |

## Not verified

- **On a phone:** the frame rate on a real phone. All measurements were
  taken on this machine; the browser build is checked in headless Chromium.
- **In motion:** the blows and finishing blows at full speed (judged from
  stills and the held poses).

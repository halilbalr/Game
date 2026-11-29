# Evidence: hands that hold their swords, faces with feeling, a stick that lets go

From the owner's notes (2026-11-28): the hands do not really hold the
swords; the joystick got stuck walking forward and nothing would stop it;
better facial expressions when characters speak, bring them to life.

Captured on the Linux engine (Forward+, software Vulkan). The figure
line-up is `--scene=figures`; its new `--strike=slash` has every armed man
strike and hold the blow, and `--mood=<mood> --talk` sets every face
speaking in one mood. First person is the gate mission with `--pose=sword`;
the new `--fp_strike=<kind>` holds the hero's blow.

| File | What it shows |
|---|---|
| `01-figure-grip-mid-blow-before-after.jpg` | A man holding a slash. Left, before: the hilt hangs out of the bottom of his fist. Right, now: the fist is closed round it, pommel behind, blade out of the front |
| `02-figure-grips-at-guard-sword-and-spear.jpg` | On guard, now: swords and a spear lying in the fingers |
| `03-hero-grip-at-rest-before-after.jpg` | The hero's sword at rest. Left, before: the hilt crosses the side of the fist, 66 degrees off. Right, now: the fingers wrap it |
| `04-hero-arm-in-blows.jpg` | Before, the end of a slash: a straight forearm running up across the view. Now: the end of a slash, the rest pose, and a thrust; the fist on the hilt, the forearm on its wrist, the arm within its length |
| `05-moods-while-speaking.jpg` | Andromache, a townsman and Paris, each speaking: still, angry, sad, glad, afraid, surprised |
| `06-angry-and-afraid-tuned.jpg` | After tuning: the angry brows come down and in (a V), the frown no longer shows the dark of the mouth at its corners |
| `07-dialogue-close-up.jpg` | In the game: Andromache's close-up at the start of the gate mission, speaking her line of grief; her inner brows drawn up |
| `08-stick-lifted-while-paused-in-the-browser.jpg` | The web build in headless Chromium, touch mode, real touch events. The thumb pushes the stick and the hero walks; pause; the thumb lifts while paused; resume: the stick is back at rest, and three seconds later he has not moved |
| `09-web-build-dialogue.jpg` | The web build (Compatibility renderer) at the same dialogue: the face shader runs there too |

## What was wrong, and what changed

- **Grip.** The fist was part of the forearm mesh, while the weapon turned
  at the hand joint to its own pitch. At guard the two nearly agreed; in a
  blow the grip came out of the side of the fist, up to 80 degrees off for
  the figures and 66 degrees off for the hero's arm at rest.
  - **Figures:** the fist is now its own piece on the hilt, under a wrist
    joint, and turns with the weapon. The armed forearm ends at the wrist.
    An empty wrist lies straight, and a reaching hand straightens it.
  - **The hero:** the fist sits on the hilt. The forearm runs from its
    wrist toward the elbow of a two-bone arm from a low right shoulder. The
    wrist bends at most 50 degrees, and the upper arm goes on to the
    shoulder.
  - **A blow past the arm's length:** the hand stays at that length and the
    view lunges forward (at most 0.1 m). Before, the forearm floated free.
- **Stuck stick.**
  - The touch controls were paused with the game. A thumb lifted during a
    pause (a cutscene's menu, the pause button) was never seen, so the stick
    kept pushing forward when play resumed, and nothing let it go.
  - They now stay awake through a pause, and let go of everything on pause,
    on losing focus and on leaving the screen.
  - A mission also starts with every action released, so a checkpoint
    restart cannot inherit a held key.
- **Faces.** Each line has a mood: the mission's own, or one read from its
  words. The mood drives the brows (raised or lowered, inner ends tilted,
  drawn together), the corners of the mouth, the cheeks and the opening of
  the eyes. On top of it:
  - **Speaking:** a brow flash on each stress, a blink at each pause, the
    eyes darting and now and then going off as he thinks.
  - **Listening:** listeners answer the speaker's mood at a third.
  - **Fighting:** men set hard as they strike and show pain when struck.
  - **Taken in a takedown:** terror, then pain.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 151 tests, 0 failed |
| New: `sword_grip_test.gd` (4 tests) | The two grip tests run against the old code: 80 and 66 degrees off, failing. Now all pass |
| New: `figure_face_test.gd` (9), `face_expression_test.gd` (6), mood data check | Pass |
| New: three stick tests in `touch_controls_test.gd` | Two failed before the fix (the stick still pushing after a lift during a pause; still held after leaving the screen), pass now; the third (a lost release) passed before and is kept as cover |
| Changed: `figure_life_test.gd`, the speaker's jaw sampled over 1.2 s of time instead of 40 frames | It failed 2 runs in 3 once the new face tests ran first: shaders were compiled by then, headless frames came about a thousand a second, and 40 frames were 40 ms, too short for a mouth to open. Now 3 in 3 |
| `--bot --god`: gate, horse `--noalarm`, cyclops, sirens; gate `--mobile --phone` | All five: MISSION COMPLETE, no script errors |
| Web build in headless Chromium: menu, Play, the gate dialogue, the stuck-stick case with touch events | Boots and plays; no page errors; the stick lets go |

## Not verified

- The faces in motion at full speed (judged from stills).
- The stick on a real phone (the fix is tested through the input events the
  phone sends).

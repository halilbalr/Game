# Evidence: smooth scenes, the stick, lip sync, more human faces

From the owner's notes (2026-11-27): scenes stutter between sentences, the
joystick gets stuck, the lip sync needs to be better, and faces should be
more human, with more detail.

Captured on the Linux engine (Forward+, software Vulkan) at 960 x 540.

| Shot | What it shows |
|---|---|
| `01-faces-before-and-after.jpg` | Top: the faces before. Bottom: larger eyes with an iris of fibres, a dark ring, a pupil and a catchlight; lashes; full arched brows with hairs; wider, fuller lips with a border and a line between them; a philtrum; painted planes (cheekbone light, shade along the jaw); the chin higher, so the face falls in thirds; a thicker neck; warm light under the skin where it turns into shade |
| `02-speaking-jaw-lips-teeth.jpg` | Mouths in speech: the jaw drops and the lips part on the dark of the mouth, with upper and lower teeth and a tongue |
| `03-one-unbroken-shot-across-two-lines.jpg` | Andromache's first line (top) and her second (bottom): the same shot, drawn a little nearer, with no cut or jump between them |
| `04-cyclops-eye-and-close-up.jpg` | Polyphemus's one eye with the new iris, in his close-up |

## What was wrong, and the fix

- **Stutter between sentences.** Two causes, both at the start of every line:
  - The close-up was restarted for every line, even the same speaker's, so
    the camera jumped back and eased in again. It now keeps one shot while
    the same person goes on, drifting in at a steadily slowing rate.
  - In a browser, Godot decodes an Ogg Vorbis voice in full on the main
    thread the first time it plays. Voices are now QOA-compressed WAV, which
    starts at once. A test fails if an Ogg voice comes back.
  - Also: the face lamp is lit once under the black of the opening fade, so
    the browser renderer builds its shaders before the first close-up.
- **Stuck joystick.** A close-up set the mission's "cinematic" flag, which
  puts the touch controls into watching mode. If Skip or a scripted shot
  ended the close-up first, the flag was never cleared, so the stick would
  not start again. Two regression tests, watched failing on the old code.
- **Lip sync.** Each line's track now carries two channels: how open the
  mouth is and how wide. The width comes from where the voice's energy
  sits (high for "ee", low for "oo"). Hums close the lips (m, b, p) and
  hisses leave the teeth together (s, f, sh). The track leads the sound by
  two frames, as a mouth does. In the game, the jaw and lips are moved in
  the vertex shader of the speaker's own head, and the dark of the mouth
  with its teeth shows in the gap.
- **Odysseus's voice.** He used to speak in the narrator's voice. He now has
  his own, a blend of two of the model's voices.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 109 tests, 0 failed |
| New: `dialogue_camera_test.gd` (two tests) | Failed on the old code, pass now |
| New: lip shape, two-channel tracks, no Ogg voices | Pass |
| `--bot --god`: gate, horse `--noalarm`, cyclops, sirens | All four: MISSION COMPLETE, no script errors |
| `--bot --god --mobile --phone`: gate, cyclops | Both: MISSION COMPLETE, no script errors |
| Voices re-rendered | 1011 s of speech, 108 lines, all with two-channel lip tracks |

## Not verified

- The stutter on a real phone or browser. The browser here renders in
  software at about one frame a second, too slow to time a hitch of a few
  hundred milliseconds. The fix follows from how the engine registers audio
  in a browser, not from a measurement.
- How the voices sound (no audio device).
- The lip sync watched in motion. It was judged from stills and its data.

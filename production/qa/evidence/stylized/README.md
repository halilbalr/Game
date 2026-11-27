# Evidence: stylised look, speech, acting in scenes

From the owner's notes (2026-11-27): make the graphics more like a modern
stylised action game without losing the realism; more human voices and
speech; much better animation during cutscenes.

Captured on the Linux engine (Forward+, software Vulkan) at 960 x 540, and
in the Compatibility renderer the web build uses.

| Shot | What it shows |
|---|---|
| `01-stylized-faces.jpg` | Figures lit in two broad, softly stepped tones with a rim of light and a soft highlight; richer colour; heads, hands and eyes a touch larger than life |
| `02-dialogue-close-up-andromache.jpg` | A line spoken in a scene: the camera cuts to a close-up of the speaker, softly lit by a lamp beside the lens, with no aim dot or gauges over the picture |
| `03-before-shield-in-the-shot.jpg` | Before the fix: the first close-ups caught the hero's own shield and arm, and the aim dot sat on her face |
| `04-giant-filmed-from-below.jpg` | Polyphemus speaking to the hero at his feet, filmed along his gaze down to him |
| `05-hero-answers-own-eyes.jpg` | Odysseus answering: the view is back in his own eyes, the bowl held up |
| `06-stylized-figures-realistic-world.jpg` | The stylised figures in the realistic plain before the Scaean Gate |
| `07-web-renderer-faces.jpg` | The same faces in the Compatibility (web) renderer; the figure stage has no sky there, hence the darker shade |

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 105 tests, 0 failed |
| New: `test_lip_level_reads_the_track_at_the_playback_time`, `test_every_recorded_line_has_a_lip_track`, `test_a_listener_turns_to_the_one_speaking_before_the_hero` | Pass |
| `--bot --god`: gate, horse `--noalarm`, cyclops, sirens | All four: MISSION COMPLETE, no script errors |
| `--bot --god --mobile --phone`: gate, cyclops | Both: MISSION COMPLETE, no script errors |
| Web build in headless Chromium | Loads; Play reaches the mission menu; no errors in the console |
| Voices re-rendered | 1029 s of speech; `lips.json` written for all five voice groups |

## Not verified

How the voices sound (no audio device here); the lip sync judged only by
its data and test, not watched in motion; frame rate on a real phone.

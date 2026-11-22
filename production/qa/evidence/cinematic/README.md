# Evidence: cinematic framing, more human voices, actions with weight

From the owner (2026-11-22): make it more cinematic, the voices more human,
and actions more realistic in feel.

| Shot | What it shows |
|---|---|
| `01-crane-into-the-eyes.jpg` | A mission opens on a crane down from the sky over the sea, ending in Odysseus' own eyes as the title card clears |
| `02-giant-from-the-cave-floor.jpg` | Polyphemus home, from low beside the fire, framed in his doorway |
| `03-strait-from-above.jpg` | The strait from high above before the ship goes in |
| `04-letterbox-in-troy.jpg` | Every story scene closes the frame to 2.39:1, in Troy as at sea; subtitles stay in the picture |
| `05-straining-at-the-ropes.jpg` | Bound to the mast, the wrists in the rope; spray off the bow |
| `06-voice-breaths-and-pauses.jpg` | Waveform of a re-rendered line: a breath before each sentence, pauses that vary with the punctuation |

## What changed

- **Cinema** (`src/missions/cinema.gd`): bars that close in for a scene and
  open after it, a vignette and film grain over everything, and a camera of
  its own for set shots (`Mission.shot` / `roll` / `cut`). Skip cuts a shot
  short; self-playing runs pass over them.
- **Voices** (`tools/audio/make_voices.py`): mortals keep the model's own
  pitch (the old resampling moved their formants with it); a soft breath
  before speaking and between sentences; pauses that vary with the
  punctuation; each sentence at a slightly different pace, the last a little
  slower; a warmer, less hissing tone. All 108 lines re-rendered.
- **Actions** (`Viewmodel`): what the hands hold goes down out of sight
  before the next thing comes up; each blow of the chop jars the view; the
  body leans into the stake and twists with it; under the ram the view sways
  and is carried out to the door; at the mast the body strains against the
  ropes; at the tiller it leans with the turn. The view settles on the thing
  being worked while Use is held. New sounds: chop, sizzle, the hiss of the
  eye, knead, rope, pour, gulp.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 99 tests, 0 failed; the sound test now also reads the sounds of the hands' work, and was seen failing on a missing one |
| Cyclops and Sirens, `--bot --god`, plain, `--mobile --phone`, `--web` | All six complete, no script errors |
| Gate and Horse (`--noalarm`), `--bot --god`; both with `--autoplay` | All complete |

## Not verified

How the voices and new sounds sound to a listener (no audio device here):
the changes are checked by waveform and level only. The feel of the camera
motion in the hand, which a still cannot show.

# Evidence: silent takedowns

From the owner's notes (2026-11-28): add silent takedowns of enemies,
especially in the Wooden Horse mission, thoroughly animated.

Captured on the Linux engine (Forward+, software Vulkan) at 960 x 540, on
the takedown stage (`-- --scene=takedown`), where the hero takes a watchman
or a sleeper through the real input path (Use) and a picture is saved at
chosen moments of the act (`--td_times`, seconds). `--td_preset=night` gives
the light of the Wooden Horse mission; `--td_view=side` a camera off to one
side (the hero has no body of his own to see from outside, so there the man
seems to struggle alone).

| Shot | What it shows |
|---|---|
| `01-takedown-standing-night.jpg` | 0.3 to 2.6 s, at night: the lunge, the hand over his mouth, his hands up at it, the knife, his knees going, laid on his back |
| `02-hand-over-the-mouth-and-the-knife.jpg` | The forearm across his cheek, his head pulled back, blood as the knife goes in |
| `03-the-victim-seen-from-the-side.jpg` | His body alone: seized, the spear falling, the struggle, sinking to his knees, on his back |
| `04-takedown-sleeper-night.jpg` | A sleeper: knelt over, he starts awake, struggles where he sits, goes still and slumps |
| `05-sleeper-seen-from-the-side.jpg` | The sleeper toppling over on his side |
| `06-first-try-camera-inside-his-head.jpg` | A first version, where the hero stood so close that the man's head, thrown back, swallowed the camera (fixed: the hero stands 0.78 m behind) |

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 120 tests, 0 failed |
| New: `combat_takedown_test.gd` (6 tests: from behind only while unaware, sleepers from any side, reach, aim, the order of the act) | Pass |
| New: takedown offered behind and not in front; the act silences him with no alert and frees the hero a step back; a sleeper taken where he lies | Pass |
| Changed: `test_blow_on_an_unaware_watchman_kills_silently`, which now waits for the takedown a blow from behind starts | Pass |
| `--bot --god`: horse `--noalarm` (desktop and `--mobile --phone`), gate | All three: MISSION COMPLETE, no script errors |

## Not verified

How it feels in the hand, at full speed (pictured in stills), and the sounds
(no audio device).

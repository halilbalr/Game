# Evidence: checkpoints, Anticlus held by the hands, blows and deaths that sound real

From the owner's notes (2026-11-28): after a death the game should go back
to the last checkpoint, not the start; Odysseus should silence the man in
the horse with his own hands; blows should sound more real, and so should
a man dying.

| File | What it shows |
|---|---|
| `01-defeat-offers-the-last-checkpoint.jpg` | Hector fallen in the battle before the gate: "From the last checkpoint" is the first choice, already selected |
| `02-resumed-at-the-battle.jpg` | Started from that checkpoint: the mission has caught up behind a dark cover and hands over at the battle |
| `03-anticlus-hands-over-his-mouth.jpg` | Left: both hands on Anticlus's face, his hands dragging at them, while the narration says so. Right: the dialogue camera on Diomedes while Odysseus holds on |
| `04-sounds-old-and-new-spectrograms.png` | Old and new, side by side. A spear wound before was a pitched drum-like thump; now it is a broadband blow with the wet pops of tissue after it. A death cry before was a long distorted vowel; now it is a gasp, a falling voice breaking into creak, and a rattling breath (the old fall is beside the new choked death) |
| `05-death-cry-final-spectrogram.png` | The final death cry, with the creak's hard clicks smoothed and the gasp quieter |

## The sounds

Rendered by `tools/audio/make_sfx.py` (no recordings):

- `hit_pierce`, `hit_cut`, `stab` and the knock under `hit_head` are built
  from low-passed noise: the weight of the blow with no pitch.
- Showers of tiny resonant pops make the wet give of the wound (`squelch`).
- Some variants have a bone or gristle crack (`crunch`), and a cut leaves
  spatter after it.
- `fall` is the knees, then the body's weight, dust and grit, the breath
  knocked out of him, and his gear clattering.
- `death` (8 variants, 1.4 to 2.7 s) runs a gasp, a cry that falls in pitch
  and breaks into creak (`fry`), in some variants a catch in the throat or a
  second weaker try, then the last breath going out through blood
  (`rattle`).
- `grunt` is less distorted, with the breath forced out and drawn back in.
- The battle and sack ambiences were rebuilt from the new cries.

They were judged by spectrogram and structure, not by ear: there is no
audio device on this machine.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 124 tests, 0 failed |
| New: `checkpoint_test.gd` (3 tests) | Failed before the checkpoint code existed (did not load), pass now |
| New: `test_a_ship_that_strikes_rock_is_fended_off_it` | Watched failing on the old code (drift 0.00), passing now |
| `--bot --god`: gate, horse `--noalarm`, cyclops, sirens | All four: MISSION COMPLETE, no script errors |
| Resumed from a checkpoint with the bot: gate at battle and patroclus; horse at anticlus, gate and deiphobus; cyclops at eye and run; sirens at song, strait_view and strait | All complete, each caught up within 15 s of game time |

## Fixed on the way

The ship could be left pinned against Scylla's cliff, bumping into it
forever, when she came to it at a bad angle. Resuming at "strait" showed
it, and so did a later full run. Now, when she strikes rock, the crew fend
her off: a push away from it, down its slope.

# Evidence: men who fight together, and more natural movement

From the owner's note (2026-11-29): make movement more natural and the
NPCs better: not following like sheep, but tactical and thinking.

Captured on the Linux engine (Forward+, desktop). The debug arena was
extended with `--gap=<m>`, which sets the Achaeans that many metres from the
player (run with `--scene=arena --allies=0 --size=6 --spectate --gap=10`).
"Before" is the previous commit's soldier, figure, battlefield and player
code, swapped in for the shot.

| File | What it shows |
|---|---|
| `01-six-men-on-the-hero-before-after.jpg` | Six Achaeans on the hero, from above, after the same time. Before: they come at him in a knot. After: two strike from in front and the rest stand round him in a ring, at his flanks and back |
| `02-from-the-side-before-after.jpg` | The same fight at eye height |
| `03-steps-ahead-aside-and-back.jpg` | The line-up stepping ahead, to the side and back (`--scene=figures --walk=x,y`): stepping aside, the legs part sideways instead of fore and aft |

## What changed

The rules are in `src/combat/tactics.gd`, pure functions with unit tests,
called from `Soldier` five times a second. The numbers are in
`assets/data/tuning.json`, section `tactics`.

- **Waiting their turn:** only two men strike at the hero at once. The rest
  stand in a ring 4.2 m from him, centred on his back and spreading round
  to his flanks, and step in when a place opens.
- **Footwork:** a man in reach keeps his weapon's distance (a spearman at his
  spear's reach, a swordsman closer). He sways in and out, circles and
  changes direction. He steps in to strike and steps back after (one blow in
  four for a raw man, four in five for a practised one).
- **Reading a blow:** a practised man who sees the hero wind up a heavy blow,
  or draw the bow, steps back from it or gets his shield up.
- **Nerve:**
  - It drains when a man is outnumbered close about him or badly hurt, and
    when a comrade falls (more when it is the captain).
  - Faltering, he gives ground behind his shield, away from the men pressing
    him. Broken, he runs.
  - After a few seconds he steadies and comes back.
  - Roles have a `grit`: the suitors little, the Myrmidons and the Cicone
    captain much.
  - Athena's aegis in the Bow now breaks the suitors' nerve, and they run
    across the hall.
- **Sharing out enemies:** a man counts an enemy already pressed by two of
  his side as further off, and one at his leader's throat as nearer. So
  enemies are shared out, and followers guard the man they follow.
- **Followers:** they walk in a loose wedge, two by two, in the frame of
  the way their leader is going, at his pace. When he only turns his head
  they hold their places, each watching his side.
- **Steps:** a man takes a moment to get going and slows into his place.
  His legs swing the way he moves: out and in stepping sideways, back
  giving ground.
- **The hero** walks slower backward (62 %) and to the side (85 %), takes
  longer to get into a run, and stops quicker than he starts.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 202 tests, 0 failed |
| New: `tactics_rules_test.gd` (7 unit tests) | Pass. The ring spreads evenly within its arc and each man keeps his place in it. Enemies are shared out and a leader guarded. Nerve drains when outnumbered or hurt, less in a harder man, and comes back at even odds. Low nerve falters, lower runs, a captain's fall shakes more. A practised man reads a wound-up blow and a raw one does not. Followers go two by two, beside and behind |
| New: `tactics_test.gd` (5 integration tests) | Pass, five runs in a row. Run against the previous commit's code, four fail: no man worked round the hero (0 of 6), none gave ground from a wound-up blow (1.87 m to 1.87 m), all four went for the same man (4 near, 0 far), and the followers swung 7.1 m round the hero when he only turned his head. The fifth (giving ground and coming back) cannot run on the old code, which had no nerve |
| Fixed on the way: `combat_finish_test.gd` | `test_no_finishing_blow_on_a_man_still_strong` failed about one run in five, on the old code as well: the slash lands on the head, a critical cut to the head (18 %) kills, and a critical killing cut may take the head. It now checks what it is about, that the blow was not a finishing blow |
| `--bot --god`: the Cicones, the Bow, gate, horse `--noalarm`, cyclops, sirens; gate `--mobile --phone` | All seven complete, no script errors. Fights take a little longer now that men give ground and wait their turn (the Cicones 394 s of game time, was 348) |
| Cost, phone path (`--bench`, gate battle, `--mobile --phone`, headless, three runs each) | Soldiers' share of a frame 1.13 ms (before 1.04, which itself ran between 0.96 and 1.18); the whole frame 2.44 ms (before 2.38). A first try cost 1.17 ms, because the men waiting their turn kept shuffling and had to be moved every frame; they now stand in their places. Drawing is unchanged |
| Web build in headless Chromium: the Cicones | Boots and plays to the first objective; no page errors |

## Not verified

- **By a person:** how the fights feel. They were watched in stills and run
  by scripts. Being surrounded makes them harder; the two-attacker limit is
  unchanged.
- **Motion:** the sideways and backward steps in motion. They were judged
  from stills; the leg swing follows the direction of travel by
  construction.
- **On a real phone:** the frame rate. The cost on the phone path was
  measured on this machine (see Runs).

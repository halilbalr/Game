# Evidence: the duel pass (Paris and Menelaus, Iliad 3)

The owner's report (2026-12-07), playing The Duel: "In the duel he keeps
attacking me during the cutscene where he has lost, fix that, and show
physically what happens to him in the cutscene too. Make the fight longer,
with dialogue from the poem and more action; right now it was only two
blows and then you won."

## What was wrong, and what changed

| Complaint | Cause | Change |
|---|---|---|
| Paris attacks during the scene where he has lost | Nothing stopped him: a scene locked the hero's moves and blows, but Paris kept his fighting brain, so he went on striking the hero while the lines were read. | `Soldier.yield_fight` / `resume_fight`: while a scene in the duel plays he neither thinks, strikes, moves of his own accord nor takes a blow. `tests/integration/duel_yield_test.gd` (seen failing first: 2 blows struck and 3.68 m moved by a man who should have been still). |
| Two blows and it was over | Paris had 40 % of his life to lose before he was spent, at a damage share that let two blows do it. | The fight follows the poem in four turns, numbers in `duel.json` `tuning`: Paris casts his spear first (Block it), Menelaus prays and casts; the swords, with lines from the poem as Paris weakens (Menelaus's taunt, Paris's answer, the hosts cheering their man); the sword breaks on Paris's helmet; Paris on his knees to be seized by the crest (and if he is not, he rises and must be staggered again). |
| Not shown what happens to him | The ending was narrated over a wide shot; Paris knelt and vanished. | The taking is acted: Menelaus drags him backward by the crest, his hand on it; Paris drops his shield and claws at the strap that chokes him; the strap breaks, the empty helmet comes away in Menelaus's fist and is held up, then flung to an Achaean who catches it and holds it high; Menelaus comes back with a spear, the mist closes on Paris and he is gone. The sword's breaking is a seen blow on the helmet's ridge that drops Paris to his knee. |

All the new lines are voiced (`tools/audio/make_voices.py`, `LATER_LINES`, so
the older voices keep their seeds).

## Found while filming, and fixed

Each capture below was read back, and each of these was found in one:

- **The hand did not reach the crest** (`01`): at 1.05 m between their feet
  Menelaus's arm fell 0.43 m short, and he walked beside Paris with his
  shield up. Now he hauls in a stance of his own (leaning back, shield swung
  low) at 0.62 m, filmed from his right. `tests/integration/duel_drag_test.gd`
  reads the distance from `duel.json` and fails if the hand is more than
  6 cm off the crest (seen failing at the old distance, 0.43 m off).
- **The view dropped back to the hero's eyes mid-line**: each shot had a
  fixed length, shorter than the line read over it (the helmet shot 5 s
  under an 11.5 s line). Shots over lines now last as long as the line's
  recording (`_line_seconds`). Checked by the captures, not by a test.
- **The close-up lost him** (`12`): the camera stood still while Paris was
  dragged out of the picture. It is now held in Paris's own frame.
- **The mist was a white-out** (`13`): the scene's fog thickened to 0.05 and
  the screen went white; Paris could not be seen being taken. Now 0.012, the
  camera outside the cloud, and the mist a thin veil that closes dense on him
  for the moment he vanishes, then thins away.
- **The flung helmet was never seen**: it landed 60 m off among no one. It
  now flies to the nearest Achaean, who catches it.
- **The blow that breaks the sword was not seen**: the camera stood beside
  Menelaus's head, so only Paris flinching was in the picture, and he fell
  out of it when he went to his knee. Now a side shot of both men that
  follows him down (`15`, `16`).

Found in the bot runs below, and fixed:

- **Paris's answer was cut off, or never spoken**: on a computer the bot took
  him from his answer's mark (64 %) past the shatter mark (45 %) in one
  second, and the sword broke over his line (`paris_4` at 112 s,
  `sword_breaks` at 113 s; the line is 7.9 s). On a phone both marks went by
  while Menelaus's taunt was spoken, and Paris's answer was never heard.
  Now every line of the fight is heard to its end before the sword breaks:
  past the mark he fights on, held there, until it has been.
  `tests/unit/missions/duel_swords_test.gd` (seen failing first under the
  old rule: the fight ended over the line, and he was let fall to 35 % where
  he should have been held at 45 %).

## Bot runs

`--fixed-fps 60 -- --mission=duel --bot --god --verbose`, headless, after
the last change. Both complete, no script errors, every line in order:

| Run | Lines of the fight (game seconds) | Sword fight | Mission |
|---|---|---|---|
| Computer | `paris_2` 90, `menelaus_4` 104, `paris_4` 115, `sword_breaks` 124 | 34 s | complete, 230 s |
| Phone (`--mobile --phone`) | `paris_2` 90, `menelaus_4` 101, `paris_4` 112, `sword_breaks` 122 | 32 s | complete, 228 s |

Before this pass the sword fight was two blows; before the last fix it was
23 s on a computer with Paris's answer cut to one second.

## Pictures

Forward+ (a computer), the mission's own camera, stopped at a checkpoint so
the scenes play as a player sees them (`--shot ... --stop=<mark>`).

The fight, in the order it is played:

- `14-sword-fight-paris-on-guard.jpg`: the swords, from the hero's eyes;
  Paris on guard behind his shield, his life bar barely touched, his first
  line of the sword fight read as they fight. (The spear casts before it are
  played but not pictured: filmed from 18 m they show nothing.)
- `15-blow-on-the-crest-sword-shatters.jpg`: the side shot: Menelaus's
  blade on the ridge of Paris's helmet, the shards flying off it.
- `16-paris-down-on-one-knee.jpg`: Menelaus empty-handed, Paris down on one
  knee under his crest, in the same shot.
- `17-seize-him-by-the-crest.jpg`: back to the hero's eyes; the prompt to
  hold and seize him by the crest while he is dazed, over Menelaus's cry to
  Zeus.

The taking:

- `01-drag-before-hand-short-of-crest.jpg`: before; Menelaus beside Paris,
  his hand nowhere near the crest, Paris's shield filling the picture.
- `02-drag-hand-on-crest-shield-dropped.jpg`: after; his hand on the crest,
  Paris on his knees, hands at the strap, his shield fallen on the ground.
- `03-drag-close-strap-choking.jpg`: the close-up that goes with him: the
  strap under his chin, both hands at it, the fist in his crest above.
- `04-empty-helmet-held-up.jpg`: the strap broken; the empty helmet held up,
  Paris bareheaded below.
- `05-helmet-flung.jpg`: the helmet in the air toward the Achaeans.
- `06-helmet-caught-achaeans-cheer.jpg`: caught and held up, the host
  cheering with raised spears.
- `07-mist-rises-menelaus-charges.jpg`: Menelaus coming back with the spear;
  Paris lifted in the thin mist.
- `08-mist-closes-on-paris.jpg`, `09-paris-gone.jpg`: the mist closes on him;
  when it opens he is not there.
- `10-menelaus-seeks-him.jpg`: the mist gone, Menelaus alone looking about,
  Paris's shield on the ground where he dropped it.
- `11-agamemnon-claims-victory.jpg`: the wide shot over Agamemnon's claim.
- `12-close-up-before-follow-fix.jpg`, `13-mist-before-whiteout.jpg`: the
  two faults above, as filmed.

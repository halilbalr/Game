# Evidence: two poems, scenes like film, faster fighting

Captured on 2026-12-22. The owner asked for every part of the dynamics and
graphics to be improved, the missions to be split between the *Iliad* and the
*Odyssey*, better play, cinematic cutscenes with better animation, a more
fluid way of fighting with something of modern first-person parkour fighting
in it, and great care for the faces when people speak.

All pictures were rendered with Mesa's software renderers on a machine with
no graphics card, from the game's own mission cameras or debug stages,
1280 x 720 unless noted. "Before" is the game as it was before this pass
(the commit before `aa951b6`), the same scene at the same moment.

## What went in

- **Two poems.** The title page opens on the *Iliad* (four episodes) and the
  *Odyssey* (five), each with its own page, view and progress.
- **Fighting.** Blows run into each other from wherever the hand is; a kick,
  a slide, a dodge that slows the world, men thrown into walls and into each
  other, felled and finished on the ground.
- **Film.** Each spoken line is cut into pictures: over the shoulder, in
  close, across to the listener. Long lenses, focus drawn, a lamp for the
  face, the hero himself in the picture. The turns of the story are staged
  shot by shot.
- **Faces.** Thirteen moods built from eleven movements and 21 baked shapes,
  changing phrase by phrase inside a line; lips from the voice's own track;
  listeners who answer with their faces; hands that go with the words; tears.
- **Figures.** Closed bronze over the shoulders, guards that go with the arm,
  helmets with room for the ears, necks that end in the collar, horses that
  walk and trot.

## Pictures

| File | What it shows |
|---|---|
| `menu_first_page.jpg`, `menu_first_page_phone.jpg` | The first page, on a computer and on a phone |
| `menu_iliad.jpg` | The *Iliad*'s page |
| `menu_odyssey_web.jpg` | The *Odyssey*'s page in the packed web build in Chromium, reached with the arrow and Enter keys |
| `scene_menelaus_challenge_before.jpg`, `scene_menelaus_challenge.jpg` | Menelaus calls Paris out, before and after |
| `scene_paris_answers_before.jpg`, `scene_paris_answers.jpg` | Paris answers, before and after |
| `scene_andromache_over_hector.jpg`, `scene_andromache_close.jpg`, `scene_hector_listens.jpg` | One talk in three pictures: over his shoulder, her face, his face as he hears it |
| `scene_patroclus_struck.jpg` | Apollo has struck; Patroclus against the sun |
| `scene_sack_two_shot.jpg` | Odysseus and Menelaus inside the opened gate |
| `scene_cyclops_curse.jpg` | The Cyclops prays to Poseidon |
| `scene_ismarus_evening.jpg` | Ismarus as the sun goes down |
| `scene_footbath.jpg`, `scene_eurycleia_knows_him.jpg` | The washing of the feet; the nurse knows the scar |
| `faces_menelaus_moods.jpg`, `faces_penelope_moods.jpg` | The thirteen moods while speaking. Rows: neutral, warm, glad, sad, pleading; angry, scornful, stern, afraid, urgent; surprised, pain, fierce |
| `fight_open_to_finish.jpg` | A reeling man, marked to be finished |
| `fight_kick.jpg` | The kick |
| `fight_fallen_men.jpg` | Men on the ground, one still standing |
| `horses_of_rhesus_led.jpg`, `horses_web_renderer.jpg` | The white horses following abreast at night; the same horses in the web renderer |
| `web_colour_before.jpg`, `web_colour_after.jpg` | The web renderer's colours before and after the fault below was put right |
| `cloak_through_guard_before.jpg`, `cloak_after.jpg` | A cloak that cut through the shoulder guard, and one that falls from the collar |

## Defects found and fixed

| Defect | Cause | Now |
|---|---|---|
| Colours far too dark and red in the web build | Vertex colours were read in the wrong colour space there | Same colours as on a computer |
| Penelope, or an oarsman, moved the lips to the teller's words | A line with no speaker matched the first figure with no name | The teller is nobody in the picture |
| People who sat down were filmed above their heads | Heads were measured before they had sat | Measured where they come to rest |
| The listener's neck burnt out white | The face's lamp hung behind their head | Nearer and dimmer when somebody stands close |
| Menelaus was not to be seen when he spoke in the sack | The cause was not written down | The meeting is staged: he stands before the hero with his men behind him (`scene_sack_two_shot.jpg`) |
| Men held fast by curving walls | Each wall in turn took his whole pace | He is turned along them |
| Tunic, sleeve and cloak through the bronze | Armour cut to other shapes than what is under it | Measured from the body and the sleeve |
| Ears and hair through the helmets | Cheek pieces cut to the old sculpted head | The sides swell over the ears |
| Lashes of Menelaus and Diomedes hanging in the air 80 cm beside their heads | One broken target in MakeHuman's data | The bake drops such points; the body was baked again |
| Broad bands of hair colour round the eyes, like paint (`lashes_before_after.jpg`) | MakeHuman's lash strips are 5 mm wide and meant to carry a picture of single hairs | The bake draws them in to a line of a millimetre or two, darker than the hair; nothing else of the eight bodies changed |
| The lobe of the ear through the cheek piece | The bronze was cut in too few pieces there; the test looked only straight from the side, and too sparsely | Finer bronze; the test looks from three sides, densely |
| Speckles over bronze and skin in close-ups (`shadow_speckle_before.jpg`, `closeup_bronze_after.jpg`) | The width of the sun's shadow edge was guessed from a few samples a pixel | An even edge of 16 samples |
| Bronze and faces darker at the highest quality than at the middle one | The engine's large bounced light (SDFGI) took the sky's light off whatever moves | Taken out; the highest quality is also cheaper to draw |
| Two tests of the enemies' tactics failed once in many runs | They threw real dice | The same throws every run; what they ask is unchanged |
| The web page's front picture missing in a fresh build | It lay only in the build folder | Kept in `tools/web/` |
| One run in 27 of the bots stood by a house on the Scaean Way until time ran out | Houses are hollow: 618 of their floors counted as walkable ground no way leads to. Close against the wall the nearest ground was the floor within, and the way was looked for from there | Those floors are taken out of the walkable ground (`Walkable`). Of 40,000 standing places in the city 34 were sent into a house before, 1 after |
| Blows, kicks, shield and the silent takedown went through house walls, both ways | Only the hero's own blade looked for a wall between | Everybody's does; a man kept off by a corner walks round it |
| "Take spear" shown to a hero who carries all he can | A spear on the ground was offered to anybody | Offered only when there is room for it |
| The web page's title out of reach above the screen on a phone and in a low window | Content taller than the screen was centred, so that it began above the top | It begins at the top and scrolls; Play is on the first screen at the six sizes looked at |
| Script errors in one run of Ismarus (12) | The camera asked where the head was of a man who had lost it | Answered from his shoulders |
| Weapon's name over a scene | The label did not know of scenes | Hidden with the rest |

## Run results

| Check | How | Result |
|---|---|---|
| Tests | `tests/run_tests.gd`: 454 tests, 62,982 checks, 0 failed | OBSERVED |
| All nine missions, computer | `--mission=<id> --bot --god --noalarm`: 9 of 9 reach their ending, 0 script errors | OBSERVED |
| The same on a phone | with `--mobile --phone`: 9 of 9, 0 errors | OBSERVED |
| The same in web mode | with `--web`: 9 of 9, 0 errors | OBSERVED |
| Packed web build | Chromium, software WebGL: starts, both poems' pages by keyboard, the duel begins, 0 errors | OBSERVED |
| Frame rate on a real computer or phone | no graphics card here | NOT VERIFIED |
| How the fighting feels in the hand | needs a person | NOT VERIFIED |
| How voices, music and blows sound | no sound device here | NOT VERIFIED |

The bot cannot be hurt and never sneaks: it shows that each mission can be
finished, not that it is fair or fun. In about 2 of 215 bot runs at the
highest speed during the pass the engine itself crashed in its sound thread
(signal 11); it has not been seen at normal speed, and not in the 27 runs
above.

An earlier round of the same 27 had one run that did not reach its ending:
the horse on a computer, held up on the Scaean Way. Looking for it, 52 starts
of the sack with a watch on the hero gave three men standing still, none at
that very spot: two over a spear they had no room for, and one the bot had
itself pressed into the angle of two walls (a player walks out of it; the bot
now tries both sides). What held the first was found by standing the hero
there: the walkable ground nearest to him was the floor within the house. With
all three mended, 48 of 48 starts went past, and the 27 runs were made again.

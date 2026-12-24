# Evidence: the river and the shades

Captured on 2026-12-24. The owner asked for two new missions, one for the
*Iliad* and one for the *Odyssey*, of the highest quality in animation and
everything else; for improvements found on the way to be carried to the rest
of the game; and for their own repositories, old and new, to be gone through
for what the game can use, the lip-sync one by name.

All pictures were rendered with Mesa's software renderers on a machine with
no graphics card, from the game's own mission cameras or debug stages.

## What went in

- **Achilles and Hector** (*Iliad* 21, 22 and 24): the fight in the ford,
  Lycaon and Asteropaeus, the river that rises against him, the chase under
  the wall, the long duel, and Priam in the hut.
- **The House of the Dead** (*Odyssey* 11): see `hades/README.md`.
- **Mouths that make the sounds.** Rhubarb Lip Sync listens to every recorded
  line in the game; the lips take the shape of what is said.

## Pictures

The House of the Dead has its own list in `hades/README.md`.

| Picture | Shows |
|---|---|
| `achilles/ford_the_bank.jpg`, `ford_in_the_water.jpg` | The fight on the bank and out into the ford, in play |
| `achilles/lycaon_takes_the_spear.jpg`, `lycaon_pleads.jpg` | Lycaon holds the spear away and begs |
| `achilles/achilles_asks_his_name.jpg`, `asteropaeus_answers.jpg` | Asteropaeus, grandson of a river, comes out against him |
| `achilles/river_rises.jpg`, `river_answered.jpg` | The Scamander speaks to him, and is answered |
| `achilles/river_turns_brown.jpg`, `river_rises_on_him.jpg`, `wave_before_him.jpg`, `wave_breaks.jpg` | The river in its anger, filmed and in play |
| `achilles/fire_on_the_banks.jpg`, `fire_achilles_comes_out.jpg` | Hephaestus burns the banks, and he comes out of the water |
| `achilles/hector_alone_at_the_gate.jpg`, `priam_on_the_wall.jpg`, `priam_pleads.jpg` | Hector stays outside; his father calls to him |
| `achilles/scales_sink.jpg`, `deiphobus_who_is_athena.jpg` | The scales, and the brother who is not his brother |
| `achilles/hector_the_last_blow.jpg`, `hector_struck.jpg`, `hector_falls.jpg` | The opening at the collarbone |
| `achilles/dragged.jpg`, `hecuba_on_the_wall.jpg` | Behind the chariot, and his mother seeing it |
| `achilles/priam_at_the_door.jpg`, `achilles_speaks_to_priam.jpg`, `achilles_weeps.jpg` | The old man in the hut |
| `achilles/body_is_given_back.jpg`, `hector_on_the_wagon.jpg`, `achilles_offers_truce.jpg`, `priam_answers.jpg` | The body carried out, and the days for burying him |
| `web/odyssey_page.jpg`, `house_of_the_dead_in_chromium.jpg` | The packed browser version: the six episodes, and the new one begun |
| `web/flood_in_the_browsers_renderer.jpg` | The river's flood with the lighter renderer that browsers use |
| `carried/ram_*.jpg` | The Cyclops: the men go first, he hangs under the ram, his own view past the giant's hand, the giant speaks to it, he hears it |
| `carried/nurse_and_beggar.jpg`, `nurse_knows_him.jpg` | The Bow: cloth, a seat that is sat on, a face that knows him |

### Carried to the rest of the game

| What | Where it shows |
|---|---|
| Tunics, robes and mantles of cloth that was draped on each body by simulation, with skirts that swing, are lifted by the legs and take the wind | Everyone without armour, in every mission |
| No gap between chin and neck when somebody looks up | Every face in a close-up |
| Veils of one piece of cloth, pinned over the brow, that turn with the head and lie on the shoulders | Hecuba, Penelope, Anticleia and every veiled woman |
| Fire made of tongues of flame | Every torch, hearth, brazier and burning house |
| A blow coming from outside the picture glows at that edge of it; none is wound up for less than 0.45 s | Every fight |
| A champion's rush: he backs away, gathers himself, and comes at a run | Aeneas, the captain of the Cicones, Asteropaeus, Hector |
| Water that slows and splashes | The river, and the shores of the Cicones and the Cyclops |
| Soldiers who follow their way over any ground | Every battle |
| The camera keeps clear of the listener's head, of raised shields, and of either man's spear | Every conversation and every portrait |
| A speaker's hands stay under his chin, and one who speaks seated looks up: nothing hides the face | Every conversation |
| Arms in sleeves are raised no higher than the cloth goes | Everyone in a tunic or robe |
| Spray made of small drops drawn out the way they fly, in place of round puffs | Every river, shore and ship |
| Smoke that billows | Every hearth, pyre and burning town |
| Dust and spray the sun shines through: gold against a low sun, not the colour of the sky behind | Every fight, chariot and shore |
| A spear stood on its butt stands upright, clear of its owner's face | Every spearman at ease or on watch |
| A camera shut in by a shield looks round the speaker for a clear view before it settles for a hidden face | Every conversation |
| A shield can be slung on the back by its strap | Achilles with Lycaon at his knees |
| The bearer's side of a shield: tanned hide to the edge, the rim folded over it, arm band and strap | Every round shield, and the hero's own as he lifts it |
| Those who sit on a chair or a bench sit on it, feet on the floor | The suitors at their tables, the beggar on a stool he now has, Achilles, Priam |
| The hero speaks to whoever is at his feet, not to the man standing across the room | Odysseus hushing Eurycleia |
| A picture of two holds both heads when one of them kneels | Every conversation |
| Headbands and diadems are drawn tight round the wearer's own hair | Everyone bareheaded |
| Worn metal is not a perfect mirror, so gold is not black in a dark room | All metal |
| Hair in strands that fall from the crown, and none on the ears | Everyone bareheaded |
| The skin of the throat goes with the jaw | Everyone who shouts or speaks |
| A shield that is dropped topples, rolls and lies flat | Every fight |
| Spears in the ground close to the lens are left out of the picture | Every scripted shot |
| The escape under the ram: the man hangs under a ram that walks, past the hands of a giant who kneels and feels for him, and hears him speak to it | The Cyclops |
| Sheep that walk, graze, chew, lie down and bleat, in curled wool | The Cyclops's cave, the Cicones' fields, and the two led down to the dead |

## Defects found and fixed

Found by looking at the pictures and by playing, each fixed in the code and,
where a test could hold it, given one that was seen to fail first.

| Seen | Cause | Now |
|---|---|---|
| Speakers in grief, fear or pain held a hand before their own face (up to 78 of 140 moments) | The gestures were made for calm speech | `Gesture.under_chin`; `speaking_hands_test` |
| A spear across Hector's face, a shield before Achilles's | The camera weighed only the speaker's own spear | Both men's spears and shields count, in talk and in portraits; `film_test` |
| Lycaon begged for his life behind the hero's shield | Every place for the camera was blocked, and the first blocked one was taken | It looks round him first; the shield goes on the hero's back; `film_test` |
| Achilles sat *in* his chair, the seat at his waist; the suitors on the floor behind their benches | The only sitting pose was for the ground | The stance `seated`; `seated_test` |
| Odysseus told Telemachus, seven metres off, to be silent, with the nurse at his feet | Only people on their feet could be spoken to | `Humanoid.can_listen`; `film_test` |
| Priam's diadem came out of his hair in black pieces | A plain ring, sunk in the hair; metal with nothing to mirror | `MHBody.bound`; `hair_band_test` |
| Dust round Hector's chariot was lavender | Lit by the sky behind the eye only | The sun shines through it |
| Fire hung above the burning elms in loose drops | One flame per tree, over it | Flames that cling to the crown; `fire_test` |
| Spray like snowballs | Round puffs | Drops along their flight |
| The oak stood in the chariot's way, the body floated and faced the wrong way | The route was laid without the ground under it | The route goes round, he trails by the feet |
| The bot stood outside the hut wall with the body to fetch | The next goal was beyond a wall the paths do not cross | The way leads out by the door first |
| Sleeves turned inside out on raised arms | The upper arm went higher than the cloth | `Humanoid.SLEEVE_LIFT` |
| A gap under the chin of one who shouted | The throat stood still when the jaw went down | A blend shape of its own for the throat; `mh_body_test` |
| Nothing inside the open neck of a tunic | The skin there had been taken out as hidden | It is kept; `garment_test` |
| Dropped shields stood on edge or sank in the ground | They fell like a point, not like a disc | `dropped_gear_test` |
| White specks in fair hair | What a surface is made of is written in its alpha in tenths; a hair under 1.0 was read as the tenth below | Read with some slack |
| For one frame a white spot burnt on the seer's breast | A power of a number just under zero, which the glow then spread | Never under zero; the same moment was filmed again and is clean |
| For one frame Odysseus's own neck filled the picture, when the film gave him back his eyes | The figure that plays him in the film was put away a frame later than the camera | In the same moment; `film_test` |
| The sheep were stiff blocks that rocked along | One rigid mesh, moved up and down by hand | `Sheep`; `sheep_test` |
| The belly of the ram was a sheet of cloth before the eyes, the giant's hand a box, and he spoke to his ram afterwards, seen from behind | Made before there were sheep or hands to show | The ride is played and filmed with the real ram, giant and hero; `cyclops_escape_test` |
| The river in flood looked like clouds lying on the water, and the wave like a white bank | One pattern of foam stretched over a river twice as wide, laid on evenly | Mud with threads and rafts of foam that go by with the stream, chop, foam against whatever stands in it, a crest that leans over and throws spray (stage `--scene=river`); `river_flow_test`, `wading_test` |
| Going under the wave he saw the blue sea and the trees through the mud | The brown closed over him too slowly and too thin, and a little after the water did | It closes at once, and the water stands where it is drawn |
| Once in some sixty runs the last Trojan at the ford was nowhere to be found, and the mission stood still | A blow's shove was added to a man's speed at every step until it died away: a heavy spear thrust sent him 172 m off, the hardest over 400 m, in every fight in the game | A blow drives a man back by metres, 0.9 for a common one and at most 3; `fluid_combat_test`. A man who has fled out of sight steadies and comes back, and the marker shows the last man when he stays far off; `fight_rejoin_test` |
| Skin came through the tunic over Hector's collarbones as he lay on the wagon | The cloth there goes with the arms, and his are crossed | Where no opening shows it the skin lies deep inside, or is not there; `garment_test` |
| A broken spear on the plain stood across a picture as a square beam | It was a box, and drawn in a batch that the film did not look through | Round, splintered, and left out when it is near the lens; `dropped_gear_test` |
| The giant's knees were open tubes, and rags of his mantle stood up round his neck | The sculpted leg ended without a cap; the mantle was cut for another body | Capped; the mantle is gone |
| Two shots that overlapped left the hero unable to move when the dead came | The second gave back what the first had taken | `Mission.shot` remembers what he had before the first; `film_test` |
| The dead never ran after him | The watch at the pit drew them back into its ring | They are let go; `hades_run_test` |

## The owner's repositories

Every repository of the owner's was listed; those that could bear on a game
were read.

| Repository | Licence | What came of it |
|---|---|---|
| rhubarb-lip-sync | MIT | **Used.** Built from the owner's fork and run once, offline, over all recorded lines. What it hears is written as letters into each mission's `lips.json`; nothing of the program ships in the game |
| gamedev-craft | MIT | **Used** as a list to check against. From it: at most two attack at once (the game had it), a least wind-up of 0.45 s, attackers outside the picture are shown, a champion's rush that is telegraphed for 0.8 s |
| bonedry, cinematic-skill, lemo-opuscar-filmstyles- | | Read, not used: they write prompts for AI video or web pages, not game scenes |
| iris, blender-anything | | Not used: need a service or a program window this work has no use for |
| VoiceStudio | AGPL | Not used: its licence would bind the game, and the voices are made with Kokoro already |
| sculta | GPL | Not used: its licence would bind the game |
| gtavi-claudecode | | Not used: a browser game in another engine |
| GodotOceanWaves, SunshineClouds2, Waterways, JoltPhysics, recastnavigation, Effekseer, Terrain3D, spatio_temporal_voxel_layer | | Judged in an earlier pass: `../fork-pass/README.md` |
| blender, polyhavenassets, map-anything, UniRig, Hunyuan3D | | Judged in an earlier pass: `../polyhaven/README.md` |



## Run results

| Check | How | Result |
|---|---|---|
| Tests | `tests/run_tests.gd`: 578 tests, 67,601 checks, 0 failed (a script error now fails the test it comes in) | OBSERVED |
| All eleven missions, computer | `--mission=<id> --bot --god` (`--noalarm` for the horse): 11 of 11 reach their ending, 0 script errors | OBSERVED |
| The same on a phone | with `--mobile --phone`: 11 of 11 reach their ending, 0 script errors | OBSERVED |
| The same in web mode | with `--web`: 11 of 11 reach their ending, 0 script errors | OBSERVED |
| The ford of `achilles` over and over | 20 runs: all go on to Lycaon, no Trojan ever farther than 29 m from the hero. Before the mending: 60 runs went on too, one other stood still; in 16 of the 36 looked at closely somebody was over 40 m off, the farthest 109 m | OBSERVED |
| Packed web build | Chromium, software WebGL: starts, both poems' pages by keyboard, a mission begins, 0 errors | OBSERVED |
| Frame rate on a real computer or phone | no graphics card here | NOT VERIFIED |
| How the fighting feels in the hand | needs a person | NOT VERIFIED |
| How voices, music and blows sound, and whether the lips keep time with them to the ear | no sound device here; the shapes are checked against the recordings' own times | NOT VERIFIED |

All 33 were run on the final code, after the change to how far a blow drives
a man. The ford was then played over and over by itself (below).

The bot cannot be hurt and never sneaks: it shows that each mission can be
finished, not that it is fair or fun.

## Left as it is

- Polyphemus still has the figure sculpted in code of the earlier versions. He
  is the one person in the game without a MakeHuman body, and a close look at
  his face beside the others shows it.
- At the lowest graphics setting on a phone or in a browser everyone has the
  lighter sculpted figure.
- The browser version is larger: 131 MB to load against 107 MB before. Most of
  it is the voices of the two new missions.

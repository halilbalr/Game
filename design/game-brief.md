# The Odyssey — Game Brief

*Design record for the project at `modes.workflow: minimal`. This file replaces
per-system GDDs; see `.claude/docs/workflow-modes.md`.*

## One line

A first-person telling of the siege of Troy, after Homer: fight as an Achaean
attacker or a Trojan defender in a Late Bronze Age city rebuilt from the
excavations at Hisarlik.

## Pillars

1. **Homer's story, told from inside it.** Missions are episodes from the
   *Iliad*, the *Odyssey* and the Epic Cycle, played by the hero who lived
   them, with the people who were there.
2. **A real Bronze Age.** The city follows Troy VI/VIIa as excavated; arms and
   armour are Late Bronze Age Aegean and Anatolian. No iron swords, no
   hoplites, no catapults, no cavalry.
3. **War as the poem shows it.** Close, bloody and personal. Spears first,
   swords when the spear is gone, shields that matter.
4. **Gods felt, not seen.** Omens, voices and luck. The world stays grounded.

## Two poems

The missions are divided between the two poems they come from
(`assets/data/campaigns.json`, `Campaign`). The title screen offers THE ILIAD
and THE ODYSSEY; each has its own page, its own view, its quotation and its
episodes in Homer's order, by book. A mission that has been finished is
marked and remembered, a page opens on the first one that is not, and a
victory offers the next of the same poem.

| Poem | Episodes, in order |
|---|---|
| **The Iliad** | The Duel (3), Diomedes' Day (5), The Night Raid (10), At the Ships (13 to 15), The Scaean Gate (6 and 16), Achilles and Hector (21, 22 and 24) |
| **The Odyssey** | The Wooden Horse (4 and 8), The Cicones (9), The Cyclops (9), The House of the Dead (11), The Sirens (12), The Raft (5 and 6), The Bow (21 and 22) |

The Wooden Horse is Troy's end, but it is in the *Odyssey* that it is told
(by Helen and Menelaus, and by Demodocus), so it opens the second poem. Walk
the City stands outside both.

## Scope of this slice

| Mode | Hero | Source | Summary |
|---|---|---|---|
| **The Wooden Horse** (attacker) | Odysseus | *Odyssey* 4.271-289, 8.492-520; *Little Iliad*; *Sack of Ilium* | Keep the men silent inside the horse while Helen calls to them, climb down at night, slip through the sleeping city, kill the gate watch, unbar the Scaean Gate, then fight with Menelaus to the house of Deiphobus, and wait before it while he goes in to Helen alone. |
| **The Scaean Gate** (defender) | Hector | *Iliad* 6.237-529, 16.684-867 | Part from Andromache and the child at the gate tower, lead the sortie, hold the ground before the gate against the Achaean assault, and meet Patroclus in Achilles' armour when he storms the wall. |
| **The Duel** (Troy, the truce) | Menelaus | *Iliad* 3.1-382 | Under the truce, go out before the Scaean Gate to fight Paris while both hosts watch. Take his spear on the shield and cast your own, fight him with the sword until it breaks on his helmet, seize him by the crest and drag him toward the Achaeans until the strap breaks, and see Aphrodite carry him off in the mist. |
| **Diomedes' Day** (Troy, the plain) | Diomedes | *Iliad* 5.1-432 | With Athena's gift the day is his: his prowess meter starts half full. Hold the plain, kill Pandarus, who shoots at him from the Trojan line, take on Aeneas until Aphrodite lifts her son away, and go back to the lines when Athena bids him not fight the gods. |
| **The Night Raid on Rhesus** (Troy, the Thracian camp) | Odysseus, with Diomedes | *Iliad* 10.274-500 | After the heron has flown on the right, take the Thracians in their sleep and Rhesus last. Untie his white horses and lead them back to the Achaean lines. |
| **At the Ships** (Troy, the shore) | Ajax son of Telamon | *Iliad* 12.442-471, 13.170-205, 15.415-746, 16.101-129 | Hold the sand between the broken rampart and the fleet, kill Caletor as he brings fire, fight beside Teucer until his bowstring breaks, then go up on the decks with the long sea pike and strike down twelve men with brands, meet Hector at the stern, and give ground only when he shears the pike. |
| **Achilles and Hector** (Troy, the river, the wall, the hut) | Achilles | *Iliad* 21.34-382, 22.25-404, 24.468-676 | Kill in the ford of the Scamander until the river itself rises against him, run Hector down along the wall and keep him from the gate, fight him before his father's eyes, and by night give the old man back his son. |
| **Walk the City** | — | Excavation record | Free exploration of Troy by day with a chronicle of what is known about each place. |
| **The Cicones** (the voyage home) | Odysseus | *Odyssey* 9.39-66 | At dawn on the strand of Ismarus, rouse the six men lying drunk by the fires, form the line before the ships, hold it through the morning against the Cicones of the inland, and as the sun goes down fall back to the ship and row out under their spears. |
| **The Cyclops** (the voyage home) | Odysseus | *Odyssey* 9.105-566 | Row to the land of the Cyclopes, climb to the cave with twelve men, be shut in by Polyphemus, cut and harden a stake from his club, make him drunk and give your name as Nobody, blind him in his sleep, get out under the rams, and row away under the boulders he throws. |
| **The House of the Dead** (the voyage home) | Odysseus | *Odyssey* 11 | Sail out of the light to the grove of Persephone, dig the pit and pour the offerings, hold the thronging dead from the blood with the sword until Tiresias has drunk, speak with his mother and three times fail to hold her, and get away before the dead come in their thousands. |
| **The Sirens** (the voyage home) | Odysseus | *Odyssey* 12.37-259 | Stop the crew's ears with wax, be bound to the mast and resist the song as the ship passes the Sirens' meadow, then take the steering oar through the strait between Charybdis and Scylla, who takes six men from the benches. |
| **The Raft** (Ogygia, the open sea, Scheria) | Odysseus | *Odyssey* 5.55-493, 6.85-250 | Let go by Calypso, fell trees and peg a raft together, steer seventeen nights with the Bear on the left hand, ride out Poseidon's storm, take Ino's veil, swim two days to the cliffs of Scheria and find the river's mouth, and speak to Nausicaa on the shore. |
| **The Bow** (Ithaca) | Odysseus, as a beggar | *Odyssey* 21-22 | In the hall on Ithaca, watch the suitors fail to string the bow, string it, send an arrow through the rings of twelve axes, shoot Antinous from the threshold, and fight the suitors with Telemachus, Eumaeus and Philoetius until Athena's aegis breaks them. |

The duel, Diomedes' day and the night raid on Rhesus are built (see *The duel, Diomedes'
day and the night raid* below), and so are *Achilles and Hector* and *The House
of the Dead* (sections of their own below).

## The voyage home

Added after the Troy slice: episodes from Odysseus' wanderings. The Cicones,
the Cyclops and the Sirens are played at sea and ashore and share one sailing
system (`src/sea/`); the Bow is played in the hall on Ithaca.

- **The ship** is a twenty-oared black ship of the Late Bronze Age: about
  22 m, pitch-black hull with red bows and an eye, one square sail on a
  lowering mast, a steering oar at the stern, ten oars a side. The player
  stands at the stern and steers (move forward to row harder, left and right
  to turn), or is placed by the mast. The ship rides the same waves the sea
  shader draws, rolls and pitches with them, and stops on rock. She is
  built of object-space materials (`Mats.all_local`), so her planks sail
  with her and do not slide under her as she moves; the deck runs fore and
  aft. She leaves a wake that grows with her speed: white water along her
  sides, a churned lane astern, and the two arms of the V at about 19.5
  degrees either side. Her white linen sail breathes with the wind.
- **The sea** is a sum of six long waves (46, 31.7, 23, 14.3, 11 and 6.5 m,
  each from its own heading, with no common period), computed both in the
  shader and in `Sea.height()`, so ships and thrown rocks meet the water
  where it is drawn; a test holds the two tables equal. Whitecaps break
  where drifting gust patches pass, not on every crest. The flat far sea
  is cut away under the near swell. On a graphics card at Medium and High,
  three wind-driven wave fields computed by FFT each frame (88, 57 and 16 m
  tiles, from GodotOceanWaves, `src/sea/ocean_waves/`) lay real chop on top
  of the swell, with foam where it folds and fraying out from the crests.
  They change only how the water looks: `Sea.height()` and the ships still
  ride the six long waves. Phones, Low and the browser keep the swell alone.
  Charybdis is a funnel sunk into that surface and a current that draws the
  ship in.
- **Islands** are height functions with levelled places for a beach or a cave
  floor, walkable and solid. They are shaped like the limestone islands of
  the Ionian and Aegean:
  - ridged mountains with gullies between (`ridges`);
  - coasts cut into headlands and coves (`coves`);
  - cliffs that stand up sheer, their foot zigzagging into buttresses and
    gullies (`cliffs`);
  - rocks standing out of the sea (`stacks`);
  - caves in the cliffs (`holes`): the rock is left out there, and a torn
    lip and a way in that narrows into the dark are built round it. Scylla
    lives in one;
  - cypress and pine among the oak, olive and fig. The cave of Polyphemus goes in at
    the foot of the island's mountain, with a yard walled off before it and
    a door stone that rolls aside. A stone that is moved (that one, and the
    crags he throws) is drawn in its own frame (`loose_rock.gdshader`), so its
    rock goes with it.
- **Gods felt, not seen** holds at sea, but the monsters are shown. Homer
  never says what the Sirens look like; they are drawn as later Greek art
  draws them, women with a bird's wings and tail and a hawk's feet, perched
  on two crags over a meadow with heaps of bones, wings spread while they
  sing. Scylla is shown only as Homer gives her: six long necks out of a
  cave high in the cliff, each with a head and three rows of teeth.
- **The Cyclops** is the one giant in the game: a man's figure at three times
  scale with a single eye, dressed as a herdsman.
- **What is told of him is done** (`mission_cyclops.gd`). He comes in stooping
  under a load of dry wood and flings it down, and the men fly into the corners;
  he hauls the stone across the doorway with both hands, heave upon heave, and
  the evening goes out (9.233-243). He catches up a man in either hand; what
  came after is only heard, and seen in Odysseus' face (9.288-293). At dawn he
  drives the flock out before him and shuts them in from without (9.307-314).
  The point is turned in the fire and the stake hidden under the litter of the
  floor (9.327-330).
- **The blinding** (9.375-400) is done by five men (`StakeCrew`): Odysseus at
  the butt of the stake, two to either side with their hands on it. They set the
  point; the player bores, the stick from side to side as a shipwright's drill
  goes; then he wakes, tears the stake out and flings it, and they are thrown
  back from him. Two other Cyclopes come with a torch and ask through the shut
  door who is killing him. At dawn he sits in the doorway with his arms spread.
- The song pulls the view toward the island (the meter THE SONG fills while
  the player looks at it), and the longer he looks the more the view narrows
  on the Sirens, as through a glass, until they fill it (`SONG_FOV`); the
  player's own turning slows with it. If the meter fills, Odysseus strains at
  the ropes and cries to be let go, and the two who sit by the mast rise and
  bind him with more rope (12.192-196), filmed the first time: it slows the
  passage, it does not end the mission.
- **The wax and the ropes** (12.173-179): he goes from bench to bench and
  presses a pellet of wax into each man's ears (the deed `stop_ear`), and it
  stays in them. Then Perimedes and Eurylochus bind him to the mast, turn after
  turn of laid rope drawn tight about his body and the mast together
  (`Ship.bond_mesh`).
- Defeats: the ship drawn under by Charybdis, or broken by a boulder.
- **Hands on the work.** Whatever Odysseus does, the player sees his hands
  doing it (`Viewmodel.act`): the tiller at the helm, rope at his wrists at
  the mast (two of the crew bind him while the story is told), the stake in
  the fire and in the eye, the bowl raised to the giant, fists in the ram's
  fleece. Each oar is laid from its oarlock to where the stroke has its handle
  (`Humanoid.handle_at`), and the rower's hands lie over it, one beside the
  other, the backs of them up, as they do on the tiller; the blades go through
  the water and back clear of it, and it goes white under them.
- **The sea, nearer the real thing.** A baked map of the sea floor turns the
  shallows turquoise and breaks surf at the waterline; the islands carry
  holm oak, olive, fig, maquis and boulders; spray flies off the bow; drops
  of water land on the view (`LensWater`).
- **Music.** A breathy wooden flute over drones and frame drums, original,
  in the manner of a modern film score for the Odyssey.
- **Film framing.** Story scenes close to a 2.39:1 letterbox under a light
  grain and vignette (`Cinema`); set shots from the story's own camera mark
  the turns of an episode, and Skip cuts them short. Doing things has weight:
  hands lower and rise between tasks, blows jar the view, the body leans and
  strains, each task has its sound.

## The raft

*Mission `raft`, `src/missions/mission_raft.gd`, numbers in the "tuning" table
of `assets/data/missions/raft.json`.*

- **Ogygia** (5.55-268): Calypso finds him weeping on the rocks and gives him
  the axe. He fells three trees, `chops` strokes to each, every stroke a deed
  with the axe in the trunk; each falls away from him. He pegs the timbers
  (`pegs`), steps the mast and shoves her down on rollers.
- **The voyage** (5.269-281): she is steered as the ship of the other voyages
  is, by night, with the Bear held on the left hand for `bear_seconds`; a
  course more than `bear_off` radians wrong does not count.
- **The storm** (5.282-332): three great waves (`waves`: height in metres,
  seconds until the next). She rides one that meets her bow within
  `wave_bow` radians, and is hurt by `wave_hurt` otherwise. The last takes the
  mast and throws him into the sea.
- **Ino's veil and the swim** (5.333-443): swimming (`Swimmer`) is with the
  stick or the movement keys, Sprint swims hard for as long as the breath
  lasts, and the surf on the cliffs hurts by `surf_hurt`. On the rock he holds
  on through `cling_beats` beats of the sea. The river's mouth is round the
  shoulder of rock, and slopes.
- **Scheria** (5.462-493, 6.85-250): he kisses the earth, gives the veil back
  with his eyes turned away, breaks a leafy bough and lies down in the leaves.
  Nausicaa's maids run; she stays. He is covered by the bough and the scene is
  filmed from the shoulders up.
- **How a great wave is made:** one wave that travels by itself over the rest
  of the sea (`Sea.raise_surge`), steep before and long behind; the raft, the
  swimmer, the foam and the picture all read the same height from it. The rain
  drives on the storm's wind round whatever camera looks, and lightning
  strikes over it of itself (`Rain`).
- **A man in the water:** he swims with his head clear of it, treads water with
  his chin at the surface (`Humanoid.TREADS_AT`), and goes up and down with the
  wave he lies in; rings go out from him and his wash is white (`Sea.stir`).
- **Rivers run into the sea** through a gap in the shore's edge
  (`Sea.set_inlet`): the sea stands in the mouth, and the river's surface meets
  it there.
- **Seen from the deck:** the voyage has the camera behind his shoulder, or his
  own eyes (`HelmView`; View changes it).
- **Acceptance:** the bot finishes it in all three modes; the river runs down
  between banks, there is no footing before the cliff, and everywhere anyone
  stands is dry (`tests/unit/missions/raft_mission_test.gd`).

**The Sirens' shore** and the other islands' standing rocks are built of closed
boulders split along flat faces (`Boulder`: single, piled, or joined into one
crag), with the island's own rock on them.

**The night sky** of the voyages and the night raid (`starlight` in
`Atmosphere`) has the Milky Way as a band with dark lanes in it
(`sky.gdshader`), and light enough from it to see one's hands by.

## Ismarus and Ithaca

**The Cicones** (`src/missions/mission_ismarus.gd`). The coast of Thrace is a
low island (`land()` in the mission script): a strand where six of the fleet are drawn
up stern to land (`Props.ship_mesh`), a camp above it, the plain rising gently
to hills inland, and the sacked town smoking on its own hill. A new `dawn`
preset of `Atmosphere` gives the morning the Cicones came; the hours pass
behind fades to `day` and `evening`.
- **Rouse the men:** six lie drunk round the fires, each woken with a held Use.
- **Hold the line** before the ships: three bodies of Cicones come down from
  the hills and round both flanks, the second and third with a captain.
- **Fall back** at evening to the ship and row out of the bay while the
  Cicones on the strand throw spears after her.
- The Cicones are Thracians: long hair, leather caps, crescent shields,
  patterned cloaks (`cicone` in `characters.json`, side `cicone`).
- A test walks the ways down from the hills and back to the ship and fails
  anywhere steeper than 27 degrees; it caught a 28 degree step between the
  camp and the line.

**The Bow** (`src/missions/mission_ithaca.gd`). The hall (`src/world/hall.gd`)
is built in code after Homer and the throne room of Pylos:
- painted plaster on a stone footing, with a red band round the room;
- four red columns, wider at the top, round a great round hearth under a
  smoke hole;
- a raised stone threshold with a barred porch beyond it, and a side door
  to the passage and the storeroom (Melanthius's way, Odyssey 22.126-143);
- tables down both walls with benches for fourteen suitors, a bronze
  mixing bowl, a stair to the upper chamber, and fires on bronze stands;
- twelve double axes set in a trench in a straight line from Odysseus's stool
  by the threshold, each with a ring at its head.
The suitors (`suitor`, `antinous`, `eurymachus`, `leodes`; side `suitor`) sit
at the tables as civilians until Antinous is shot.

**The bow.** A weapon of its own (`bow` in `weapons.json`, `Player._bow`):
- **Drawing and loosing:** hold Strike to draw (0.75 s to full) and let go
  to loose. A tap looses as soon as the string is half back. The arrow's
  speed and damage grow with the draw (70 to 100 % of 62 m/s; 55 to 100 % of
  110).
- **Quiver:** 14 arrows. When it is empty, the next weapon is taken up.
- **Aim:** arrows bend toward a man near the crosshair as thrown spears do,
  except for the shot through the axes.
- **In first person:** the bow is held in the left hand and canted. The
  right hand draws the string to the cheek, the limbs bend back, and the
  arrow lies on the string (`Viewmodel`, act `bow`).
- **Sound:** synthesised in `make_sfx.py` (`bow_draw`, `bow_loose`).
- **The shot through the axes:** it passes when aimed within 2.5 degrees of
  the line (3.5 on a touch screen), standing at the stool
  (`Hall.through_rings`). Then the camera follows the arrow down the line.
  A miss draws the suitors' jeers.

## The duel, Diomedes' day and the night raid

**The Duel** (`src/missions/mission_duel.gd`, `assets/data/missions/duel.json`).
Menelaus walks out before the Scaean Gate under the truce, and the hosts sit
on either side to watch (`civilian` spawns: they are not enemies, and they
cannot be struck). Paris comes out armed (`paris_armed`: bronze helmet with a
tall horsehair crest, corslet, greaves, round shield). The fight follows the
poem in four turns, and its numbers are in the `tuning` block of `duel.json`:

1. **The spears** (Iliad 3.340-368). Paris casts first: after `cast_windup`
   seconds his spear flies at the hero (`cast_damage`), and the objective asks
   for Block. Menelaus prays to Zeus, then casts his own spear. A hit takes
   Paris to at most `cast_wound` of his life lost, whatever the blow, so the
   sword fight is never skipped.
2. **The swords** (Iliad 3.361, with Menelaus's taunt from 13.620ff). Both
   fight with the sword. Paris has `paris_health`, `paris_skill` and a damage
   share of `paris_damage`. The `beats` list speaks lines from the poem as his
   life falls past each share; on Paris's own beat he presses harder
   (`pressing_skill`) and the Trojans cheer, on Menelaus's the Achaeans do.
   Every beat is heard to its end before the sword breaks: a blow that takes
   him past `shatter_at` while a line is spoken (or before a passed beat has
   had its turn) leaves him fighting on, held at that mark, until it has been.
3. **The sword breaks** (3.362-368). At `shatter_at` of his life the hero's
   sword shatters on Paris's helmet in a short scene, and Menelaus's complaint
   to Zeus is spoken. The blow is seen: Menelaus (a stand-in figure, as the
   hero has no body on screen) chops down on the ridge, `strike_reach` from
   Paris, and Paris reels down onto his knee. The hero fights on with the
   shield only.
4. **The seizing** (3.369-382). Paris is dazed on his knees for `daze_seconds`:
   the hero takes him by the crest (a held Use). If he is not taken he rises
   and fights on, until a shield bash or a parry staggers him (or
   `rise_seconds` pass), and he can be seized again.

**Paris stops fighting whenever a scene is playing** (`Soldier.yield_fight`):
he neither thinks, strikes, moves nor takes a blow until `resume_fight`. A
player's report found that the first version let Paris keep attacking during
the scene in which he has lost; `tests/integration/duel_yield_test.gd` holds
the regression.

**The taking** is shown, not told. Menelaus (a stand-in figure during the
scene, in the `haul` stance) drags Paris backward by the crest toward the
Achaeans (`drag_metres`; `drag_hold` is near enough for his hand to be on the
crest, `tests/integration/duel_drag_test.gd`). Paris lets his shield fall and
claws at the strap round his throat (the `dragged` stance). The strap breaks
and the helmet comes away in Menelaus's hand (`Humanoid.take_helmet`); he
holds it up, then flings it to the nearest Achaean, who catches it and holds
it high while the host cheers. When he comes back with a spear Aphrodite's
mist rises round Paris, closes thick on him, and when it opens he is gone
(`Soldier.vanish`): no death, no kill, nothing left for the fight to count.
Every shot in these scenes lasts as long as the line read over it
(`_line_seconds`), so the view never drops back to the hero's eyes mid-line.
Menelaus looks for him through the host, and Agamemnon claims the victory.
A blow that kills Paris before the sword breaks ends the duel on his death
("PARIS IS SLAIN"). The poem does not give that outcome; it is the one way the
scene can end with him dead.
- The hero cannot strike during the speeches: both moves and blows are locked
  until the duel begins. A bot run found that the first version let the hero
  walk up and kill Paris while the herald's lines were still being spoken.
- All the duel's lines are voiced (Kokoro, `tools/audio/make_voices.py`; the
  lines added after the first pass are in `LATER_LINES` so the older voices
  keep their seeds).

**Diomedes' Day** (`src/missions/mission_diomedes.gd`, `assets/data/missions/diomedes.json`).
Athena takes the mist from his eyes and fills his prowess meter to half
(`ATHENA_GIFT`), so the first few kills can start an aristeia. Pandarus is a
scripted archer: every 4.5 seconds, while he lives and is within 60 m, he
looses an arrow at the hero (`Battlefield.shoot_arrow` on a ballistic arc).
Shields can stop them. His first is a scene (5.95-113): the camera goes with the
arrow into Diomedes' shoulder, and Sthenelus draws it out. Aeneas comes out with
a guard to stand over the body; worn down, he is felled by a stone two men could
not lift (5.302-310), which the player takes up and throws. Aphrodite spreads
her shining robe before her son and carries him off in the mist, and Athena's
warning follows. The day ends when the hero reaches the point behind the Achaean
lines.

**The Night Raid on Rhesus** (`src/missions/mission_rhesus.gd`, `src/world/team_horse.gd`).
Odysseus goes out with Diomedes (a leader-follower ally) after the heron's
sign. The Thracian camp (`Bivouac`) sits on flat ground west of the walls, inside the
navigation bake box (x >= -480, `TroyWorld.ensure_navigation`): a camp
outside that box cannot be pathed to. The barrow of Ilus is avoided: its
mound is solid to the feet and the hero cannot climb it. Twelve men lie asleep
round the fire and Rhesus in the middle. If any of them wakes, the whole camp
is alerted and the fight is in the firelight. Once the camp is quiet, the
horses can be untied (a held Use at the picket line). The team follows
Odysseus abreast at up to 4.6 m/s and stops 2.6 m behind him. The horses are
sculpted in code (`TeamHorse.build`), not from a model: barrel, neck, head
with bridle, mane, tail, and four jointed legs. Each hoof is set down, stays
where it is while the horse passes over it, and is lifted forward again
(`TeamHorse._step`); under about 2 m/s they walk in four beats, over 3 m/s
they trot, one foreleg with the other hind. Standing, they breathe, lower
their heads and switch their tails. Stage: `--scene=horses --pace=<m/s>`.

**What is not verified.** The bot cannot take men
silently, so the bot runs reach the alarm branch of the raid, not the quiet
one. Autoplay covers the quiet branch's script, not its play. Nobody has played
these missions yet; the numbers in their data files are a first pass.

## At the ships

*Mission `ships`, `src/missions/mission_ships.gd`, numbers in the "tuning"
table of `assets/data/missions/ships.json`.*

Six stretches, each a checkpoint: the sand, Caletor, Teucer, the climb, the
decks, Hector (with the shearing of the pike and the way off the ship), and
Achilles, who sees the smoke and sends Patroclus.

- **The decks.** Three ships lie drawn up side by side (`FightingShip`, drawn
  by `Shipwright.fighting`), decked over aft and joined by planks. Railed
  gangplanks lead up on the outer sides, and end flush with the deck, so that
  they are walked down as easily as up; a knotted rope hangs over every inner
  side, and he who has fallen between two hulls climbs it hand over hand (the
  deed "climb_rope", `Player.hoist`).
- **The sea pike** is twenty-two cubits in the poem (15.677-678). It is the
  longest weapon in the game, held in both hands, and thrusts at men below who
  cannot reach him.
- **Fire.** Twelve men come with brands in three waves. Each stops at one of
  the marked places before the sterns, draws back his arm for
  `windup` seconds, and throws. A brand sets `brand` of what a ship can bear
  burning, and it grows by `grow` a second; a jar of water by each stern takes
  `douse` of it away, and is full again after `refill` seconds. A ship that
  has burnt all she can bear ends the mission.
- **Hector lays hold of the ship** (15.704-746): both hands about the
  sternpost, he calls for fire over his shoulder and does not let go.
- **Hector** meets him on the middle deck and yields nothing: at
  `hector_until` of his strength the scene comes in which he shears the pike.
- **Acceptance:** the bot finishes it in all three modes; the men with fire
  stop within reach of the pike from the nearest rail; the ground under the
  ships is dry and level; the way up is found from anywhere on the sand
  (`tests/unit/missions/ships_mission_test.gd`).

## Achilles and Hector

`src/missions/mission_achilles.gd`, `assets/data/missions/achilles.json` (all
its numbers are in the file's `tuning` block). The player is Achilles, on the
day after Patroclus: the strongest man in the war, and the one least able to
stop. The mission is built to be felt as a fall and a return: he kills without
effort, then even the river is sick of him, then he has what he wanted and it
is worth nothing, and only an old man's hands bring him back.

1. **The ford** (*Iliad* 21.1-210). The Trojans are driven into the Scamander.
   The fight is in the water: men wade, blows and steps throw spray, and the
   water slows everyone in it, the hero least. Lycaon, son of Priam, unarmed,
   gets under his spear and clasps his knees ("So, friend, you die also");
   the player strikes, or nothing goes on. Asteropaeus, who casts with both
   hands at once, stands against him.
2. **The river** (21.211-382). Scamander speaks: his stream is choked with the
   dead. The water rises to the hero's waist and the current takes him. Great
   waves come down on him one at a time: each is heard and seen first, and is
   met behind the shield (Block); one that is not takes him off his feet.
   He must work his way to the bank between them. Then the fire of Hephaestus
   runs along the bank and the river gives him up. No god is seen.
3. **The wall** (22.1-213). The gate is shut and Hector stands before it
   alone. Priam and Hecuba call down to him from the wall. He waits until he
   sees the hero's face, and runs. The chase goes along the wall, past the wild
   fig tree, out by the wagon road and round by the two springs. Hector runs
   as fast as he must to keep ahead; when he makes for the gate the hero has to
   take the inside line and turn him back, or he is let in and the day is lost.
   Archers on the wall shoot at whoever comes under it.
4. **The duel** (22.214-363). Athena stands by Hector in the likeness of his
   brother Deiphobus, and he turns. He asks for an oath ("there are no oaths
   between lions and men"). The hero casts and Hector ducks it; Athena puts the
   spear back in his hand; Hector casts and the shield throws it off; he calls
   to Deiphobus for another, and there is no one there. He draws his sword.
   The fight that follows is the longest in the game, in phases (one table in
   `tuning.phases`: how he fights, what he says, what the wall cries): he
   measures, he swoops like an eagle from ten paces off, he throws himself
   away. The armour he wears is Achilles' own and nothing goes through it but
   at the collarbone: spent, he leaves it open, and the last blow is the
   player's.
5. **The hut** (24.468-676). Night, and a fire. Priam comes in alone, kneels
   and kisses the hands that killed his son. The scene belongs to the faces.
   He takes the hand in both of his, bends to it and holds on to it while he
   speaks; the shade in the hut is firelight, not the blue of the night
   outside (`Atmosphere.shelter`).
   The player raises the old man, and lays the body on the wagon himself.

What he does to the body (22.395-404) is seen once, from the wall, far off, and
not dwelt on.

**The water** (`src/world/river.gd`, `river.gdshader`; numbers in
`tuning.json` under `water`). Depth is measured under each man's feet
(`River.depth_at`). Whoever stands in it goes slower the deeper it is, down to
0.42 of his pace at the breast (`Combat.wade`), throws spray at every step,
and floats when he falls dead in it. A flood (`src/world/flood.gd`) raises
the river's level, draws the hero downstream and sends waves: each is a
ridge that comes on at 9.5 m/s from 46 m off, with its sound before it. Met
with the shield up and turned to within about 60 degrees of it, it costs
stamina; unmet, it takes him off his feet.
In flood the water is mud: threads and rafts of foam go by on it with the
stream, it stands in short chop (less round the eye, which is not a metre
above it), and it foams against whatever is in its way. The crest of a wave
leans over its foot and throws spray; with his eyes under it he sees nothing
but brown. The stage `--scene=river` shows all of it.
The sea along an island's shore is waded in the same way (`Water.depth_at`
asks both): slower steps, spray, and blows that raise water, on the beach of
the Cicones and the Cyclops's island.
Spray is drops, not puffs: handfuls of small ones drawn out the way they fly,
fading as they come at the eye (`Impact.splash`).

**The chase** (`src/missions/chase.gd`, pure rules, unit-tested; numbers under
`tuning.chase`). Hector's pace depends on the gap: under 9 m he finds
18 % more, past 16 m he spares himself, so he is never caught on the plain
and never lost. Twice he makes for the gate at a steady 6.4 m/s. He is
turned when the hero is nearer to it than he is by 1.5 m and within 26 m, or
within 4 m of him; else he is let in and the day is lost. The hero hardly
tires in it (`sprint_cost`).

**The champion's rush** (`Soldier.swoop_every`): from ten paces he comes on at
a run with his blow drawn back. It is told by a cry and the glint of the
point, can be parried or stepped out of, and leaves him open when it misses.

## The House of the Dead

`src/missions/mission_hades.gd`, `assets/data/missions/hades.json`. The player is
Odysseus, a year after Polyphemus, sent by Circe to ask a dead man the way
home. There is one fight in it and nobody to kill: the pillar here is that the
dead are not enemies, they are people he knew.

1. **Out of the light** (*Odyssey* 11.1-22). The ship runs west with the wind
   Circe gave, and the sun goes down over her bow for the last time. The mist
   closes. The player has the helm; the shore of the Cimmerians comes up black.
2. **The pit** (11.23-50; the instructions, 10.504-540). Persephone's grove,
   tall poplars and willows. With his own hands he digs the pit a cubit each
   way with his sword, pours milk and honey, wine, and water, scatters the
   barley, and cuts the throats of the ram and the black ewe over it (seen as
   the poem says it: the dark blood runs into the pit). What he throws up lies
   round the pit in tongues, under the grass at its edge, with clods strewn
   beyond it (`BloodPit`).
3. **The dead** (11.36-50, 11.84-89). They come up out of Erebus: brides,
   young men, old men, girls, men in the bloody armour they were killed in, with
   an eerie cry. The sword holds them off the blood: the hero stands over the
   pit and turns them back, on every side, until Tiresias comes. Bronze does
   not hurt them, it frightens them: a shade that is faced or struck at goes to
   mist and gathers again further off. Those who reach the pit drink; if too
   much is drunk Tiresias cannot speak.
4. **Those he knew** (11.51-83, 11.90-224, 11.465-564). Elpenor, unburied, who
   asks for an oar on his mound. Tiresias with the golden staff. Anticleia, his
   mother, whom he left alive: three times he reaches for her and three times
   she goes through his arms like a shadow. Achilles, who would rather be a
   poor man's hired hand than king of all the dead. Ajax, who will not speak.
5. **The thousands** (11.632-640). They come all at once with their cry, and
   pale fear takes him. He runs for the ship.

The dead are drawn with the game's own people, gone to mist: the face is still
theirs, the feet are not on the ground (see *Shades* under *Figures*).

## The city

Source: Blegen's and Korfmann's excavations of Troy VI (c. 1750-1300 BC) and
VIIa (c. 1300-1180 BC), the level most often identified with Homer's war.

- **Citadel (Pergamos)**: an oval about 200 m by 160 m, close to true scale.
  Battered limestone ashlar walls with the vertical offsets every ten metres
  that are peculiar to Troy VI, under a mudbrick breastwork. South Gate (VI T)
  with Tower VI i and the row of stelae; East Gate (VI S) entered behind an
  overlapping curtain; West Gate (VI U) walled up, as it was in VIIa;
  North-East Bastion (VI g) over the cistern; Tower VI h.
- **Inside**: a ring of large freestanding terrace houses (megara) on rising
  ground, with small VIIa houses and sunken storage jars crowded against the
  wall. The summit was destroyed by later builders, so Priam's palace, the
  temple of Athena and the houses of Hector and Paris are reconstructions that
  follow Homer's placement (*Iliad* 6.242-250, 6.297, 6.313-317).
- **Lower town**: mudbrick houses on stone footings along streets leading to
  the gates, enclosed by a wall with a rock-cut ditch in front. The ditch is
  excavated fact. The wall and the placing of the Scaean and Dardanian Gates
  on it are conjecture, and the town is compressed to about a quarter of its
  true area for play.
- **Outside**: the plain of Scamander, the oak before the Scaean Gate, the wild
  fig, the washing troughs by the springs, the barrow of Ilus. The Scamander
  itself runs across the plain to the sea in a channel cut into the ground
  (`src/world/river.gd`): its surface falls steadily downstream, flows fastest
  mid-stream and where the bed drops, and foams along its banks and where it
  narrows. The way it moves is taken from Waterways (two blended flow phases
  over a normal map). The Simois is not drawn.

`src/world/troy_layout.gd` is the single source for every position.

## Arms and armour

Values live in `assets/data/weapons.json`; this table is the intent.

| Weapon | Homeric name | Basis | Role |
|---|---|---|---|
| Ash thrusting spear | *dory*, *enchos* | Bronze socketed heads, Mycenae and Troy | Primary. Long reach, can be thrown. |
| Bronze cut-and-thrust sword | *xiphos*, *phasganon* | Naue II type, c. 1200 BC | Sidearm. Faster, shorter. |
| Bronze dagger | *machaira* | Shaft-grave and later daggers | Silent kills from behind. |
| Javelin | *akon* | — | Thrown only. |

Shields: ox-hide round shield with bronze boss (*aspis*), tower shield
(*sakos*, Ajax). Seen from the bearer's side a round shield is tanned hide
with the bronze rim folded over its edge, an arm band and a slack strap. Helmets: boar's-tusk helmet (worn by Odysseus on the night
raid, *Iliad* 10.261-265), bronze helmet with horsehair crest. Body armour:
bronze cuirass, linen corslet, bronze greaves for the "well-greaved Achaeans".
The bronze is worn closed, after the panoply found at Dendra: the corslet
runs up over the shoulders to a standing collar, its bands lie on the body's
own shape, the shoulder guards hang on the arms and are domed over the sleeve they
cover, the cloak falls from the collar between them, and the kilt's girdle
goes in under the plate, so a close-up shows no cloth where there should be
metal. A cloak lies over the corslet and its straps wherever they stand out
(`Garment.layer`). A leather band or a bronze bracer lies on the forearm all the
way round, cut to the arm as it is (`MHBody.arm_round`). A helmet's sides swell
out over the ears. Hide, linen and scales leave the neck room.

## Core rules

- **Health** regenerates slowly out of combat. **Stamina** pays for sprinting,
  striking and holding a block.
- **Melee**: a strike has a wind-up, a hit moment and a recovery. A tapped
  Strike is a light blow; light blows chain into a combo of four (see *Blows
  that run together*). A held Strike is a
  heavy blow: slower, costlier, harder, and it breaks a guard. A shield
  raised within the parry window turns a blow aside and leaves the attacker
  reeling; a blow on a reeling man is a riposte. Strike with the shield up is
  a shove (stagger and 1.7 m back, no wound). Jump while stepping aside or back is
  a dodge with a moment of grace. Blows knock men back and freeze the world
  for an instant (hit stop). Soldiers wind up heavy blows of their own, more
  often the more skilled they are. Hits to the head do more; armour reduces
  body hits. The rules are pure functions in `src/combat/combat.gd`
  (`is_heavy`, `combo_step`, `blow`, `guard`), unit-tested.
- **Blows that run together** (`tuning.json` "flow", `src/combat/blow_path.gd`).
  - A blow asked for during another is kept (0.45 s) and struck as soon as
    the arm is round: a common blow may follow after 36 % of the recovery, a
    held one after 62 %.
  - Each blow is a path of the weapon through four places (drawn back,
    landing, carried past, spent). It starts wherever the hand is, and each
    chain is laid out so that one blow ends near where the next is drawn.
  - The first blow follows his feet: stepping right opens with the backhand,
    stepping back with the point.
  - He steps in (at most 1.7 m) at a man just out of reach.
- **The body as a weapon.** The kind of movement is that of modern
  first-person parkour fighting; the numbers, art and names are the game's
  own.
  - **Kick** (F, left shoulder button, KICK; 12 stamina): breaks a guard and
    throws a man back at 7 m/s. A man thrown into a wall at more than 2.6 m/s
    is stunned for 1.5 s and hurt; thrown into another man, both stumble.
    It breaks off the hero's own blow. Struck running, it fells him.
  - **Slide** (Crouch while running; 14 stamina, 0.75 s): takes the legs from
    under those it meets.
  - **A dodge from under a blow** leaves the striker reeling for 1 s and
    slows the world for 0.4 s of real time.
  - **A felled man** lies for 1.9 s and can be finished with the point
    downward; otherwise he gets up in 0.9 s and fights on.
- **Blows with their own shapes** (`assets/data/combat_moves.json`). Each
  weapon has a chain of four light blows, a heavy blow, a running blow and a
  finishing blow (`Combat.move_for`):

  | Weapon | Chain | Heavy | Running | Finishing |
  |---|---|---|---|---|
  | Sword | slash, backhand, rising cut, chop | cleave (two men) | lunge | behead |
  | Spear | thrust, low thrust, sweep (up to three men), thrust at the face | drive | charge | impale |
  | Dagger | stab, cut, rising stab, stab from above | stab from above | stab | throat |

  A blow's entry in `moves` sets:
  - its animation (`anim`) and its reach (`reach`, times the weapon's);
  - its arc (`arc_deg`) and its damage (`damage`, times the chain's);
  - how many men it strikes (`targets`) and where it aims (`aim`). A blow
    aimed at the head comes down on the head of any man it reaches above the
    hips (`Combat.aim_height`).
  - how hard it knocks a man back (`push`: the times of a common blow's
    0.9 m, 1.8 times that for a heavy one, never over 3 m; heroes half of it;
    `Combat.knock_metres`) and how long it leaves him reeling (`stagger`);
    the chop, cleave and drive do;
  - whether it cuts (`cut`, which severs) and from which side it comes
    (`from`; a struck man is turned the way the blow went);
  - for a running blow, a lunge of the body (`dash`, m/s).

  Soldiers strike any blow of their weapon's chain, or its heavy, and a blow
  aimed high finds the head more often.
- **Critical hits and finishing blows.**
  - The crit chance (`Combat.crit_chance`) is 8 %. It rises by 30 points on a
    reeling man, 12 for a heavy blow, 15 from behind and 10 on the head (at
    most 95 %).
  - A critical hit does double damage and slows the world for 0.2 s of real
    time. One that does not kill leaves the man reeling (0.7 s).
  - A man who is reeling, or down to 30 % of his life (`Combat.can_finish`;
    not the story's heroes), is marked "Finish him" when he stands within the
    weapon's reach plus 0.5 m in front of the hero. The next blow on him is
    the weapon's finishing blow: it is not turned aside, it always kills,
    and the world slows for 0.45 s.
  - A killing blow that is critical or finishing and cuts can sever
    (`Combat.sever_part`; Iliad 11.146, Agamemnon "lopped off his arms with
    the sword and cut off his head"). A finishing cut takes the head, and so
    does a critical cut that lands on it. Otherwise it takes an arm, or (30 %)
    still the head. A forehand meets the shield arm, a backhand or a blow
    from above the weapon arm.
  - The part flies free as a rigid body with all it wears and holds
    (`Humanoid.sever`). A stump shows where it was, and blood pumps from it
    for 1 to 1.4 s.
  - The spear's finishing blow throws the body twice as hard.
  - With the Blood option off, finishing blows still kill but nothing is cut
    off.
- **Aristeia** (`src/combat/prowess.gd`, `tuning.json` "prowess"; the name
  is Homer's, for a hero's day of glory, Iliad 5, 11 and 16). Prowess is a
  meter from 0 to 1 that fills as he fights: a clean parry adds 0.16, a
  riposte 0.12, a finishing blow 0.12, a critical 0.08, a kill 0.08, a
  guard broken 0.06, a third blow 0.05. A wound takes 1.2 of it per whole
  life. A full meter starts the aristeia: 7 s in which his blows hit 35 %
  harder and come 25 % faster, cost no stamina, and every man within 9 m
  loses 0.5 of his nerve (`Soldier.shaken`). Men within 14 m of him gain 0.35
  of nerve twice a second (`Soldier.rally`) while it lasts. It runs down as
  he fights (the meter shows the time left), gains are ignored in it, and a
  wound costs it 30 s per whole life. Idle prowess fades 0.02 a second after
  6 s without a gain or wound. The HUD shows the meter under the stamina bar
  and writes ARISTEIA beside it while he is in one.
- **Stamina**: 150, refilling at 36 a second after 0.6 s. Blows cost 8
  (sword), 11 (spear) and 5 (dagger); a sprint 7 a second, a dodge 11, a
  shove 14.
- **Aim assist** (option, on by default; numbers in `aim_assist` of
  `tuning.json`): within 7 m and a 26-degree cone, measured side to side,
  the view eases toward the enemy nearest the crosshair, at full rate while
  the player moves or looks and at 30% when still (touch 2.4, gamepad 2.0,
  mouse 0.9 of the error per second, at most 1.1 rad/s). Look slows to 65%
  (touch, gamepad) or 85% (mouse) while the crosshair is on a man. A blow
  turns up to 12 degrees onto a man within reach, spread over the wind-up. A
  thrown spear bends up to 3.5 degrees toward a man near the crosshair,
  leading him if he runs. Picking and easing are `Combat.assist_pick` and
  `Combat.assist_turn`; the scripted test player does without it.
- **Throwing**: a held spear can be thrown; spears lying on the field can be
  picked up.
- **Stealth** (Wooden Horse): sentries see in a cone and hear running feet.
  Crouching cuts both. A sentry who becomes fully alert shouts; if he is not
  silenced within a few seconds the city wakes and the mission is lost.
- **Anticlus** (*Odyssey* 4.285-289): when the player stops his mouth,
  Odysseus moves across to him and holds both hands over his face, the left
  over his mouth and the right on his brow. He presses him down into his
  crouch while he fights it, and Anticlus's struggle wears out over a few
  seconds, until Athena has led Helen away. Then he lets go.
- **Silent takedowns** (`Takedown`, `Player._run_takedown`, `Humanoid.taken`):
  a man who is not aware of the hero can be taken from within 2 m. A waking
  man is taken from behind (the hero within 65 degrees of straight behind
  him, looking at him); a sleeper from any side. Use or Strike starts it.
  The act is scripted, but each part plays it in its own body:
  - Standing (2.7 s): a lunge to 0.78 m behind him (0-0.3 s); a hand round
    his head over his mouth, his head dragged back, his hands clawing at it,
    his spear falling; the knife in at 0.62 s (blood, a hard spasm, a hit
    stop); his struggle fading by 1.5 s; his knees go; laid on his back by
    2.3 s while the hero steps back to 1.3 m and goes down on one knee.
  - Asleep (2.1 s): knelt beside him; he starts awake under the hand at 0.4 s,
    the knife at 0.56 s, a brief struggle, and a sitter topples on his side.
  - It is silent but not invisible: other watchmen see the hero as usual
    while it plays. The hero's camera stays on the man's face throughout.
- **Allies and enemies** fight each other without the player's help; no more
  than three enemies press the player at once.

All numbers are in `assets/data/tuning.json`.

## What he uses he does with his hands

A press of Use is a deed, not a caption. `assets/data/handwork.json` holds each
one as a few moments in time (`Handwork`): where either hand is, how it is
turned and how far closed, what it holds, how the body stoops, and the moment of
contact, when the thing itself answers.
- **Before his own eyes** the arms play it (`Viewmodel`); he steps up to the
  thing, stoops to it, and looks at it for as long as the deed says.
- **Before the story's camera** his figure plays the same deed
  (`Humanoid.perform`), and so does anyone else: Eumaeus holds out the bow
  Odysseus takes, Hector lifts off his helmet and the nurse has the child, the
  Cyclops drinks from the bowl he was given, tears up a crag and hurls it,
  Aphrodite spreads her robe before her son.
- **What a hand holds, it goes with.** `Humanoid.reach_l` and `reach_r` take a
  place or a node; a hand on a node follows it (Hector's on the sternpost).
- **Two who do one thing together** play their halves of it at the same time:
  the flags in `handwork.json` say whether a deed waits for the other to turn
  or to come up (`turned`, `ahead`), whether a hand rests on him or closes on
  what he holds (`touch`), and whether it stays where it was when the deed is
  over (`stays`, `keeps`).
- **At its true size and depth.** Hands before the hero's own eyes are normally
  drawn close, so that a sword does not go through a wall. Where they meet the
  world (`Viewmodel.CONTACT_ACTS`) they stand where they are: the sword goes
  into the earth of the pit, and the clods fly from where it went in.
- **What is held in the hand while Use is held** follows how far it has come:
  the pit deepens as he digs (`Viewmodel._dig_pose`), the jug tips and what
  runs from its lip falls into the pit, whose surface rings from there
  (`BloodPit.stir`, `pit_liquid.gdshader`).
- **A tool is carried where it is worked** (the flag `borne`): the axe comes up
  over the shoulder and down into the trunk, the mallet on the peg, and between
  the strokes it hangs in his hand (`carry_axe`, `carry_mallet`), not in the air.
- **His eyes go with it** (`Player.eyes_go`): to the man when the stone is up,
  after the veil when it is thrown. The player's own turning is given back when
  they have arrived.
- **A tree is felled as one is** (`Felling`): each stroke cuts the wedge deeper
  into the trunk from the side he stands on, the bark at its lips and the pale
  wood within, and the tree goes over on the hinge that is left; stump and butt
  carry the two halves of the cut.
- **A test** (`tests/unit/actors/handwork_test.gd`) says that every deed named
  by a mission exists, that its hands never leave the arm's reach, and that the
  contact lies within it. `tests/integration/pit_work_test.gd` says the same of
  the digging and the pouring as they are played.

**The great bow** (`GreatBow`) is strung as such a bow is: the lower horn under
the left thigh, the back bent over the right, the loop slid up on the upper horn;
then he tries the string with a finger, and it sings like a swallow
(21.405-411).

## Men who fight together

`src/combat/tactics.gd` holds the rules as pure functions; `Soldier` calls
them five times a second; the numbers are in `tuning.json`, `tactics`.
- **Waiting their turn:** at most two men strike at the hero
  (`combat.max_attackers_on_player`). The others take places in a ring
  4.2 m from him (`Tactics.ring_angles`). The ring is centred on his back
  and spreads round to his flanks; each man keeps the place he stands
  nearest, so none cross.
- **Footwork:** a man with a place keeps the distance his weapon wants, with
  a sway of his own (`Tactics.strike_distance`: a spearman 0.86 of his
  reach, a swordsman 0.7).
  - He circles, changing direction now and then, and comes in to strike.
  - He steps back out after a blow (one time in four for a raw man, four in
    five for a practised one).
  - Reading a blow wound up against him (`Player.winding_up`): he steps
    back from it or gets his shield up (blocks 85 %). The chance is
    skill x 0.75.
- **Every blow can be seen coming.** No man's blow is wound up for less than
  0.45 s (`ai.least_windup`). One aimed at the hero by a man outside the
  picture glows bronze at that edge of it, at the bottom when he is behind,
  and brightens until it falls (`Tactics.beyond_view`, `Soldier.aiming_at`,
  `combat.unseen_warning`, 0 for none).
- **Nerve** (`Soldier.nerve`, `Tactics.nerve_drift`):
  - **Drain and recovery:** it drains while his side is outnumbered within
    8 m and while he is below 35 % of his life, and comes back at even
    odds.
  - **Shocks:** a comrade falling within 10 m knocks 0.1 off it, a captain
    or hero within 24 m 0.35.
  - **What he does:** below 0.3 he falters, giving ground behind his shield
    away from the men pressing him. Below 0.1 he runs. After 2.5 to 5.5 s he
    steadies to 0.45 and comes back, also when he has run out of sight of
    every enemy.
  - **Grit:** a role's `grit` scales all of it (suitors 0.55, Myrmidons 1.3,
    the Cicone captain 1.4). Heroes and men the story needs keep their nerve.
  - **Missions:** a mission can break it outright (`Soldier.panic`): Athena's
    aegis sends the suitors running across the hall.
- **Choosing an enemy** (`Tactics.target_score`): the nearest, except that
  each man of his side beyond the second already on an enemy costs 3 m, and
  a man within 6 m of his leader counts 6 m nearer. A man changes enemy
  only for one clearly better.
- **Followers** walk in a loose wedge, two by two (`Tactics.formation_slot`),
  in the frame of the way their leader is going, not where he looks. They
  match his pace and catch up only when behind. Halted, each watches the
  side he walks on.
- **Steps:** a man takes a moment to get going (9 m/s², 16 in the fight)
  and slows into his place rather than stopping dead. His legs swing the way
  he moves (`Humanoid.stride`): out and in as he steps sideways, back as he
  gives ground, leaning back a little over his heels.
- **Coming back** (`Soldier._rejoin_fight`): a man who has fought
  (`has_fought`), has steadied, and finds his nearest enemy beyond his reach
  (`engage_range`, 24 m) walks back to that enemy, and fights when he is
  within reach. Men who have never fought (watchmen, posted men) do not.
  Without this, routed men who had steadied far off stood idle, and the
  battle stalled for minutes: 2 of 6 arena runs hit the time cap before,
  and none of 6 after (the final version; see
  `production/qa/evidence/aristeia/README.md`).
- **The hero** walks at 62 % of his speed backward and 85 % sideways. He
  accelerates at 17 m/s² to a walk and 8 above it into a run, and
  decelerates at 26.

## Figures

**Bodies from MakeHuman.** Every man and woman, and the Cyclops too, is a real
human body made from MakeHuman's base mesh and targets (`src/actors/mh_body.gd`,
baked offline by `tools/makehuman/bake_bodies.py` into `assets/bodies/`; see
the NOTICE there). What shows of it is its own skin: the face and skull,
neck, arms with hands of five jointed fingers, legs and feet. The trunk is
under the clothes and not drawn.
- **The bodies:** eight, set by MakeHuman's macro values in
  `tools/makehuman/bodies.json` (sex, age, muscle, weight, height,
  proportions, a mix of peoples) and a few face targets each (a Greek nose, a
  humped one, a square head): four men of 25 to 45, two women, an old man
  and an old woman, 1.49 to 1.82 m. An outfit draws its body from the pool
  for its sex and age (`"old": true` in `characters.json`) by variant, or
  names one (`"body"`).
- **Standing up:** the bake turns MakeHuman's A-pose into the game's rest
  pose by linear blend skinning with MakeHuman's own weights: arms hanging,
  palms to the thighs, legs straight under the hips.
- **Skinned to the figure's joints:** each body's skin is bound to a skeleton
  whose bones are the figure's joints (hips, spine, head, both arms with
  elbow and wrist, both legs with knee) in the same tree and where they
  stand, plus fifteen finger bones a hand. Every animated frame each joint's
  transform is copied to its bone (`Humanoid._sync_bones`), so every pose,
  blow, stagger, fall and takedown moves the skin. MakeHuman's 139 bones'
  weights are mapped onto these, a limb's skin to its own chain only.
- **Built to its measurements:** a figure's joints are placed where its
  body's are. The tunic, kilt, sleeves, bracers, greaves, sandals and every
  armour are cut to rings measured round that body by the bake (the neck,
  shoulders, chest, waist and seat; the upper arm and forearm; the shin and
  the sole of the foot), so a big man's corslet is bigger than a slight
  one's and a kilt ends a hand above the knee of whoever wears it.
- **Hair, beards and helmets:** hair and beards are shells grown over the
  head's own scalp and jaw, where the sculpted head's rules say hair grows.
  Helmets, crests, veils, diadems and long locks are still sculpted, and set
  on the head by a fit of the sculpted skull to this one.
  A headband or a diadem is drawn tight round this man's own hair and brow
  (`MHBody.bound`), so no lock of it comes through.
  Hair is laid in strands that fall from the whorl of the crown with a slight
  wave (`flow` in `figure.gdshader`, the `scalp` material); a strand finer
  than a pixel fades out instead of glittering. None grows on the ears.
- **The face:** eleven blend shapes from MakeHuman's expression units, mixed
  for the body's people: jaw, smile, frown, lips drawn back or rounded,
  brows up, inner brows up, brows down, blink, eyes wide, squint. Speech,
  moods, blinks and sleep drive them from the same values as before (see
  `FaceExpression`); the eyes turn in the shader. The skin of the throat goes
  with the jaw (a blend shape of its own, made from the jaw's), so no gap opens
  under the chin of one who shouts. The skin is painted per
  vertex from MakeHuman's skin texture (lips, the skin round the eyes) and
  tinted to the outfit's skin tone; the brows are painted in the hair's
  colour.
- **Skin** (`skin.gdshader`, `assets/bodies/skins/`): painted pictures of
  skin, one for the men, the women and the old, whose middle tone the game
  tints; pores, wet eyes with a cornea and a lit iris, brows and lashes of
  strands, and light that goes a little way in. A feeling cuts its folds: the
  brow's across, the frown's between the brows, crow's feet, the lines from
  nose to mouth (`creases`), driven by the same values as the blend shapes.
- **No two faces alike:** `traits.bin` holds what one face can differ by
  (brow, eyes, nose, cheeks, jaw, mouth, ears); each man has his own mix.
- **The mouth:** two rows of teeth with a root in the gum, lit as something
  inside a mouth is, and a tongue. No lock of hair is let grow into it.
- **Hair and beards** are grown lock by lock on each head
  (`tools/makehuman/bake_hair.py`), and stand clear of helmets, bands and
  veils. They hang behind when the head turns or stops and swing to rest
  (`HairSway`; `hair.sway` in `tuning.json`), the ends of the locks most.
- **The Cyclops** (`OneEye`) has a man's face with one great eye grown into it
  over the nose; it blinks, narrows and turns, and is a burnt socket after.
- **Shading in the folds:** ambient occlusion baked by Blender (Cycles) by
  `tools/blender/bake_ao.py` into `assets/bodies/ao.bin`, one byte a vertex,
  read into UV2.y and applied by the figure shader as `AO`. Each limb and
  the head are baked alone (as the game moves them alone), with rays of
  6 cm: the ear, the nostrils, the eye sockets, the corners of the lips, the
  gaps between fingers and toes, and the teeth and tongue in the dark of the
  mouth. The lashes are left out. Strength in `tuning.json` under `bodies`
  (`ao_strength` of the sky's light, `ao_light` of the sun's). A bake that
  no longer fits a mesh is ignored, and a test fails when the body files
  change without a rebake.
- **Clothes that hang** (`src/actors/garment.gd`): everyone who wears no
  armour is dressed in real cloth, a tunic to the knee or a robe to the
  ankle. `tools/makehuman/bake_clothes.py` cuts it as it was cut then (two
  straight pieces, sewn at the shoulders and sides), lets it fall over each
  body in a small cloth simulation, lowers the arms in it and girds it, so
  that it blouses over the belt and falls in its own folds. An arm goes through
  its sleeve and carries it (`Garment.pose_sleeves`): the sleeve follows where
  the upper arm points and does not wring when the arm turns. For arms held
  out before him each garment is let fall a second time; what the cloth did
  then is kept as a shape for either side and blended in as the arm comes
  forward (`Garment.pose_reach`), so no skin shows at the shoulder, and the
  bake keeps the sleeve outside the arm all the way there. What it writes
  (`assets/bodies/clothes.bin`, 3.5 MB for nine garments and three veils) is one skinned mesh
  a garment, shared by everyone of that body; the dye, the woven border at
  hem, cuffs and neck, the shade in the folds and the threads are painted by
  `garment.gdshader`. A mantle is laid on the cloth and pinned at both
  shoulders. A woman's veil is one oblong of finer cloth, pinned in her hair
  over the brow and let fall over her head and her robe by the same
  simulation: above the neck it turns with her head, below it lies on her
  shoulders, open down her back, and goes with them. A cloak laid over a dead or
  sleeping man is hung on the body as it lies there (`Draped.cloak_over`).
- **Skirts that go with the legs** (`src/actors/skirts.gd`): eight bones
  round the hips, and eight at the knees of a robe, swing as damped springs.
  In front the cloth is lifted by the thigh that comes forward, behind by the
  one that goes back; between steps it hangs, lags and takes the wind. Over a
  thigh lifted level it falls away toward the other. Under
  one who sits it lies along his thighs and falls from his knees; under one
  who kneels it folds beneath him; on one who lies it lies on his legs. It
  never goes through a leg. The kilt under plate and the bronze hung over it go
  the same way (`Garment.hang`), and under a cloak none of it swings out further
  than the cloak hangs (`bodies.skirts_under_cloak`). The skin it always hides is not drawn; where the
  neck of a tunic stands open the breast is seen inside it. Beyond
  30 m it hangs without swinging.
- **Hands:** the fingers close round whatever the hand holds (weapon, shield
  grip, oar) and hang half-curled when empty. The weapon sits where the
  closed fingers leave room for a shaft.
- **Severing:** a cut-off arm takes its skin with it (its bone follows the
  flying arm); a cut-off head leaves the neck on the trunk.
- **Cost:** meshes are shared by every figure with the same body; the colour
  of skin and hair is in the material. A figure has about the draw calls it
  had (skin, head, hair, helmet and its clothes). On a phone or in a browser
  at Low the lighter sculpted figures below are used instead.

**The sculpted figures** remain for phones and browsers at Low. They are sculpted in code (`src/actors/figure_mesh.gd` on
`src/actors/sculpt.gd`): smooth surfaces with computed normals rather than
faceted boxes. Heads have a modelled face (brow, cheekbones, jaw, chin, a
separately sculpted nose and lips, eyeballs with irises and lids, ears),
hair that grows from a hairline, and beards. Helmets sit on the brow with
cheek pieces, nasal and neck guard: boar's tusk rows, bronze with a
horsehair crest, the pointed Anatolian helmet with its plume, leather caps.
Hands close round the grip with four jointed fingers and a thumb. An armed
hand is its own piece on the weapon's hilt, under a wrist joint 5.5 cm above
it, and turns with the weapon, so the grip runs through the fingers at every
angle of a blow; the forearm ends at the wrist. An empty wrist lies straight,
and a hand reaching for something straightens it. Faces
live: eyes blink (shut in sleep and death), the speaker's mouth moves
through his line, friends and townsfolk turn their heads to watch the hero
(enemies do not, so their gaze never tells the player more than their
senses), and figures breathe, shift their weight and walk with swinging
hips and arms.
Armour follows the finds: the Dendra-style bronze corslet with shoulder
pieces and collar, quilted linen, studded leather, scale. Shields are
dappled ox-hide with stitching, rim, rivets and boss.

Two materials draw all of it (`figure.gdshader`, `metal.gdshader`); what a
surface is made of rides in its vertex alpha, so a figure costs a few draw
calls. Each part carries generated levels of detail, and parts are shared
between figures whose looks agree on what that part depends on. A mission
sculpts its whole cast behind its loading screen (about 2.5 s), so nothing
is built mid-fight.

**How finely they are sculpted.** The face's grid is the same on every
machine. Bodies, limbs, clothes and gear are rounded more finely on top of
`Sculpt.detail` (`Sculpt.body`, set while a figure or its gear is sculpted;
the world keeps 1.0):
- **On a desk:** the Graphics option sets the crowd's to 1.0 / 1.7 / 2.2
  (Low / Medium / High; `Sculpt.crowd`). A soldier at Medium has about 31,500 triangles at his
  nearest level of detail, twice the 15,600 of a phone's.
- **On a phone or in a browser:** the crowd stays at 1.0. The named
  characters (`"named"` in `characters.json`) and the hero's own arms in
  first person are rounded at 1.0 / 1.5 / 1.7 (`Sculpt.hero`), since only a
  handful of them are seen up close.
- **The limbs follow the muscles:** the deltoid capping the shoulder, biceps
  in front and triceps behind, a forearm full below the elbow and narrow at
  the wrist, the long muscles of the thigh, the calf behind the flat shin.
- **Trimmings:** long hair falls in sixteen tapering locks (below the rim of
  a helmet), and each edging band of the bronze corslet carries eighteen
  rivets. They are left off only on a phone at Low (`Sculpt.trimmings`).
  They share the materials already drawn, so they add triangles, never draw
  calls.

**Shades.** The dead of *Odyssey* 11 are the game's own people gone to mist
(`src/actors/shade.gd`, `assets/shaders/shade.gdshaderinc`).
- **What is still his:** the face and all it can do (speech, moods, the eyes),
  the clothes and armour he died in, ashen, with the lights and darks of the
  living man left in them and a cold light along his edge.
- **What is not:** from the waist down he thins to rising threads and is
  nothing before the ground. He hangs 20 cm over it and never steps: he
  glides, leans into the way he goes and leaves his mist behind him. He casts
  no shadow.
- **Gather and scatter** (`gather`, 0 to 1): he comes together out of the air
  and blows apart into it. A blade goes clean through; it frightens him, it
  does no harm.
- **The blood** (`life`, 0 to 1): as he drinks, the colour of the living comes
  back into him.
- **How it is drawn:** `Humanoid.redress` hands every material on the figure
  to `Shade.cloth`, which puts the look into a copy of that material's own
  shader, so the dead need no meshes of their own and work in Forward+,
  Mobile and Compatibility. The thousands beyond the glade are one
  `MultiMesh` of cut-out figures in the mist (`multitude.gdshader`).
- **Holding them off** (`BloodWatch`): one faced with the sword within 4.6 m
  and 22 degrees of the way the hero looks loses heart in 1.5 s at arm's
  length, more slowly further off; a guard raised takes in twice as wide a
  front; a stroke scatters him at once. The next always sets out from the
  side the hero is not looking at, so one who only stands and looks at the
  pit loses four fifths of the blood in the first watch. The numbers
  are the mission's own (`"tuning"` in `hades.json`).

**The look: stylised realism.** The world stays realistic; the people are
drawn the way a modern stylised action game draws them, without copying
any one game. `figure.gdshader` lights them in two broad tones with a soft
step between and a little wrap into the shade, a clean soft-edged highlight
on smooth things, a rim of light on the silhouette, and colour 16 % richer
with less fine mottling (`stylize`, 0 for plain physically based light).
Cloth lets light through from behind (`translucent`). Heads (1.15) and
hands (1.12) are drawn a touch larger than life, the eyes a little larger
in the head. The grade adds a little contrast and saturation.
Faces are modelled for close-ups. The face grid is 50 x 40. The eyes are
larger, with an iris of fibres, a dark rim, a pupil and a catchlight, and
lashes on the upper lid. Brows are arched and full, with hairs. Lips are
wider and fuller, with a border and a line where they meet, and there is a
philtrum. The face falls in thirds (the chin raised 10 % from an egg's
bottom). Planes are painted: light on the cheekbones, cooler shade along the
jaw and temples, warmer lids, nose and chin. Skin glows warm where light
turns to shade, as light scattered under the skin does.

**Bodies with weight.**
- Joints follow their poses as damped springs (`Pose.spring`: speed about
  15 rad/s, damping 0.72), so limbs carry momentum and settle.
- The body leans into starting, stopping and turning (tan(lean) =
  speed x turn rate / g).
- At rest a man stands with his weight on one leg and shifts it now and then.
- Empty hands hang open (a relaxed hand mesh, mirrored for the left); hands
  that hold something are closed round it.
- Arm IK (`Humanoid._apply_reach`, two bones of 0.28 and 0.30 m, elbow
  swung down and out) puts a hand on a point in the world, e.g. a man held
  takes hold of the arms holding him.

**Falls.**
- A death is played by the physics engine (Jolt, `Ragdoll`): the body
  becomes eleven rigid parts (hips, trunk, head, upper arms, forearms,
  thighs, shins, 72 kg in all) joined by `Generic6DOFJoint3D` limits taken
  from the body at rest, so a knee or elbow bends only one way whatever pose
  he died in. The killing blow throws the trunk and head most and the legs
  hardly, so the knees buckle and he goes over away from it, onto whatever
  is there: a slope, a step, a wall's foot, another dead man.
- The parts rest on the world and on other dead men, not on the living.
  Once still (0.6 s) or after 7 s the parts are freed and the body keeps
  its pose. The trunk's first touch of the ground raises a puff of dust.
- At most 8 bodies fall at once (5 on a phone, tablet or browser at its
  reduced graphics, the same 8 with "Full detail"); past that, and beyond
  60 m from the eye, the drawn fall below plays. Values: `ragdoll` in
  `assets/data/tuning.json`.

The drawn fall:
- The knees give over 0.32 s and drop the hips.
- The body then topples about its feet (then knees) as a rod: angular
  acceleration 3g sin(tilt) / 2L, away from the killing blow, faster for a
  harder one.
- It bounces once or twice (restitution 0.22), with the shock thrown into
  the limbs and head, and lies along the slope of the ground it fell on.
- Weapons and shields leave the hands as rigid bodies (at most 24, frozen
  after 12 s). A round shield falls as the disc it is: it topples, rolls a
  little and lies flat.

**Hands that touch.** Work that touches another man uses first-person hands
drawn at their true depth (the ordinary ones are drawn pulled toward the
camera, so they would show through a head):
- open palms laid on the skin of his mouth and brow, 3.4 cm out;
- a fist for the knife, which goes in along its own line;
- each a two-bone arm from the shoulder (0.31 and 0.30 m), with the elbow
  sent round his head when the arm must go round it.

**The sword in the hero's hand.** The first-person fist is a piece of its
own set on the hilt, so the grip lies along the blade at rest and through
every blow. The forearm runs from its wrist toward the elbow that a
two-bone arm from a shoulder low at the right (0.27, -0.44, 0.06 in camera
space) would have. The wrist bends at most 50 degrees, and the upper arm goes
on to the shoulder. A blow that would carry the hand past the arm's length
keeps the hand at that length and lunges the view forward instead (at most
0.1 m).

## The lived-in city

`src/world/clutter.gd` scatters grass, scrub and stones over the plain;
baskets, jars, benches, woodpiles, ladders and weeds before the houses;
washing on the flat roofs; stalls and carts in the square. Each kind is one
mesh drawn many times, batched per 64 m tile so distant tiles drop out.
Thinning the grass with distance, after Spatial Gardener, was built and
measured: it saved at most 2.2 % of the triangles and added draw calls, so
it was left out.

**Things grown and made, not put together.**
- **Trees** (`Arbor`): the boughs reach for points scattered through the crown
  and are as thick as what they carry; sprigs of drawn leaves, bark from a
  photograph. A mesh carries coarser drawings of itself for the distance, and
  the trees of Troy are drawn patch by patch (`Props.TREE_PATCH`), so that each
  patch is drawn as finely as it is near: 1.6 million triangles of trees in the
  Thracian camp became 74 thousand.
- **Rock** (`Boulder`, `Scans`): closed boulders split along flat faces, and
  photoscanned stones on the plain, the shores and the cliffs.
- **A hearth** (`Hearth`) burns billets on a bed of embers in a ring of
  blackened stones. **Jars** (`Pottery`) are thrown shapes. **Fleeces** (`Fur`)
  are drawn in shells. **Cloth** (`Draped`) lies in folds over a table or a man
  who sleeps.
- **A camp asleep** (`Bivouac`; 10.471-473): fleeces, spears upright by their
  butt-spikes, and the king's chariot (`Chariot`: a floor of straps, a bent
  rail, four spokes to a wheel) with its team.
- **The camp by the ships** (`Camp`): log huts under reed thatch, and an earth
  bank with palisade and towers, broken through where Apollo kicked it down.

**Fire** (`src/world/fire.gd`, `flame.gdshader`). Every torch, hearth,
brazier, pyre and burning house is made of tongues of flame: upright drops
eaten away by noise that streams up them, white-gold at the heart and red at
the ragged edge. `Fire.spread` lets one burn over all of a thing, a tree's
crown or the rushes along a bank.
What burns all over keeps its flames: they stand where they are born, tongue
beside tongue (`Fire.spread`). A torch's or a lamp's stand on the wick, one in
another; only a great fire throws them up. Smoke widens as it rises, puff into
puff: a thread from a lamp, a column from a house. A brand in a man's hand keeps its own too, and
they lie back along his way as he runs (`Fire.carry`). A tree takes fire from within (`Fire.take_tree`):
it runs through the crown, the leaves go black, thin and glow here and there,
embers go up and billowed smoke stands over it.

**The plain.**
- **Meadows** (`Clutter.meadow_spots`): 120 patches of green grass with
  flowers standing in it, 7 m across and thick in the middle. Two in three
  lie on the plain the Scaean Gate looks out on. Each is red poppies or white
  asphodel and yellow-eyed chamomile.
- **The ground itself** (`ground.gdshader`) carries the meadows further: sun-
  bleached straw on the rises, bare trodden earth in patches, and
  wildflowers painted into the greenest grass (one in a 45 cm cell at most).
- **Before the gate** (`Clutter.spent_arms`): 260 broken spears and clusters
  of arrows stand in the earth, the leavings of nine years of war.

**The town.**
- **Paving and footings** (`rubble.gdshader`): stones of slightly different
  warmth, worn paler in the middle by feet, stained in damp patches, with
  moss coming and going along the joints.
- **Greenery:** pots of herbs or young olives stand by two doors in five, and
  vines climb two house fronts in five (`Clutter.house_spots`; nothing is set
  in a doorway).
- **Lamplit windows:** four windows in ten have a lamp burning within at
  night (`TroyBuilder.LIT_WINDOWS`). The opening's own material
  (`dark.gdshader`) glows where the vertex alpha marks it lit, each window
  flickering in its own time, so it costs no extra draw call.

**The Cyclops's cave** lies at the foot of a mountain: the rock goes up from
over its mouth and closes round its yard, and there is no way behind it.
Inside (`Cave._dress`; Odyssey 9.218-223):
- straw trodden into the floor of the folds;
- the giant's bed of fleeces;
- pails and bowls swimming with whey;
- the bones of his suppers by the hearth;
- stone hanging from the roof over the back of the cave.

All of it is in the cave's own surfaces, so it costs no more to draw.

**Sheep that live** (`src/world/sheep.gd`, `assets/shaders/fleece.gdshader`,
stage `--scene=flock`). The Cyclops's flock, the Cicones' at pasture, and the
young ram and black ewe led down to the dead (10.527) are one animal in three
kinds: ewe, ram and lamb. Each is one mesh, sculpted in code, on 15 bones.
- **It walks by being moved.** Whoever leads a sheep only sets where it is; it
  measures its own way over the ground and keeps step with it. A hoof set down
  stays while the body passes over it. The arithmetic of a step is shared with
  the horses (`src/world/gait.gd`).
- **It has its own mind.** It grazes, looks up, chews, flicks its ears, lies
  down for the night, and gets up with the dawn. A led one is afraid: the head
  is high and the ears are back.
- **Its wool** hangs in curled locks where the renderer can afford them, and in
  the tufts of the mesh on a phone. A ram carries horns and a mane.

**Out under the ram** (`mission_cyclops.gd`; Odyssey 9.425-461; its paces are
"tuning" in `cyclops.json`):
- The sheep go out three abreast with a man lashed under each middle one, and
  the great ram comes last with Odysseus under it. All of them walk one path
  laid in the cave, past Polyphemus on his knees beside the door.
- The player hangs in the ram's wool and slides from side to side. The giant's
  own hand goes over the ram's back and down one flank; it closes on whoever
  is still on that side, and the ram stands until it opens.
- At his knees the ram halts, and he asks it why it comes last (9.446). That is
  filmed: ram, man and giant in one picture, the blind face, and the face of
  the man who hears it with the fingers beside him.
- The stances are `cling` and `grope`; `Sheep.flank` says where the wool is, for
  the hands of both.

**A field that moves** (`tuning.json` "meadow", "wind", "air", "blood").
- **Grass underfoot** (`Meadow`): a carpet of tufts that follows the eye over
  the plain, 3,600 to 18,000 of them by quality on a computer and 700 to
  2,800 on a phone or in a browser. It thins out toward its edge,
  is thin where the ground is trodden, and does not grow in the town, on the
  roads or in the river.
- **Wind:** one wind moves the grass, scrub, crowns of trees, cloaks and
  crests, in gusts that cross the plain. Grass and scrub are parted by whoever
  walks through them.
- **In the air** (`Air`): dust and down turning in the sun, or sparks and ash
  over the burning city; not on phones or in browsers.
- **Blood** lies in runs and spatters on the hero's blade and fist and on the
  man who was struck, near black where it is thick, and dries off the blade
  in 110 s. The Blood option turns it off.
- **Dust** rises under running feet.
- **The grade** follows the hour of the day, and each scene.

**What it costs on a phone** (`--bench`, gate battle, phone path): draw
calls 379 to 391 and triangles 524,000 to 538,000. On a phone or in a browser
the meadows are half as many, and they, the spent arms, the pots and the
vines are drawn only within 32 m (`Clutter.LITE_NEAR`).

## Tone and content

Blood on hit, on the ground and on the screen edge when wounded; bodies stay
where they fall. Blood can be switched off in the options, and with it the severing
of a finishing blow.

## Text

Dialogue is written for the game, following Homer closely. Direct quotations
are from Samuel Butler's prose translations (1898, 1900), which are in the
public domain, and are marked as quotations in the mission data.

## Technology

Godot 4.6, GDScript, Forward+ renderer, Jolt physics. The geometry and sound
are generated in code, with two exceptions: the human bodies, baked
offline from MakeHuman's base mesh and targets by
`tools/makehuman/bake_bodies.py` into `assets/bodies/` (4.8 MB), and their
ambient occlusion, traced by Blender with `tools/blender/bake_ao.py`
(0.1 MB); and the photographed world (`assets/polyhaven/`, 16 MB), Poly
Haven's CC0 assets:

- **Eleven texture sets** (1K colour maps; 512 px normal, occlusion and
  roughness maps, since a normal map takes twice a colour map's room on the
  graphics card and the web build carries two copies of each), fetched by `tools/polyhaven/fetch.py`: grass, earth and scree
  for the ground, cobbles for the squares, mud brick and plaster, timber,
  fieldstone, the faces of the citadel's and the great houses' blocks, and
  the islands' cliffs and sand. Each is toned to the game's own colour for
  that surface (the picture's colour divided by its mean, times the
  surface's colour), so the palette holds. Stochastic ground is read twice
  and cross-faded so it shows no repeat; the citadel's and houses' blocks
  stay procedural, each reading the stone picture at its own offset.
- **Eight photoscanned stones** reduced in Blender by
  `tools/polyhaven/models.py` from 5,600 to 98,000 triangles to 700
  (field stones of the plain) and 2,400 to 3,000 (the islands' boulders and
  faces of rock), which Godot thins further with distance. The faces of
  rock are turned to look downhill, their open backs in the slope. On the
  islands' stony slopes three places in ten that would hold maquis hold a
  boulder instead. Each boulder leans back with the slope, is set down to
  its waist (a rounded stone shows no undercut) and sits on the ground as
  it is drawn, not on the smooth height between the grid's corners, and soil
  climbs its foot.

The procedural surfaces remain as the fallback, drawn when
`photo.enabled` in `tuning.json` is false or with `--nophoto`.

Code taken from other MIT-licensed Godot projects (the sea's chop, the
clouds, the river's flow) is listed with its licences in `THIRD_PARTY.md`;
the noise textures those projects ship as images are made in code here.
The volumetric clouds from SunshineClouds2 are ported but switched off
(`clouds.enabled` in `tuning.json`): on the machine the game is built on,
with no graphics card, they turn the frame black, and they have not yet been
seen on real hardware. Rapier physics (the Godot Rapier extension) was tried
in place of Jolt on the gate battle: physics took about 47 % longer, one
test failed, and a native extension cannot load in the browser, so Jolt
stays.

## Mobile

One project serves desktop and mobile. `Game.mobile` is true on Android and
iOS (or with `--mobile` on a desktop) and switches on:

- **Touch controls** (`src/ui/touch_controls.gd`): a thumb-stick that appears
  under the left thumb, drag-to-look on the right, buttons for the fighting
  hand. They press the same input actions as the keyboard, so the player code
  is unchanged.
- **A lighter graphics tier**: Godot's Mobile renderer; no ambient occlusion
  or volumetric fog; a sky drawn once; terrain and city cut into 48 m pieces
  because the Mobile renderer lights each mesh with at most eight lamps. The
  Graphics option picks a row of `Game.LITE_TIERS`: the share of the screen's
  pixels given to the 3D view (0.5 / 0.67 / 0.85; the interface is always at
  full resolution), shader detail (the bump pass and full noise from Medium
  up), shadow reach, glow, torch range and crowd size (60 / 75 / 90%). Medium
  is the default.
- **Cheaper frames on a phone or in a browser** (`Game.lite`). Measured
  with `--bench` (`src/debug/bench.gd`) in the Scaean Gate battle on the
  phone path:
  - **Shadows:** figures further than 18 m from the eye cast none
    (`Humanoid.SHADOW_NEAR`).
  - **Animation:** figures beyond 12 m animate every other frame, and those
    beyond 28 m every third. Each takes the time it skipped when it does.
  - **Soldiers:** a man further than 30 m from the hero thinks and moves
    every other physics step. A man standing still on the ground is not
    swept against the world.
  - **Faces:** a face moves its expression within 6 m (9 m on a desk). Out of
    talk, only a face within 4 m darts its eyes. A face's materials are sent
    only what has changed.
  - **Shared work:** living soldiers' positions are gathered once per physics
    step for keeping them apart, and `Data.tune` remembers its answers.
  - **Loading:** the blood effects are drawn once behind the loading screen,
    so a browser compiles their shaders there and not at the first blow.
- **Adaptive resolution**: `Game._process` watches the frame rate and scales
  the 3D resolution down under 26 fps and back up over 52, between half and
  all of the chosen tier. Nobody has measured a phone, so the game measures
  itself.
- **Layout**: on a tablet, text at 1.3x. On a phone (`Game.phone`: a screen
  under 3.7 inches on its short side, or `--phone`) the interface is drawn at
  1.7x with running text a quarter larger again, the touch buttons take their
  own closer-set positions (`TouchControls.PHONE_OFFSETS`, none under 10 mm
  across), speech sits at the top and notices between the thumbs, and the
  option panels scroll.

## Web

`Game.web` is true in a browser (or with `--web` on a desktop). The web build
is single-threaded WebAssembly on the Compatibility (WebGL 2) renderer and
shares the lighter graphics tier with mobile (`Game.lite`). Browser-specific
behaviour: the pointer is taken on a click, with a free-cursor fallback when
the page refuses; Ctrl is not a game key; the sound bank is built between
frames because there are no worker threads; torches far from the eye are put
out because that renderer draws only a few dozen lamps. `tools/web/` packs the
export as a claude.ai Artifact.

The Artifact page sizes the canvas itself, at the screen's own pixel density
(up to 3x, capped at 4.2 million pixels), so text is sharp on a phone. A
phone held upright gets the game turned a quarter: the page rotates the
canvas with CSS and the packer patches the one function in Godot's loader
that maps a touch to canvas coordinates. The page tells the game what it is
running on (`--mobile`, `--phone`).

**One colour in both renderers.** The browser's renderer hands a shader its
colours as the screen codes them and draws each light that casts shadows in a
pass laid over the rest; left alone, faces come out burnt and rock too pale.
Every lit shader therefore mixes in light (`coding.gdshaderinc`: `web_lin`,
`web_out`) and ends with `web_light.gdshaderinc`, which gives the sun's pass
only what is missing. It has no per-instance values either: `Mats.set_own`
gives a mesh its own copy of a material there (its blood, its hair's swing).
Black hair takes a faint gleam of the sky, or a beard in the sun is one blot.

## Sound

Three sources, all synthetic, none recorded:

- **Effects and ambience** are rendered by `tools/audio/make_sfx.py` at
  44.1 kHz: `assets/audio/sfx/<id>_<n>.ogg` with several variants of each
  (counts in `assets/audio/sfx/index.json`) and 24-second seamless loops in
  `assets/audio/ambience/`. A blow is layered from its parts: a punch, the
  crack of the point or the bite of the blade, the wet tail, a bronze ring
  when it meets a helmet or a shield boss. The ox-hide shield booms like a
  drum, a man falls knees first, then his body, then his gear. Swings are
  heard as the weapon comes through, not at the wind-up. Cries, grunts and
  the watch's shouts are spoken by the Kokoro model and driven into
  distortion; the feast is Kokoro voices talking over each other behind
  timber. Impacts are tuned for phone speakers: their weight sits in
  overtones above 150 Hz rather than in a fundamental a phone cannot play.
  `Sfx.strike` picks the sound of a blow from what it met (shield, stealth,
  cut, thrust, head); each play takes a variant at random, never the last one,
  with a small change of pitch and level. Soldiers' footfalls carry the rattle
  of their gear; men grunt as they put weight behind a blow; a parry is a
  scrape of bronze on bronze. Far sounds are muffled by distance on desktop
  and Android (a browser's audio engine plays them unfiltered).
- **Music** is composed and rendered by `tools/audio/make_music.py` into five
  looping tracks (`assets/audio/music/`): `theme` (title screen), `battle`,
  `night` (the horse, the sleeping city), `lament` (Andromache, endings,
  defeat) and `lyre` (Walk the City). D minor leaning on the lowered second, the nearest modern scale to
  the Greek Dorian. Mixed for phone speakers: little below 150 Hz.
- **Voices** are rendered by `tools/audio/make_voices.py` with the Kokoro
  text-to-speech model, one file per line of the mission data
  (`assets/audio/voice/<mission>/<key>.ogg`) and one per narrated text. Each
  speaker has a cast voice; gods get a long hall, voices outside the horse
  are muffled. Homeric names are spelled out in phonemes because the model's
  dictionary gets most of them wrong.

`Sfx.speak` plays a line and returns its length, which sets how long the
subtitle stays. Music and ambience duck 8 dB under speech.

Nothing is synthesised while the game runs. (Until the phone fixes, effects
were built at start-up; in a browser that took about 25 seconds of the main
thread, in slices that made the first half-minute of play stutter.)

## Touch look and smooth movement

A drag's movement is measured by `TouchControls` from each finger's last
position, never from the engine's `relative`: in a browser Godot measures that
from whichever finger came first in the previous touch event, so with a thumb
on the stick and another looking it was off by the distance between the
thumbs, and the view jumped round by up to a few hundred degrees.

A finger lifted is always let go. The controls stay awake through a pause, so
a thumb lifted while the game was paused still stops the walk. Pausing,
leaving the screen and losing the window's focus let go of the stick and
every button held. A mission also starts with every movement and action
released, so nothing pressed in the last one (a checkpoint restart included)
walks the hero on by itself.

The body moves in fixed physics steps (60 a second) while a phone draws at its
own uneven rate. `Player._process` draws the eye between the body's last two
steps, so walking does not stutter against the smoothly turning view.

A wall stops bronze as it stops a man: no blow, kick, shield or silent hand
reaches through one, for the hero or against him (`Battlefield.wall_between`).
A man with a corner between him and his enemy goes round it. The inside of a
house that no way leads into is not walkable ground (`Walkable`): men fighting
close up against such a house took their way from the floor within and stood
there for good.

A wall turns a man's step and never holds him (`Footing`, for the hero and
every soldier). The engine's own step stops a body on the ground dead when it
meets a second wall in one step, and the inside of the citadel's curving wall
is a second wall at every seam: a man who pressed slantwise along it stood
there as if held. The walls just met are remembered for a moment and the pace
into them is taken off before the step, so he goes on along them. A corner
still stops him. A plank or a stair on a soldier's way is gone up from its
foot: he goes there first, not to the side of it (`Footing.next_on`).

## Checkpoints

Each `mark()` in a mission script that the player reaches in play is a
checkpoint (`Game.checkpoint`). A defeat offers "From the last checkpoint"
first, then "Start over"; the pause menu offers it too. Started from a
checkpoint (`Game.start_mission(id, mark)`), the mission plays itself as it
does for the harness (`autoplay`: waits cut short, lines unspoken, marches
and fights resolved at once) behind a dark cover, up to that mark, and hands
over there; catching up takes under 15 s of game time. Completing a mission,
or starting it over, clears the checkpoint. Harness: `--resume=<mark>`,
`--die=<seconds>`.

## Scenes and skipping

A mission script brackets each stretch of story with `scene_begin()` and
`scene_end()`. Inside one, the Skip action (Enter, right stick, the SKIP
button) ends every line, wait and title card until the scene closes. Anything
the player must do stays outside a scene, so a skip always lands on the next
thing to do. Title cards are narrated and are scenes too.

**Filmed like a scene in a film** (`src/missions/coverage.gd`, `cinema.gd`,
`Mission._frame_speaker`). A line spoken by a figure within 22 m (scaled for
a giant) and not under a scripted shot is cut into the pictures `Coverage`
plans for it:
- **The cutting:** a scene opens on both people, goes over the listener's
  shoulder to the speaker, in close as the line goes on, and across to the
  listener's face for his answer. A strong feeling goes straight in close. A
  giant is taken from beside the one he speaks to, looking up. The camera
  stays on one side of the line between two people the whole scene through.
- **The lens:** long (23 degrees for a face), with the background out of
  focus on a computer, and the focus drawn from the shoulder to the face.
  Every picture moves a little.
- **The hero is in the picture** (`HeroDouble`): a figure of him stands where
  he stands, is filmed as the others are, listens, answers and plays the
  scenes that need him.
- **Nothing before the face** (`Mission._picture`): a picture is taken only
  where a wall, a tree, a bystander or the man's own spear does not cross the
  line to the head. If the front is shut off the camera goes round him; in a
  close-up his spear is left out. Shields are lowered to speak, and
  followers stand still while they are filmed. When every planned place is
  shut off the camera looks round the speaker for an open one before it
  takes a worse picture. The listener's shoulder may stand in the picture,
  but the camera swings out until it is clear of the speaker, never past his
  profile (`Coverage.SHOULDER`, `PROFILE`). A picture of two opens its angle
  until both heads are in it, however low one of them kneels.
  Spears stuck in the ground or lying within 1.4 m of the lens are not drawn
  while it stands there.
- **To whom he speaks:** the hero's words go to whoever spoke last, else to
  the one he looks at, the nearer first; one who sits or kneels hears him as
  well as one who stands (`Humanoid.can_listen`).
- **The light:** a soft lamp stays an arm's length from the face, by the
  mission's hour (`cinema.lamp` in `tuning.json`), and nearer and dimmer
  when somebody stands close before him, or it would hang behind that one's
  head. Where a hearth already lights the faces a mission asks for less of
  it (`lamp_share`).
- **The teller's voice** (a line with no name) belongs to nobody in the
  picture: no lips move to it. It is heard over the hero's face, or over
  whom the mission's `"shots"` entry names.
- **Two who sit, kneel or lie** are filmed where they come to rest, even when
  the scene opens as they go down (`Humanoid.settle`).
- **What is read:** the name and the words stand in the lower bar, two lines
  at a time, turned with the voice. No gauges, objective, notices or water
  on the lens are drawn over a scene. Out of a scene the words have a dark
  edge and a soft shade behind them (`Hud.SHADE`), so that they are read
  against sky and sand; a gauge has the colour of what it measures, and its
  name an outline (`Hud.set_meter`).
- **On a ship** a picture planned on her deck rides with her, and one marked
  `"aboard"` stands on her without following anybody.
- **Helmets:** in close pictures of a man in a helmet the frame opens until its
  bowl is in it, over a face as large as may be.
- **The player gets back the eyes that are his then** (`Cinema.view`, asked of
  `Mission.view_camera`): the hero's own, the helmsman's view on a ship, or the
  swimmer's, wherever the scene has left him, not the camera it took over from.
- **The camera stays over the ground and the sea** (`Cinema.OVER_GROUND`,
  `OVER_WATER`): a duel may end on a slope. A place with rock over it says its
  own floor (`Mission.lens_floor`).
- **The scripted player watches the picture**: it reports a black screen, a
  letterbox or another's eyes while the player has the man, and a line of a
  scene that is seen through the player's own.
- A mission's `"shots"` entry for a line may ask for one kind of picture,
  whom to see while a voice is heard, or the hero's own eyes. The turns of
  the story are staged shot by shot in the mission scripts: the dragging of
  Paris by the crest, the washing of the feet (Eurycleia on her knees with his
  foot in her hands over the bronze basin, which goes over as she knows the
  scar and lets the foot fall, *Odyssey* 19.467-475),
  Apollo's blow and Patroclus' last words, the opened
  gate of Troy, Penelope in the hall, the Cyclops' curse.

The scene's end gives the controls back (`Mission._framed`).

**Acting a line.** `make_voices.py` writes a lip track beside each mission's
voices (`lips.json`, 30 steps a second, two channels "open|wide"). Open is
the voiced energy (200-3000 Hz); wide is where it sits, the ratio of
1.5-3.2 kHz to 250-900 Hz (high for "ee", low for "oo"). A hum with nothing
above it closes the lips (m, b, p); a hiss with no voice leaves the teeth
just parted. The track leads the sound by two frames. In the game
(`Sfx.lip_level`, `Sfx.lip_shape`) the speaker's head wears its own copy of
its materials, and `figure.gdshader` swings the face below the lips down
on the jaw (up to 0.09 rad, about 10 mm at the lips). It also draws the lips
back or pushes them out, and the dark of the mouth with upper and lower
teeth fills the gap. He leans in and
nods on the loud syllables; figures standing near turn their heads to whoever is speaking
before they look at the hero. Lines ending in "!" are spoken 5 % faster and
1.5 dB louder, questions 3 % slower.

**The mouth's shapes** (`src/actors/viseme.gd`, `tools/audio/make_lips.py`).
Rhubarb Lip Sync (MIT, run offline from the user's fork) listens to every
recorded line with the line's own words to go by, and its cues are kept as a
third channel in `lips.json`: one letter per 1/30 s. A lips shut (m, b, p),
B teeth nearly together, C open, D wide open, E a little rounded, F puckered,
G lower lip to the upper teeth (f, v), H the tongue behind them (l), X at
rest. `Viseme.at` mixes the letters within 85 ms of the moment by nearness,
so one shape runs into the next; the two the ear would miss first, A and G,
are made in full however short they are. The loudness (the open digits) says
how far the jaw drops. Three shapes were added to the MakeHuman faces for
it: the lip on the teeth, the tongue's tip, the lips thrust out; and the
tongue now goes down with the jaw. A line without a recording is given
syllables of its own (`Viseme.babble`). The open and wide digits still place
the phrases, the nods and the brows.

**Hands** (`src/actors/gesture.gd`). A speaker has a handful of gestures for
each mood (an open hand, both hands out, the arm straight at the man, a fist
before the chest, a hand to the heart, and so on), one flowing into the next
about every 2.3 s and beating time with the voice. A man with a weapon
speaks with the free hand; one holding a child or an oar keeps his hands
where they are.
A speaking hand never comes before the speaker's face: whatever the gesture,
the arm is let down till its fingertips are under the chin, lower still when
the head is bowed (`Gesture.under_chin`); only an arm flung up goes past it.
One who speaks seated looks up to do it. A spear stood on its butt stands
upright beside a man who talks, and a shield can be slung on the back by its
strap (`Humanoid.slung`) when the scene needs both hands and a clear view.

**Sitting.** `&"sit"` is on the ground; `&"seated"` is on whatever is
`Humanoid.seat_top` metres high (a chair, a bench, a stool): the thighs on
the seat, the feet on the floor. `&"grieve"` is seated and bowed over.

**Faces with feeling** (`src/actors/face_acting.gd`, `face_expression.gd`).
Each line has a mood: the mission's `"moods"` entry for its key, or, failing
that, one read from its words (`FaceExpression.guess`). Within the line the
face changes phrase by phrase (`FaceActing.phrases`): a phrase whose own
words name a feeling wears it, one that cries out or asks bears harder, and
the joins are moved to where the voice rests. A man who shouts, begs for his
life or is in pain keeps that through the line. A mood is eleven numbers
(`FaceExpression.MOODS`), each a movement of the face:
- the brows raised or lowered, their inner ends up or down, drawn together;
- the mouth's corners, one corner alone (scorn), the lips pressed, stretched
  or bared, the chin bunched;
- the lids wide or narrowed, the nose wrinkled.

The MakeHuman faces have 21 baked shapes for them (and three more for speech); the sculpted ones are
moved by the shader as below. Folds deepen across the forehead, between the
brows, beside the mouth and over the nose as the face makes them. A beard
goes with its jaw. Grief, pain and fear shake the chin and brows a little,
and strong grief brings tears (Andromache, Penelope). "Moved" is joy and
grief at once, with the eyes full (Eurycleia, *Odyssey* 19.471-472). The
brows are drawn on the skin, and their inner ends slide over the bone beyond
what the shape does, up in sorrow and down in anger (`MHBody.brow_lift`); a
woman's lie higher at rest than MakeHuman drew them, for a quiet face looked
angry. Corners drawn down give way when the mouth is open to speak.

`figure.gdshader` moves the face from them, on the face's own copy of its
materials:
- the brows and forehead (4.5 mm), the inner ends tilting (6 mm, the outer
  ends lifting a little in anger), drawn in by up to 4 mm;
- the lids swinging about each eye's centre, the edge most, the crease
  least;
- the mouth's corners up 3.5 mm and back, or down 2.8 mm;
- the cheeks bunching up under the eyes with a smile;
- the eyeballs turning in their sockets.

On top of the mood:
- **Speaking:** a brow flash on each stress (the voice jumping above 0.6
  after a dip below 0.3); a blink at a pause of 0.2 s; the eyes going off
  and a little down now and then, as a man does who thinks what to say.
- **Where the eyes go:** the angry stare a man down, grief looks at the
  ground, the afraid look about them (`FaceActing.EYES`).
- **Listening:** one who is spoken to answers with his own face
  (`FaceActing.ANSWERS`: anger is met sternly, pleading with pity, fear with
  alarm), nods now and then, and shifts his weight.
- **Fighting:** set hard while he strikes or blocks; pain when struck.
- **A man taken by the throat:** terror, then pain when the knife goes in.
- **Always:** the eyes dart every 0.35 to 3 s.

Faces ease to their mood with a time constant of about 0.1 s. A face more
than 9 m from the eye keeps its shared materials and costs nothing extra.

## Verification

| Check | How | State |
|---|---|---|
| Rules and formulas, deeds of the hands, fighting moves, touch controls and layout, figures, faces and clothes, film and light, sounds, sea and islands, walking along walls, walkable ground, horses | 753 tests, `tests/run_tests.gd` | Pass |
| Whole missions with real walking, fighting and use: all thirteen, on a computer, a phone and in web mode | `--mission=<id> --bot --god` (`--noalarm` for the horse), also with `--mobile --phone` and with `--web` | Pass: 39 of 39 reach their ending, no script errors; the bot sees no black screen, no letterbox left on and no wrong camera |
| Android package is complete | Debug APK built and signed; a mission finished from its contents on the Linux engine | Pass |
| The app builds on a real phone or tablet | — | Not verified |
| Web build boots and takes input | Exported build and the packed Artifact page in headless Chromium | Pass |
| Phone page: landscape turn, 3x canvas, touches mapped through the turn, SKIP | Chromium emulating a 440 x 956 touch screen | Pass |
| The published Artifact inside claude.ai | The owner's screenshot from an iPhone (first version) | Runs; the phone upgrade itself not yet seen on a device |
| Voices and music play; a heard line is released from browser memory | Instrumented page in Chromium (streams registered, started, dropped) | Pass |
| How the voices and music sound | Listening | Not verified |
| Mission scripts reach their end | `--mission=<id> --autoplay` | Pass |
| Player combat through real input | `--scene=arena --autoplay --bot` | Pass |
| Screen transitions | `--tour --autoplay` | Pass |
| Layout, legibility, presence | Screenshots in `production/qa/evidence/` (latest: `ships-and-storm/`) | Looked at |
| Frame rate on real hardware | — | Not verified |
| Volumetric clouds on a graphics card | — | Not verified; switched off |
| Feel of combat, difficulty | Human play | Not verified |
| Sound | Listening | Not verified |

The slice was built on a machine with no GPU and no audio device. The last
three rows need a person at a real computer.

The scripted player is invulnerable and does not sneak, so it proves that each
mission can be finished, not that it is fair or fun. Sneaking past the watch
is covered only by the perception tests and by confirming that being seen ends
the mission.

## Out of scope for the slice

Chariots, archery for the player, ship combat, multiplayer, saving mid-mission.

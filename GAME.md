# The Odyssey

A first-person telling of the siege of Troy, after Homer. Play an Achaean
attacker or a Trojan defender in a Late Bronze Age city rebuilt from the
excavations at Hisarlik.

This is a vertical slice: the whole city, thirteen missions, six from the Iliad
and seven from the Odyssey, and a free walk.
Buildings, clothes and armour, weapons and sound effects are generated in
code. The people's bodies are made from MakeHuman (see *The people* below),
and stone, earth and wood are photographed materials from Poly Haven
(`THIRD_PARTY.md`). The voices are synthetic, and the mouths follow what is
said sound by sound (Rhubarb Lip Sync).

## Play it

1. Install **Godot 4.6** (free): <https://godotengine.org/download>. Take the
   standard build, not the .NET one.
2. Open Godot, choose **Import**, and select `project.godot` in this folder.
3. Press **F5**.

The first launch takes a few seconds to build the city and its navigation
mesh. The navigation mesh is then cached, so later launches are quicker.

A desktop GPU that supports Vulkan (or Direct3D 12 on Windows) is needed.
If it runs slowly, set **Options > Graphics** to **Low**. On a desktop the
option also sets how finely clothes and armour are rounded: at Medium and
High 1.7 and 2.2 times as finely as at Low. On a phone or in a browser, Low
also swaps the MakeHuman bodies for the lighter sculpted figures of earlier
versions.

## The people

Every man and woman, and the Cyclops too, is a real human body made from
**MakeHuman**: eight bodies, men from 25 to 45, two women, an old man and an
old woman, each with a face of their own. You see their own skin: faces that
open their jaw, smile, frown, raise and knit their brows and blink; necks;
arms with hands whose five fingers close round a spear, a sword, a shield's
grip or an oar; legs and feet. Clothes, armour, sandals, hair, beards and
helmets are made in code and cut to each body, so a corslet fits the man
wearing it. The bodies follow every movement the figures make: walking,
blows, falls, takedowns. An arm or head cut off takes its own skin. A man
struck down falls as a body does, in the physics engine: thrown by the blow,
limp at the joints, over steps and slopes and onto other dead men. Blades
ring off shields in sparks.

The bodies were generated from MakeHuman's base mesh and targets by
`tools/makehuman/bake_bodies.py`; only that output ships. Their shading in
the folds (the ear, the nostrils, the eye sockets, between the fingers, the
dark of the mouth when a man speaks) was traced by Blender's Cycles renderer
(`tools/blender/bake_ao.py`) and is stored per vertex. Licence and credit:
`assets/bodies/NOTICE.md`.

## On a phone or tablet

The quickest way onto a phone is the browser version: open the Artifact and
press Play (see *In a browser* below). **Hold the phone sideways.** If the
page stays upright, the game turns itself a quarter so it still fills the
long side of the screen.

The same project also builds as an app for Android and iOS. On a mobile
device it switches by itself to touch controls, larger text, slightly smaller
battles and a lighter renderer. The browser version has been seen running on
an iPhone; the app builds have not been run on a real device.

**Android, the quick way.** A debug build, `the-odyssey.apk` (36 MB, 64-bit
ARM, Android 7 or later), was made alongside this project. Copy it to the
phone, open it, and allow installing from that source when asked. It is not
kept in the repository.

**Android, building it yourself.** In Godot: *Editor > Manage Export
Templates > Download and Install*, then set the Android SDK and Java paths
under *Editor Settings > Export > Android*
([Godot's guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)).
Then *Project > Export*, choose the **Android** preset that ships with the
project, and *Export Project*. With a phone plugged in, the one-click deploy
button in the top bar installs and runs it.

**iPhone and iPad.** This needs a Mac with Xcode and an Apple developer
account, so no build is supplied. In Godot on the Mac: *Project > Export >
Add > iOS*, enter your Team ID and a bundle identifier, export, then open the
Xcode project and run it on the device
([Godot's guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html)).

**Touch controls**

| | |
|---|---|
| Move | Left thumb, anywhere on the left half. Push the stick to its rim to run. |
| Look | Drag anywhere on the right. A thumb resting on STRIKE or SHIELD can still turn the view. |
| STRIKE | Tap for a quick blow; hold and let go for a heavy one. With SHIELD held, a shove. |
| SHIELD | Hold. Raise it just as a blow lands to parry. |
| THROW | Tap. Shown while a spear is in hand. |
| ARMS | Next weapon. |
| CROUCH | Tap to crouch, tap again to stand. |
| SKIP | Shown during a scene. Passes over the rest of it. |
| JUMP | Tap. While stepping aside or back, a dodge. |
| USE | Appears only when there is something to use. Some things must be held. |
| READ | Walk the City only: the chronicle of the place you are standing in. |
| II | Pause. The Android back gesture pauses too. |

On a phone-sized screen the interface is drawn at 1.7 times its desk size,
running text a quarter larger again, and the buttons are at least a
centimetre across.

**Graphics on a phone.** The interface and text are always drawn at the
screen's full resolution. **Options > Graphics** sets the 3D picture:

| | 3D resolution | Stone and ground detail | Sun shadows | Glow | Soldiers |
|---|---|---|---|---|---|
| Low | half the screen's pixels each way | plain | 70 m | off | 60% |
| Medium (default) | two thirds | full bump and grain | 120 m | on | 75% |
| High | 85% | full | 180 m, four cascades | on | 90% |

The named characters (Odysseus, Hector, Andromache and the rest) and your
own arms are sculpted more finely than the soldiers around them, from Medium
up. At Low the soldiers' locks of hair and armour rivets are left off.

The game also watches its own frame rate: under about 26 frames a second it
lowers the 3D resolution a step at a time (never below half of the chosen
level), and raises it again above 52. This game draws its stone, plaster and
ground with procedural shaders rather than stored textures, which is heavy
work for a phone, and how smoothly a given phone runs each level has not been
measured. If it is slow, choose **Low**.

**Full detail, as on a computer.** On a phone, a tablet or in a browser,
**Options > Full detail, as on a computer** turns all of the above off: the
whole crowd (every soldier a computer fields), full detail on stone, ground,
bodies and armour, every figure moving every frame, the 3D picture at the
screen's full resolution. It takes effect from the next mission. The frame
rate watch above still lowers the 3D resolution on a slow device; nothing
else gives. Everything else is the same on every device at every level:
the missions, the controls' actions, the bodies that fall in the physics
engine, the sparks and dust.

To try the touch layout on a desktop, with the mouse standing in for a finger:

```
godot --path . -- --mobile
```

## In a browser

The game also exports for the web (WebAssembly and WebGL 2) and has been
published as a claude.ai Artifact. In a browser it uses the lighter graphics
tier, and on a phone browser the touch controls.

- Click the game to take control of the view. **Esc** frees the pointer,
  **P** pauses, **Enter** skips a scene.
- On a phone the page draws the game at the screen's own resolution (up to
  3x) and plays it in landscape whichever way the page is held.
- Crouch is **C** only (Ctrl+W would close the tab) and the chronicle is **R**.
- The first start takes up to half a minute.

To rebuild the web version and pack it as an Artifact:

```
godot --headless --path . --export-release "Web" builds/web/index.html
python3 tools/web/pack_artifact.py        # writes builds/artifact/
```

The engine is 38 MB of WebAssembly, more than an Artifact file may be, so the
packer gzips it, writes it as base64 text and the page unpacks it in the
browser. The game data goes the same way, in parts that are each unpacked by
themselves and let go, to spare a phone's memory. The packer also makes two small changes to Godot's loader script:
it maps touches correctly when the page has turned the game sideways, and it
lets the game release a spoken line from the browser's audio memory once it
has been heard.

## The modes

From the Odyssey, but played at Troy, and the free walk:

| Mode | You are | What happens |
|---|---|---|
| **The Wooden Horse** | Odysseus, attacker | Keep the men silent inside the horse while Helen calls to them by their wives' names. Climb down at night. Go through the sleeping city without rousing the watch. Kill the guard at the Scaean Gate, lift the bar, and let the army in. Then fight with Menelaus to the house of Deiphobus. |
| **Walk the City** | Hector, at peace | Walk Troy by daylight. Near a place of note, press **Tab** to read what is known about it. |

The Iliad:

| Mode | You are | What happens |
|---|---|---|
| **The Duel** | Menelaus, under the truce | Walk out before the Scaean Gate while both hosts sit to watch. Wear Paris down with your spear. When he is spent, take him by the helmet strap. If you let him rise, the fight goes on. Taken, he is carried off in the mist. |
| **Diomedes' Day** | Diomedes, with Athena's gift | Athena fills your strength: the men on the plain give way before you. Pandarus shoots at you from the Trojan line; kill him. Take on Aeneas until Aphrodite carries her son out of the fight. Athena bids you not fight the gods. Go back to the lines. |
| **The Night Raid on Rhesus** | Odysseus, with Diomedes | After the heron has flown on your right, go through the dark to the Thracian camp. Take the men in their sleep, and Rhesus last, in the middle of them. If the camp wakes, fight in the firelight. Untie the white horses and lead them home. |
| **The Scaean Gate** | Hector, defender | Find Andromache and your son at the gate. Lead the sortie to the oak. Hold the ground against two Achaean attacks. Then the Myrmidons come, led by a man in the armour of Achilles. |
| **The Fire at the Ships** | Ajax, on the shore | Hector is over the wall. Hold the sand before the fleet, and stop Caletor before his fire reaches a ship. Fight beside your brother Teucer until his bowstring breaks. Then go up on the decks with the long sea pike, strike down the men who come with brands, throw water on what burns, and hold Hector off the stern until he shears the pike in your hand. |
| **Achilles and Hector** | Achilles | Drive the Trojans into the Scamander and kill in the ford, until the river itself rises against you and Hephaestus burns it back. Run Hector down along the wall and keep him from the gate. Fight him before his father's eyes. Then, by night, an old man comes to your hut to ask for his son. |

The Odyssey, on the way home:

| Mode | You are | What happens |
|---|---|---|
| **The Cicones** | Odysseus, at Ismarus | Dawn on the strand after the sack: the Cicones of the inland come down from the hills. Rouse your drunken men, form the line before the ships and hold it through the morning. At evening fall back to the ship and row out under their spears. |
| **The Cyclops** | Odysseus, at sea | Row to the land of the Cyclopes and climb to the cave with twelve men. Polyphemus comes home and shuts the door with a stone. Cut a stake from his club, harden it in the fire, give him wine and your name, Nobody. Blind him as he sleeps, get out clinging under a ram, and row away while he hurls rocks at the sound of your voice. |
| **The House of the Dead** | Odysseus, at the edge of the world | Dig a pit, pour the offerings and let the blood of the sheep run into it. The dead come in their thousands: hold them off with your sword until Tiresias has drunk. Speak with your mother, whom you cannot hold, with Achilles, and with Ajax, who will not answer. Then run for the ship. |
| **The Sirens** | Odysseus, at sea | Soften wax for the crew's ears and be bound to the mast. The song pulls your eyes to the meadow: look away. Then take the steering oar through the strait, close under Scylla's cliff and clear of Charybdis. |
| **The Raft** | Odysseus, seven years on Calypso's island | Calypso lets you go. Fell the trees, peg the raft together, set up her mast, and steer by the Bear on your left hand. Poseidon sees you: ride out the storm, take the veil that Ino gives you, and swim for it. Find the river's mouth between the cliffs, sleep in the leaves, and speak to Nausicaa on the shore. |
| **The Bow** | Odysseus, home on Ithaca as a beggar | In your own hall the suitors fail to string your bow. Take it from Eumaeus and string it. Shoot an arrow through the rings of twelve axes. From the threshold, shoot Antinous. Then fight the suitors with Telemachus, Eumaeus and Philoetius. |

At sea, move forward to row harder and left and right to turn the steering
oar. On a touch screen the stick steers. You see your own hands at the work:
on the tiller, bound at the mast, holding the stake in the fire, lifting the
wine bowl, fists in the ram's fleece. It is the same on land: whatever you
**use**, the hero does with his hands, and whoever he does it with takes part.
Spray off the bow and a boulder's
splash land on the view as drops of water.

## Controls

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Move | W A S D | Left stick |
| Look | Mouse | Right stick |
| Strike (hold for a heavy blow) | Left mouse | Right trigger |
| Raise shield (parry: just as the blow lands) | Right mouse (hold) | Left trigger |
| Shove | Strike with the shield raised | |
| Dodge | Jump while moving sideways or back | |
| Throw spear | G or middle mouse | Right bumper |
| Bow: draw, and loose | Hold Strike, let go (a tap looses at half draw) | Right trigger |
| Change weapon | 1 2 3, wheel, or Q | Y |
| Use (and silent takedown) | E (some things must be held) | X |
| Run | Shift | Click left stick |
| Crouch | Ctrl or C | B |
| Jump | Space | A |
| Chronicle | Tab | Back |
| Skip a scene | Enter | Click right stick |
| Pause | Esc | Start |

## How fighting works

- The **spear** has the longest reach and hits hardest. It can be thrown. You
  carry two; spears lying on the field can be picked up.
- The **sword** is quicker and shorter. You draw it automatically when the
  last spear is gone.
- The **dagger** (Odysseus only) is for a man who has not seen you.
- **Tap Strike** for a quick blow. Blows that land one after another build a
  chain, each a different blow: with the sword a slash, a backhand and a chop
  from above; with the spear a thrust, a thrust at the face and a sweep of
  the shaft that can take three men. The second comes faster and the third
  hits hardest and leaves the man reeling.
- **Strike while sprinting** for a running blow: a lunge with the sword, a
  charge with the spear, carrying you forward into it.
- Some blows are **critical hits**: double damage, and the world slows for a
  moment. They come more often on a man who is reeling, from behind, with a
  heavy blow and on the head.
- A man who reels, or who is nearly spent, can be **finished**: "Finish him"
  shows on the screen, and your next blow on him is a finishing blow. With
  the sword it takes his head, with the spear it runs him through and
  throws him down, with the dagger it opens his throat. A critical killing
  cut can also take an arm. (With Blood off in Options, nothing is cut off.)
- **Hold Strike** and let go for a **heavy blow** (a cleave with the sword
  that takes two men, a driving thrust with the spear): slow and costly, but
  it breaks a raised shield and drives the man back. Enemies do the same; watch
  for a long wind-up.
- A raised **shield** stops blows from the front and costs stamina. Raise it
  **just as the blow lands** and you **parry**: he is thrown off balance, and
  a blow struck while he reels is a **riposte** that does half again as much.
  A heavy blow, or a blow on an exhausted arm, drives through a shield held
  up too long.
- **Strike with the shield up** to shove a man back and leave him reeling.
- **Jump while stepping sideways or back** to dodge: a blow passes through you.
- Blows land with weight: men are knocked back, and a heavy blow is felt.
- **Aim assist** (on by default; Options to switch it off) helps a little in
  a fight: the view eases toward the enemy nearest your crosshair while you
  move or look, turning slows slightly while the crosshair is on a man, a
  blow turns you the last few degrees onto him, and a thrown spear bends a
  few degrees toward a target near the crosshair. It is stronger on a touch
  screen or gamepad than with a mouse.
- **Aristeia**, the hero's day of glory. Parries, ripostes, finishing blows,
  critical hits and kills fill a meter under your stamina bar. Getting hurt
  drains it. When it is full you are in an aristeia for a few seconds: a war
  cry, the men against you falter where they stand, the men beside you take
  heart. Your blows hit harder and come faster and cost no stamina, and the
  meter runs down as you fight. A deep wound ends it.
- Blows to the head do more. Bronze turns part of a blow to the body.
- Health comes back slowly when you are out of the fight.

**How the men fight.** Enemies do not queue up in front of you, and your
own men do not trail behind you like sheep.
- **Taking turns:** only two men strike at you at once. The rest wait their
  turn in a ring a few steps off, at your flanks and back, and step in when
  a place opens.
- **Footwork:** a man in reach keeps the distance his weapon wants (a
  spearman at the reach of his spear, a swordsman closer). He circles,
  steps in to strike and steps back out.
- **Reading you:** a practised man sees a heavy blow being wound up and
  steps back from it or gets his shield up.
- **Nerve:** a man outnumbered or badly hurt gives ground behind his shield,
  or breaks and runs, then steadies and comes back. When a captain falls,
  the men near him are shaken.
- **Sharing out:** men spread over the enemies in front of them instead of
  all going for one.
- **Your men:** they go first for whoever is attacking you. When you march,
  they walk beside and behind you in a loose wedge, the way you are going.
  When you stop and look round, they hold their places and watch their
  sides.
- **Their steps** go the way they move: to the side as they circle, back as
  they give ground.
- **Coming back:** men who have fought and steadied, but have ended up far
  off, walk back to the fight. A battle does not end with idle men at the far
  side of the field.

**Moving.** You walk slower backward and to the side than ahead, take a
moment to get into a run, and stop quicker than you start.

On the night of the horse, a watchman sees in front of him and hears running
feet. Crouch to move quietly. If one sees you, you have a few seconds to
silence him before he rouses the city and the mission is lost.

**Silent takedowns.** Come up behind a watchman who has not seen you, or
over a man asleep, and **[E]** appears: press Use (or strike) to take him.
Odysseus seizes him from behind with a hand over his mouth. The man throws
his head back and claws at the hand, and his spear falls. The knife goes in,
he fights it and weakens, his knees go, and he is lowered on his back
without a sound. A sleeper starts awake under the hand, struggles where he
lies and goes still. It takes between two and three seconds, and a
watchman who can see you meanwhile will see it.

**Checkpoints.** Every turn of a mission's story is a checkpoint. If you
fall, or the mission is lost, you go back to the last one you reached:
**From the last checkpoint** is the first choice on the defeat screen, and
the pause menu offers it too. The mission catches up to that point behind a
dark screen in a few seconds. **Start over** begins it again.

## What is excavated and what is reconstructed

| Excavated | Reconstructed |
|---|---|
| The citadel's size and oval plan | The whole summit: palace, temple of Athena, houses of Hector and Paris. Later builders levelled it. These follow Homer's placement and the megaron plan of the houses below. |
| Battered limestone walls with vertical offsets every ten metres; mudbrick above | Height and form of the breastwork |
| South Gate with Tower VI i and the stelae; East Gate behind its overlapping curtain; the blocked West Gate; the North-East Bastion and its cistern | |
| Large freestanding terrace houses; small VIIa houses and sunken storage jars against the wall | Which house belonged to whom |
| A lower town, and its rock-cut ditch with a gateway gap | The lower-town wall, the position of the Scaean and Dardanian Gates on it, and the street plan. The town is also compressed to about a quarter of its true area. |
| Boar's-tusk helmets, bronze cuirasses and greaves, socketed spearheads, Naue II swords, ox-hide shields | Colours of cloth; which side wore what. Trojans are given Anatolian pointed helmets after the King's Gate relief at Hattusa. |

The plain, the camp and the shore are drawn much closer to the city than they
were.

## Text and sources

The missions follow the books and lines of the *Iliad* and the *Odyssey* named
for each of them in `design/game-brief.md`, and for the horse and the sack
also the summaries of the *Little Iliad* and *Sack of Ilium*.
Dialogue was written for the game and keeps close to Homer. The one direct
quotation, on the title screen, is from Samuel Butler's translation of 1900,
which is in the public domain.

The great gods are heard, not seen: Athena, Apollo, Poseidon. What Homer gives
to their hands the game gives to mist, thunder and chance. Only those who come
to a man face to face are shown: Aphrodite over her son, Calypso, and Ino with
her veil. Homer never says what
the Sirens look like; the game shows them as later Greek art does, women with
a bird's wings and tail and a hawk's feet, perched on two crags over a meadow
of bones. Scylla is shown only as far as Homer shows her.

## Voices and music

Every line is spoken, and the introductions and endings are narrated.
Odysseus, Hector, Andromache, Menelaus, Helen and the rest each have their
own voice; Athena
and Apollo speak from a long way off; Helen and Sinon are heard through the
planks of the horse. Subtitles stay on.

**The voices are synthetic.** They were generated ahead of time with the
Kokoro text-to-speech model and are not recordings of actors. To sound
less like a machine reading, each speaker keeps the model's natural pitch,
breathes before a sentence, pauses as the punctuation asks, and never says
two sentences at quite the same pace; a cry is spoken a little faster and
louder, a question a little slower. The Greek names
were given their traditional English pronunciations by hand. They have not
been checked by ear: this project was built on a machine with no speakers.

Eight pieces of music were written for the game and synthesised in code
(strings, horn, choir, a reed pipe, a lyre and skin drums): a march for the
title screen, a drum-driven piece for the fighting, a sparse one for the
night in the city, a lament for partings and endings, a lyre air for
walking the city, a breathy wooden flute over drones and frame drums for the
open sea, the same flute crying over drums in a seven-beat measure when the
boulders fall and in the strait, and the Sirens' song (two voices winding
round each other over a lyre). The sea pieces are original, written in the
manner of a modern film score for the Odyssey; they quote no existing score.
Music drops under speech.

The sounds of fighting are built from their parts: the punch of a blow, the
crack of a spear point or the bite of a sword, the wet tail of a wound, the
ring of bronze when a helmet or a shield boss is struck, the drum-like boom of
an ox-hide shield. Spear and sword sound different in the air and in the
flesh. A man going down is heard knees first, then his body, then his gear.
Every sound has several versions, so no two blows sound alike. The cries and
the shouts of the watch are synthetic voices, driven hard. Everything is tuned
to come through a phone's own speaker.

Story scenes are framed like film: the picture closes to a wide letterbox,
and some are shot from the story's own camera (the voyage opens on a crane
down from the sky into Odysseus' eyes; the giant is seen from the floor of
his cave). When someone else speaks, the camera cuts to a close-up of the
speaker, softly lit, drawing in on the face over the line, and back to your
own eyes when Odysseus or Hector answers. While the same person goes on,
the camera stays on them without a cut. The speaker's jaw and lips follow
the recorded voice, syllable by syllable: opening on the vowels, drawn back
for "ee" and rounded for "oo", closed on m, b and p, teeth showing; he leans in, nods on the stresses and
talks with his hands, and the people standing by turn to look at him. Faces
carry the feeling of the line. Andromache's inner brows rise and her mouth
turns down in grief, Deiphobus knits his brows in anger, Polyphemus smiles
over the wine, the eyes go wide in fear. A brow lifts on a stressed word,
the eyes blink at a pause and dart about, and the listeners' faces answer
the speaker's. Men grimace as they strike and show pain when hit.
Scenes can be skipped: **Enter**, the right stick, or the SKIP
button on a touch screen. A skip jumps to the next moment you have to do something.

To regenerate the audio (`pip install kokoro-onnx numpy scipy`, ffmpeg for
the effects and music, and the Kokoro model files). Voices are written as
WAV, which Godot compresses with QOA: in a browser it starts at once, where
an Ogg would first be decoded whole.

```
python3 tools/audio/make_voices.py --model /path/to/kokoro
python3 tools/audio/make_sfx.py --model /path/to/kokoro
python3 tools/audio/make_music.py
```

## Options

Mouse sensitivity, field of view, volume, difficulty, graphics quality, blood
on or off, inverted look, head bob, fullscreen (on a computer), full detail
(on a phone, tablet or browser).

- **Aim assist** is described under *How fighting works*.
- **Difficulty** changes how much a blow hurts you: *Bard's tale* (about half),
  *Warrior* (the default), *Hero* (half as much again). Combat has only been
  tested by scripts, not by a person, so expect to adjust this.
- **Blood** removes the spray, the pools and the red at the screen edge.

## Licences

The game's own code and data are in this repository. It runs on
[Godot Engine](https://godotengine.org/license) (MIT licence), whose notice
must accompany any build that is passed on: the Artifact page carries it under
"Engine licence".

The two typefaces, Cinzel and Crimson Pro, are under the SIL Open Font Licence
1.1; the licence texts are beside them in `assets/fonts/`. The voice files
were generated with [Kokoro](https://github.com/hexgrad/kokoro) (Apache-2.0)
through [kokoro-onnx](https://github.com/thewh1teagle/kokoro-onnx) (MIT); the
model itself is not part of this repository.

## Known limits

- The world is built in code too. The plain before the Scaean Gate has
  meadows of poppies and asphodel, and spears and arrows still standing in
  the earth from nine years of war. The town has worn, mossy paving, pots of
  green by the doors, vines up the house fronts and lamps lit in its windows
  at night. The Cyclops's cave has straw in its folds, a bed of fleeces, pails
  of whey, the bones of his suppers and stone hanging from its roof.
- People are MakeHuman bodies with photographed skin and hair of strands, all
  moved in code; nobody was filmed or motion captured. On a phone or in a
  browser at Low everyone has the lighter sculpted figure of earlier versions.
- Voices, music and effects are synthetic and have not been heard by the
  person who built them.
- Checkpoints inside a mission last until you leave it; between one sitting
  and the next only the missions you have finished are remembered. Each takes ten to fifteen minutes.
- Not yet in: chariots, archery for anyone but Odysseus, the other episodes
  of the war and of the voyage (the Lotus-eaters, Aeolus, the Laestrygonians,
  Circe, the cattle of the Sun, the hall of the Phaeacians).
- The missions have been played through by scripts, not by a person; their
  difficulty is a first guess.

## For developers

```
godot --headless --path . --import                              # once after cloning
godot --headless --path . -s res://tests/run_tests.gd           # 102 tests
godot --headless --path . --fixed-fps 60 -- --mission=horse --autoplay   # script plays itself; exit 0 on completion
godot --headless --path . --fixed-fps 60 -- --mission=gate --autoplay
godot --headless --path . --fixed-fps 60 -- --mission=cyclops --bot --god      # the voyage: the bot rows, climbs and uses
godot --headless --path . --fixed-fps 60 -- --mission=sirens --bot --god
godot --headless --path . --fixed-fps 60 -- --scene=arena --autoplay --bot   # scripted player through real input
godot --headless --path . --fixed-fps 60 -- --tour --autoplay   # menu, city, menu, mission
godot --headless --path . --fixed-fps 60 -- --mission=gate --bot --god              # whole mission, real walking and fighting
godot --headless --path . --fixed-fps 60 -- --mission=horse --bot --god --noalarm   # the same; the bot cannot sneak
godot --headless --path . --fixed-fps 60 -- --mission=gate --bot --god --mobile     # add --mobile for the touch tier, --phone as well for a phone-sized screen
godot --headless --path . --fixed-fps 60 -- --mission=gate --bot --god --verbose    # log each step of the mission script
godot --headless --path . --export-debug "Android" builds/the-odyssey.apk           # needs export templates and an Android SDK
```

`--bot` drives the player through the real input path: it walks the navigation
mesh to the objective, fights what it meets and holds Use. `--god` makes the
player invulnerable and `--noalarm` stops the watch from ending the mission.
`--autoplay` is the cheaper check: the script teleports and kills for itself,
which proves the story reaches its end but hides anything a walking player
would trip on. Three such bugs were found only by `--bot`.

Design record: `design/game-brief.md`. Where everything stands:
`src/world/troy_layout.gd`. Numbers: `assets/data/`. Screenshots:
`production/qa/evidence/vertical-slice/`.

# Evidence: two new missions, and a bow

From the owner's note (2026-11-29): add more missions.

Two episodes of the voyage home were added, chosen because they play
differently from the five there were:
- **The Cicones** (Odyssey 9.39-66) is a pitched battle ashore, the first
  on the voyage page.
- **The Bow** (Odyssey 21-22) is the ending of the Odyssey, in a hall built
  for it, with a new weapon.

Captured on the Linux engine (Forward+, desktop, Medium) through the
missions' own scripts (`--autoplay --stop=<checkpoint>`), with free cameras
(`--cams`) for the overviews.

| File | What it shows |
|---|---|
| `01-ismarus-dawn-the-cicones-on-the-hill.jpg` | Dawn at Ismarus (the new `dawn` light): the Cicones gathering on the hill as the watchman cries out |
| `02-ismarus-the-fleet-drawn-up-and-the-ship-afloat.jpg` | From the bay: Odysseus's ship afloat, five more drawn up on the strand, the plain and hills behind |
| `03-ismarus-the-line-against-the-cicones.jpg` | The second attack: Cicones with crescent shields and long hair against the Achaean line |
| `04-ismarus-morning-evening-and-the-launch.jpg` | Holding the line by day, the evening light as they get the better of us, and rowing out of the bay |
| `05-the-bow-at-rest-half-drawn-and-drawn.jpg` | The bow in first person: at rest, half drawn, drawn to the cheek with the arrow on the string |
| `06-ithaca-the-hall.jpg` | The hall of Odysseus: Penelope sets the contest, the suitors at their tables, the hearth, the red columns, the twelve axes in their row |
| `07-ithaca-the-axes-antinous-and-the-fight.jpg` | Down the line of the axes with the bow drawn; Antinous seen from the threshold; the suitors rushing the door |
| `08-ithaca-the-suitors-rise.jpg` | The fight from the far corner of the hall |
| `09-web-build.jpg` | Both missions in the web build in headless Chromium (Compatibility renderer, phone tier) |

## What was added

**The Cicones** (`src/missions/mission_ismarus.gd`, `assets/data/missions/ismarus.json`):
- **The story:** rouse six drunken men by the fires at dawn and form the
  line before the ships. Hold it through the morning against three bodies of
  Cicones, the later two with a captain. Fall back to the ship at evening and
  row out under their spears.
- **The light:** a new `dawn` preset of `Atmosphere`, then `day` and
  `evening` as the hours pass.
- **The land:** a low coast, the fleet drawn up stern to land, wine jars by
  the fires, sheep, and the sacked town smoking on its hill.
- **The Cicones:** Thracians, long-haired, with leather caps, crescent
  shields and patterned cloaks (`cicone`, roles `cicone_spearman`,
  `cicone_swordsman`, `cicone_captain`).

**The Bow** (`src/missions/mission_ithaca.gd`, `assets/data/missions/ithaca.json`, `src/world/hall.gd`):
- **The story:**
  - Penelope sets the contest, Leodes and Eurymachus fail, and Antinous mocks
    the beggar.
  - Take the bow from Eumaeus and string it; Zeus thunders.
  - Shoot through the twelve axes.
  - From the threshold, shoot Antinous. Eurymachus pleads, then rushes the
    door.
  - Fight with Telemachus, Eumaeus and Philoetius. Melanthius arms four
    suitors from the storeroom, and Athena's aegis breaks the rest.
  - Odysseus stops Eurycleia's cry of triumph.
- **The hall:** built in code with collision and a navigation mesh.
- **New people:** `odysseus_beggar`, `penelope`, `telemachus`, `eumaeus`,
  `philoetius`, `suitor`, `suitor_armed`, `antinous`, `eurymachus`,
  `leodes`, `eurycleia`.

**The bow** (`bow` in `weapons.json`):
- **Using it:** hold Strike to draw, let go to loose (a tap looses at half
  draw). Fourteen arrows; an empty quiver gives way to the next weapon.
- **Shown:** the bow in the left hand, the string drawn to the cheek.
- **Under the hood:** arrows are a kind of thrown-spear projectile.
- **Sounds:** `bow_draw`, `bow_loose`.

**Voices:** 131 s (the Cicones) and 294 s (the Bow) of new speech from the
same Kokoro voices as the rest (`make_voices.py`). New casting for Penelope,
Telemachus, Eumaeus, Antinous, Eurymachus, Leodes and the suitors, and the
pronunciation of their names and the places.

**On the title screen** the voyage page now reads: the Cicones, the Cyclops,
the Sirens, the Bow.

## What they cost on a phone

`--bench`, phone path (Mobile renderer, `--mobile --phone`), in each
mission's largest fight:

| Battle | Draw calls a frame | Triangles a frame |
|---|---|---|
| The Scaean Gate (the heaviest before) | 391 | 545,000 |
| The Cicones, the second attack | 286 | 246,000 |
| The Bow, the fight in the hall | 231 | 112,000 |

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 190 tests, 0 failed |
| New: `bow_test.gd` (4 tests) | Pass. An arrow drawn and loosed kills a man twelve metres off; a tap looses only once the string is half back; an empty quiver gives way to the sword; the bow is held in both hands with an arrow on the string |
| New: `hall_test.gd` (3 tests) | Pass. The twelve rings lie on one line from the archer's eye; an arrow aimed down it passes, two degrees off passes, four degrees off and over the top do not, and none passes from a metre off the line; the hall has its places and nothing stands between the stool and the last axe |
| New: `ismarus_land_test.gd` (2 tests) | Pass. The ship lies in deep water and the strand is just above the sea. The ways down from the hills, round both flanks and back to the ship are nowhere steeper than 27 degrees: this failed at first with a 28 degree step between the camp and the line, and passes since the camp and the line were levelled closer together |
| Changed: the role and weapon checks of `data_integrity_test.gd`, the blow sets of `combat_moves_test.gd` | The Cicones and the suitors are sides of their own; a bow is checked for its draw, arrows and quiver instead of blows |
| `--bot --god`: the Cicones, the Bow, gate, horse `--noalarm`, cyclops, sirens; gate `--mobile --phone` | All seven complete, no script errors. The Cicones: 39 kills in 348 s of game time. The Bow: 302 s, the axes passed at the first arrow, Antinous shot from the threshold |
| Web build in headless Chromium: the Cicones and the Bow | Both boot and play to their first objectives; no page errors |

On the way:
- **The flanks:** the first coast of Ismarus was too high. The flanks the
  Cicones came round were levelled into pits among steep hills, and the bot
  waited for an attack that could not reach it. The coast is now a low plain,
  and the test above walks its ways.
- **Behind the tables:** in the hall a suitor seated between his table and
  the wall had no room to get out (0.88 m), and the fight never ended. The
  tables stand further out now. When one suitor is left, he is marked.
- **The bot** now uses something within reach while it may not move, and
  shoots at a marked target with a bow in hand.

## Not verified

- **By a person:** neither mission has been played by one, so their
  difficulty is a first guess. The shot through the axes allows 2.5 degrees
  of aim (3.5 on a touch screen), and at Warrior the suitors die fast.
- **Hearing:** the new voices and the two bow sounds have not been listened
  to. They come from the same pipeline as the rest.
- **On a real phone:** the frame rate (phone path measured on this machine).
- **Motion:** the arrow's flight down the line of the axes was checked in
  code and by the bot, not on screen. The scripted run skips it.

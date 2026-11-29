# Evidence: more polygons and more detail on the characters

From the owner's note (2026-11-29): more polygons, more graphics on the
characters. An earlier note asked that the game not get heavier on a phone.

Captured on the Linux engine (Forward+, desktop at the default Medium) in the
figure line-up (`--scene=figures`) with free cameras (`--cams`). Before and
after are the same view of the code before and after this change.

| File | What it shows |
|---|---|
| `01-line-up-before-after.jpg` | The Achaean heroes in a row: long hair now falls below the helmet rims |
| `02-diomedes-three-quarter-before-after.jpg` | Diomedes from his sword side: the locks, the rounder arms and corslet |
| `03-corslet-rivets-and-locks-close-before-after.jpg` | Closer, Hector and Diomedes: rivets along the corslet's edging band, locks on the neck |
| `04-locks-of-hair-from-behind-before-after.jpg` | Two heroes from behind: sixteen locks falling below the helmet and the felt cap |
| `05-hector-before-after.jpg` | Hector from his spear side |
| `06-townsman-arms-before-after.jpg` | A townsman's bare arms: the deltoid, the biceps, a forearm narrowing to the wrist |
| `07-townsman-legs-before-after.jpg` | His legs: the calf swelling behind the shin, the narrow ankle |
| `08-phone-path-before-after.jpg` | The same line-up on the phone path (Mobile renderer, `--mobile --phone`): locks and rivets there too, the named heroes sculpted finer than the ranks |
| `09-web-build.jpg` | The web build in headless Chromium (Compatibility renderer, phone tier): the street on the way to the Scaean Gate, and inside the horse by lamplight, Menelaus close on the right |

## What changed

`Sculpt.body` rounds lathes, lofts and the clothes' grids on top of
`Sculpt.detail`; the face's grid ignores it. It is 1.0 for the world, and is
set while a figure, or a weapon or shield, is sculpted:

| Machine, Graphics | Crowd (`Sculpt.crowd`) | Named characters and the hero's arms (`Sculpt.hero`) |
|---|---|---|
| Desk, Low / Medium / High | 1.0 / 1.7 / 2.2 | the same |
| Phone or browser, Low / Medium / High | 1.0 | 1.0 / 1.5 / 1.7 |

- **The limbs follow the muscles.** The upper arm has nine rings (was seven):
  the deltoid, biceps in front and triceps behind. The forearm is full below
  the elbow and narrows to the wrist (eight, was six). The thigh's long
  muscles swell front and back (nine, was six), and the calf swells behind
  the shin (nine, was six).
- **Locks of hair.** Long hair falls in sixteen tapering, twisting locks at
  the back and sides, below the helmet's rim where one is worn.
- **Rivets.** Eighteen on each of the bronze corslet's two edging bands.
- **Where the trimmings go.** The locks and rivets are left off only on a
  phone at Low (`Sculpt.trimmings`). They use the materials already drawn,
  so they add no draw call.
- **Named characters** carry `"named": true` in `assets/data/characters.json`
  (Odysseus, Menelaus, Diomedes, Patroclus, Hector, Deiphobus, Paris,
  Andromache, Priam, Polyphemus). A part's cache key now includes the
  fineness it was sculpted at.

Triangles of one figure at its nearest level of detail (head, trunk, skirt,
arms and legs; hands aside), from `figure_detail_test.gd`:

| Figure | Before, desk | Now, desk Medium | Before, phone Medium | Now, phone Medium |
|---|---|---|---|---|
| Achaean soldier | 17,200 | 31,600 | 13,600 | 15,600 |
| Hector (as one of the ranks) | 18,600 | 36,100 | 14,800 | 17,400 |
| Andromache | 14,800 | 27,000 | 11,800 | 13,800 |

Further away the generated levels of detail thin all of it.

## What it costs

`--bench` on the gate battle, the same build before and after, one run each
in this session:

| Measure | Before | Now |
|---|---|---|
| Phone path (Mobile renderer, `--mobile --phone`): draw calls a frame | 383 | 396 |
| Phone path: triangles a frame | 533,000 | 545,000 (+2 %) |
| Desk (Forward+, Medium): draw calls a frame | 1,530 | 1,501 |
| Desk: triangles a frame | 1,670,000 | 1,684,000 (+1 %) |

- **Draw calls:** nothing new is drawn with a material of its own. Over four
  runs of the new build the phone's count wandered between 390 and 404 with
  where the fight stood when it was measured (the build before measured 383
  here and 391 in the last round).
- **Triangles:** a frame gains little, because the levels of detail thin
  distant figures, and most of the gain is in the nearest ones.
- **A first try** let `Sculpt.body` round every lathe and loft in the game on
  a desk, the world's pots, birds and the ship's fittings too: 1,557 draw
  calls and 1,753,000 triangles. Now it is set only while a figure or its gear
  is sculpted.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 181 tests, 0 failed |
| New: `figure_detail_test.gd` (5 tests) | Pass. Every part finer on a desk than on a phone, and the whole figure at least half as many triangles again; a phone's soldier within 19,000 triangles; the Graphics option sets the crowd's fineness on a desk only, the named characters' everywhere, and leaves the world's alone; locks and rivets everywhere but a phone at Low; Hector sculpted at the hero's fineness and a Trojan of the ranks at the crowd's |
| `--bot --god`: gate, horse `--noalarm`, cyclops, sirens; gate `--mobile --phone` | All five complete, no script errors |
| Sculpting a mission's cast (`Figures: ... ms` from the bots, headless, before / now) | Gate 7.1 / 7.4 s, horse 8.5 / 7.9 s, cyclops 4.1 / 4.2 s, sirens 3.6 / 4.1 s, gate on a phone 5.4 / 5.1 s: no more than the runs vary |
| Web build in headless Chromium: the Scaean Gate mission and the night of the horse | Boots and plays; no page errors |

## Not verified

- How it looks on a phone screen (desktop captures of the phone path only).
- The locks in motion: they are part of the head and turn with it, they do
  not swing.

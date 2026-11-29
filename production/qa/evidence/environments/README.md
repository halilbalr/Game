# Evidence: better surroundings and details

From the owner's note (2026-11-29): make the environments and the details
better.

Captured on the Linux engine (Forward+, desktop quality) with free cameras
(`--cams`) in the missions. Before and after are the same view of the code
before and after this change.

| File | What it shows |
|---|---|
| `01-battle-plain-before-after.jpg` | The battle before the Scaean Gate: red poppies and white asphodel in patches, spears standing in the earth on the right |
| `02-plain-by-the-oak-before-after.jpg` | The plain at the oak, up close: spent spears and arrows in the ground, flowers painted into the grass, meadow clumps toward the walls |
| `03-night-lamplit-windows-before-after.jpg` | The night of the horse at the Scaean Gate: lamps burning in some of the windows |
| `04-street-before-after.jpg` | A street of the lower town: paving worn and stained, and a vine up a house front |
| `05-citadel-court-paving-before-after.jpg` | The court before the palace: stones of different warmth, worn and stained, moss along some joints |
| `06-vines-and-pots-at-the-houses.jpg` | Vines climbing house fronts, a pot of green by a door, moss in the stone footings |
| `07-cave-straw-fleeces-bones-stalactites.jpg` | Inside the Cyclops's cave by firelight: the straw of the folds, the bed of fleeces, cheeses on the racks, bones by the hearth, and stone hanging from the roof |
| `08-web-build-night-and-plain.jpg` | The web build in headless Chromium (Compatibility renderer, phone tier): lamplit windows at night, and the battle plain |

## What changed

**The plain.**
- **Meadows:** 120 patches of grass and flowers, two in three on the plain
  the Scaean Gate looks out on.
- **The ground shader:** bleached straw on the rises, bare earth in patches,
  wildflowers in the greenest grass.
- **Before the gate:** 260 broken spears and arrow clusters stand in the
  earth.

**The town.**
- **Paving and footings:** worn, stained and mossy.
- **Greenery:** pots of green by two doors in five, vines up two fronts in
  five.
- **Night:** lamps in four windows in ten. The window's own material glows,
  so it adds no draw call.

**The Cyclops's cave.** Straw, fleeces, pails of whey, bones and stalactites,
built into the cave's own surfaces.

## What it costs on a phone

`--bench` on the gate battle, phone path (Mobile renderer, `--mobile --phone`):

| Measure | Before | First try | Now |
|---|---|---|---|
| Draw calls a frame | 379 | 427 | 391 (+3 %) |
| Triangles a frame | 524,000 | 572,000 | 538,000 (+3 %) |

The first try drew the new things as far off on a phone as on a desk, and
it cost 13 %. Now, on a phone or in a browser, the meadows are half as many,
and they, the spent arms, the pots and the vines are drawn only within 32 m.
The flowers painted into the ground carry the meadows beyond that. On a desk
the views gained 6 to 10 draw calls out of 290 to 1,540.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 176 tests, 0 failed |
| New: `troy_dressing_test.gd` (4 tests) | Pass. Meadows and spent arms lie before the gate and never inside the walls; a phone gets about a third of the meadows; pots and vines at the houses, none in a doorway; lamps lit at night and not by day |
| New: a share of the town's windows lit (`troy_builder_test.gd`) | Pass: about four in ten |
| `--bot --god`: gate, horse `--noalarm`, cyclops, sirens; gate `--mobile --phone` | All five complete, no script errors |
| Web build in headless Chromium: the night of the horse, the gate battle | Boots and plays; the window glow compiles and shows; no page errors |

On the way: a test that read the scattered things back from their
MultiMeshes saw every one at the world's origin. Headless, a MultiMesh keeps
no transforms. The placements are now functions (`meadow_spots`,
`spent_arms`, `house_spots`) that the tests read directly.

## Not verified

- How it looks on a phone screen (desktop captures only).
- The window flicker in motion (judged from stills).

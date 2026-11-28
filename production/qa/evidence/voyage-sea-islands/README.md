# Evidence: the deck, the ship, the sea and the islands

From the owner's notes (2026-11-28): the floor (deck) seemed to roll along
when the ship sailed forward; improve the ship generally, the sea, and
design the islands better.

Captured on the Linux engine (Forward+, software Vulkan) at 960 x 540.
Shots of the ship under way use the bot at the helm (`--bot`, fixed 10 fps)
and cameras placed in the ship's own frame (`--cams=@x,y,z,yaw,pitch`).

| Shot | What it shows |
|---|---|
| `01-before-deck-and-sail.jpg` | Before: deck planks laid across the ship, patterned in the world |
| `02-deck-planks-fore-and-aft.jpg` | The deck now laid fore and aft and patterned in the hull's own space, so it sails with her |
| `03-wake-behind-and-beside.jpg` | Her wake: churned water along her sides and behind the stern, and the two broken arms of the V |
| `04-before-wake-tuned-dark-patches.jpg` | A first wake, too broad and even; and dark flat patches where the far sea showed through the troughs (fixed) |
| `05-islands-before.jpg` | Before: low, smooth domes; whitecaps in a regular lattice; Scylla's rock one smooth wall |
| `06-islands-after.jpg` | After: the Cyclopes' island a ridged mountain with headlands, coves and rocks standing in the sea; Scylla's crags |
| `07-scylla-ribbed-cliff.jpg` | Scylla's cliff ribbed with buttresses and gullies from the sea to its jagged top |
| `08-cyclops-island-shore-and-mountain.jpg` | Ashore below the cave, and the island from the sea: beaches in the coves, turquoise shallows, pines and cypresses |

## What was wrong, and the fix

- **The rolling deck.** The hull was built of the same materials as the
  buildings of Troy. Those lay their pattern in world space, so the planks
  stood still in the world while the ship moved under them, and the deck
  seemed to roll along. The ship now uses the object-space variant of every
  material (`Mats.all_local`), with a deck of its own, laid fore and aft.
  `test_the_deck_grain_moves_with_the_ship` failed on the old code and
  passes now.
- **The sea.** Four waves of fixed lengths made a pattern that repeats, so
  the foam on the crests fell into a lattice. There are now six waves with
  no common period, and whitecaps come in drifting gust patches instead of
  on every crest. `test_the_drawn_waves_are_the_waves_the_ship_rides` keeps
  the shader's waves and the ones the ship floats on the same.
- **The ship.** A wake (along her sides, a churned lane astern, the V's two
  arms), growing with her speed. The sail breathes in the wind and is white
  linen, as Homer has it.
- **The islands.** Ridged mountains with gullies instead of domes, coasts cut
  into headlands and coves, cliffs whose foot zigzags into buttresses and
  gullies, rocks standing out of the sea, and cypress and pine among the
  oak, olive and fig. The path from the beach to the Cyclops's cave is kept
  as before.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 111 tests, 0 failed |
| `--bot --god`: cyclops, sirens; also `--mobile --phone` | All four: MISSION COMPLETE, no script errors (the climb to the cave included) |

## Not verified

Frame rate on a real phone with the denser island ground, and the sea and
ship seen in motion rather than in stills.

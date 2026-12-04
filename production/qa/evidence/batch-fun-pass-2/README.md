# Evidence: the rest of the fun pass (items 4 and 6 to 12)

The owner's request (2026-12-04): "build the rest of the points, 4 and 6 to 12"
from the mission review. Items 1, 2, 3 and 5 are in `../batch-fun-pass/`.

## What changed

| Item | Mission | Change |
|---|---|---|
| 4 | Ithaca | The quiver is real: misses cost arrows, shown under the objective. Telemachus gathers six arrows once (`REFETCH`); an empty quiver after that fails the trial. What is left goes to the threshold, never fewer than 3 (`THRESHOLD_MIN`). |
| 6 | Wooden Horse | A house 22 to 55 m from the Scaean Gate can be set alight (hold Use at its door). The watchmen awake leave the gate and pace about the fire, and the gate counts as clear with them alive. The bar comes up in three heaves. |
| 7 | Gate | Paris is no longer invulnerable in the fight. Below 35% health (`PARIS_WOUNDED`) he is wounded out: he goes back through the gate and is removed. |
| 8 | Gate | After Patroclus falls, Hector strips the armour of Achilles (hold Use at the body, 2.4 s), then holds the body against four Achaeans (Iliad 16.828 to 17.122). |
| 9 | Ithaca | The footbath (Odyssey 19): Eurycleia knows the scar, and must be silenced within 4 s (`SCAR_WINDOW`), or the beggar is known and the mission fails. |
| 10 | Rhesus | Diomedes takes a sleeper on the far side of the fire every 8 s (`DIO_EVERY`), silently, never Rhesus, until the camp wakes. The horses stay two: Rhesus's team is a pair (Iliad 10.436 to 437). |
| 11 | All but roam | Optional feats, named in each mission's data (`"feats"`), shown on the end card as "FEATS n of m" with each one done or missed. |
| 12 | Horse, Ithaca | `Mission.rhythm()`: a beat of effort on the hero's breath. Press Use within 0.7 s; too soon or too late, the beat comes again. Used for the bar (3 heaves) and for bending the bow (3 beats). The bot presses on the cue. |

New voice lines (Kokoro, same pipeline): Ithaca `footbath`, `scar`, `odysseus_hush`, `eurycleia_hush` (Eurycleia has a new cast voice); Horse `gate_drawn`; Gate `strip`, `menelaus_comes`. The lip tracks of the existing lines are unchanged (checked key by key).

## Runs

Raw lines: `run-outcomes.txt`.

| Check | Result |
|---|---|
| Full suite, `tests/run_tests.gd` | 249 tests, 4275 checks, 0 failed (includes the new `tests/unit/world/feats_test.gd`) |
| Ithaca, `--bot --god` | Complete, 354 s. The footbath, the scar and the hush were spoken; the bot silenced her in time; the bow was bent in beats. Feats 2 of 2. 0 script errors |
| Horse, `--bot --god --noalarm` | Complete, 401 s. The bar came up in heaves. The bot killed the watch, so `spare_watch` was lost and `gate_clear` was spoken, not `gate_drawn`. Feats 0 of 2. 0 script errors |
| Gate, first run | **Stalled** in the second wave: wounded Paris, invulnerable and still an enemy, drew four Achaeans through the gate after him. Fixed in `bcffafb` (he becomes a civilian and is removed at the gate) |
| Gate, after the fix | Complete, 377 s. Paris wounded at 215 s; Apollo struck at 277 s and 289 s; the armour stripped at 342 s; the four at the body killed by 359 s. Feats 1 of 2. 0 script errors |
| Rhesus, `--bot --god` | Complete, 159 s. The bot woke the camp at 58 s; no take by Diomedes is in the log. 0 script errors |
| Ismarus, `--bot --god` | Complete, 286 s. A man was lost, so `all_home` was missed. 0 script errors |
| Screenshot `ithaca-footbath_0.png` | The footbath narration on screen in the hall. Eurycleia is not in the frame: the shot is taken at the mark, before the dialogue camera turns to her |

## Not verified

- **The fire decoy, played.** The bot goes for the watch, not the house, so the path where the watch is drawn off was never played. The code path for it (the patrol to the fire, `_gate_clear`) has no test.
- **Diomedes taking sleepers.** The bot cannot sneak, so the camp woke before Diomedes took anyone.
- **The empty-quiver failure and the scar failure.** The bot hit the axes with its first arrow and silenced Eurycleia in time, so neither failure was reached.
- **The feats on the end card, seen.** The feats are in the log of every run; the card itself was not screenshotted.
- **The rhythm, by a person.** The beat timing (0.9 s rest, 0.7 s window) is a first guess. The bot answers the cue exactly; a person may find it too tight or too loose.
- **Nobody has played any of this.**

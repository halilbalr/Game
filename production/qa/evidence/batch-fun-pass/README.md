# Evidence: fun and quality pass on the existing missions

From the owner's review request (Swedish, "go through all missions and find
what makes them more fun and better"). A prioritised list was proposed; the
owner answered "Ja". That answer was read as approval of items 1, 2, 3 and 5
of the list. Items 4 and 6 to 12 were not built.

## What changed

| Commit | Mission | Change |
|---|---|---|
| `51af75b` | The Sirens | The song drags the ship toward the rocks once the hero is held long enough. Hitting the shore while listening ends the mission (`rocks_title` / `rocks_text`). |
| `af1c131` | The Cyclops | The stake is turned by six side-to-side strokes of the stick (`TWIST_TURNS`). The ram walk can be dodged by moving the stick sideways; a grope that finds the hero stalls him (`RAM_*`). |
| `8804273`, `5101ee0` | The Gate | Apollo strikes Patroclus back from the wall three times, each a real attempt (`APOLLO_PUSHES`). |
| `f07ad67` | The Gate | Each strike also comes when Patroclus has lost 70%, 50% and 35% of his health (`APOLLO_HEALTH`), so the strikes follow the fight even where it is not at the wall. |
| `5ec13d5` | The Gate | Each strike is at least `APOLLO_GAP` (12 s) after the last, because the health triggers can fire straight after a strike. |
| `b23816e` | Ismarus | The objective shows how many of the men are still standing, "N of 10 men standing", and "N of 10 men aboard" on the row out. |

Unit tests: `tests/unit/world/sirens_pull_test.gd` (4 tests),
`tests/unit/world/cyclops_escape_test.gd` (4 tests), and the existing
`tests/unit/world/ismarus_land_test.gd` (2 tests, passes).

## Runs

Raw outcome and strike lines: `run-outcomes.txt` in this folder.

| Check | Result |
|---|---|
| Sirens, `--bot`, no god, after the pull was raised to 1.4 | `MISSION FAILED (THE SIRENS' SHORE)` at 218 s, 0 script errors. An earlier run at pull 0.9 did not wreck the ship. |
| Cyclops, `--bot --god` | `MISSION COMPLETE` at 547 s, 0 kills, 0 script errors |
| Gate, first version of the three strikes (`8804273`) | Three strikes at the same timestamp: the bug that `5101ee0` fixed |
| Gate, `5101ee0`, `--bot --god` | `MISSION COMPLETE`, but no strike at all: Patroclus died before he reached the wall (see Defects) |
| Gate, `f07ad67`, `--bot --god` | `MISSION COMPLETE` at 348 s. Strikes at 293 s, 294 s and 296 s: the three triggers fired together because he was already below every mark. 0 script errors |
| Gate, `5ec13d5`, `--bot --god` | `MISSION COMPLETE` at 342 s. Strikes at 301 s and 313 s, 12 s apart. Patroclus died at 314 s, so the third strike was not reached. 0 script errors |
| Ismarus, `--bot --god --stop=line --shot`, screenshot | `ismarus-line_0.png`: the objective "Form the line before the ships" with "10 of 10 men standing" under it, read back and seen |

## Defects found on the way

1. **Apollo's strikes came in a cluster (`8804273`).** The first until returned
   at once when Patroclus was already below a health mark, and the walk back
   ended at once when he was already more than 46 m from the wall. Fixed by
   `5101ee0` (distance-only waits, game-time clocks) and `5ec13d5` (fixed
   12 s gap).
2. **Patroclus could die before the first strike (`5101ee0`).** The health
   trigger that would have struck him was removed in that commit, and the bot
   run that followed had no strikes. `f07ad67` put the health triggers back.
3. **The third strike is not verified.** The loop stops if Patroclus dies. In the
   last run the bot killed him one second after the second strike, so there was
   no third. This is the correct behaviour for the code, but the run does not
   show three strikes.

## Not verified

- **Three strikes in one run.** Only two were seen, and only in the run with
  the 12 s gap. The third needs a run where the bot does not finish Patroclus
  before the third strike, or a run that is stopped at the strike.
- **The Ismarus outcome in a bot run.** Only the screenshot run to the `line`
  mark was done. The full run to the end, with losses shown on the row and the
  "names" card, has not been played.
- **Ismarus "names" line.** `ismarus.json` still says "by his name", which may
  not match the subtext wording. Changing it would need a voice re-render.
- **Ismarus losses have no fail state yet.** A man lost is counted and shown;
  losing too many does not end the mission.
- **Sirens look-away path.** The bot does not look away, so the path where the
  hero resists the song by looking away was not played.
- **Cyclops ram dodge.** The bot does not move sideways in the ram walk, so the
  dodge path was not played live. Only the stall path was.
- **Cyclops eye twist on screen.** The "Turn it: n of 6" subtext was not
  screenshotted.
- **A person playing.** Nobody has played any of these changes. How the song
  pulls, how the twist feels, and how strong Apollo's strikes are are first
  guesses.

## Not built (from the same list)

4 (Ithaca arrows), 6 (horse fire), 7 (Paris invulnerable in the gate), 8 (armour),
9 (Eurykleia's recognition), 10 (Diomedes and Rhesus followers), 11 (optional
goals), 12 (scene pacing).

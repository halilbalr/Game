# Evidence: three missions from the roadmap

From the owner's request (2026-12-03): create more missions. Built the three
the design brief lists as next on the roadmap, all from the *Iliad*:

1. **The Duel of Paris and Menelaus** (Iliad 3): under the truce, Menelaus
   fights Paris before the Scaean Gate while both hosts sit to watch.
2. **Diomedes' Day** (Iliad 5): Athena's gift, Pandarus's arrows, Aeneas over
   the body, and the day ends at the Achaean lines.
3. **The Night Raid on Rhesus** (Iliad 10): Odysseus and Diomedes through the
   dark to the Thracian camp; the sleepers, the alarm, and the white horses led home.

**Voices.** Every spoken line of the three missions is rendered with Kokoro v1.0
(`tools/audio/make_voices.py`), in the same pipeline as the earlier missions.
The first render left the new missions silent, because no recordings existed;
the fix is described under "Defects found" below. The recordings were measured
(sample rate, level, clipping, lip track for every line) but no person has
listened to them.

| File | What it shows |
|---|---|
| `01-duel-under-the-truce.png` | Before the duel. Objective "Face Paris on the open plain", Paris standing before the Scaean Gate |
| `02-duel-the-fight.png` | The fight. Paris's boss bar at the top, objective "Fight Paris", Paris's line "Menelaus, you are right to be angry" |
| `03-diomedes-the-line.png` | The Trojan line on the plain. Pandarus speaking, the "Athena's gift" toast |
| `04-diomedes-aeneas.png` | Aeneas standing over Pandarus's body (boss bar), objective "Take on Aeneas" |
| `05-rhesus-the-sleeping-camp.png` | The Thracian camp asleep, the picket line of white horses at right, objective 18 m away |
| `06-rhesus-horses-at-the-picket-line.png` | Close shot of a team horse at the picket line. The shape reads as a horse (neck, head, tail, four legs). The forms are stylised: lathed tubes built in code, not a modelled mesh |
| `07-rhesus-leading-the-horses-home.png` | Leading the horses home. Objective "Lead the horses back to our lines", home 42 m away |

Screenshots were taken with `--autoplay --stop=<mark>` (marks `challenge`,
`duel`, `battle`, `aeneas`, `camp`, `horses`, `home`). Shot 06 used `--cams`
for a camera 7 m south of the pair. The screenshots were taken before the
`_valid` fix below, which changes no rendering.

## What changed

- `src/missions/mission_duel.gd`, `mission_diomedes.gd`, `mission_rhesus.gd`: the three missions.
- `src/world/team_horse.gd`: the picket-line horses, built in code.
- `src/actors/soldier.gd`:
  - a `civilian` spawn option: the man sits, cannot be struck, and is not an enemy;
  - `vanish()`: a man taken into the mist is gone, with no death and no kill;
  - `_valid` is untyped, so a freed target no longer logs a script error (see below).
- `assets/data/missions/duel.json`, `diomedes.json`, `rhesus.json`: text, objectives, lines, moods.
- `assets/data/characters.json`: roles `aeneas`, `pandarus`, `rhesus`.
- `src/core/game.gd`, `src/ui/main_menu.gd`: the missions are registered and listed under Troy.
- `tests/integration/vanish_civilian_test.gd` (new, 2 tests); `tests/unit/data/data_integrity_test.gd` (the three missions added to its lists).
- `design/game-brief.md`, `GAME.md`: the three missions described; the scope and modes tables updated.

## Runs

| Check | Result |
|---|---|
| Parse check, `src/` and `tests/` | No script errors (only the usual exit-time leak messages from headless runs) |
| Full suite, `tests/run_tests.gd`, final state | 238 tests, 4218 checks, 0 failed |
| `data_integrity` | 12 tests, 837 checks, 0 failed |
| `vanish_civilian` | 2 tests, 9 checks, 0 failed |
| The Duel, `--bot --god`, three runs after the last change | One ended with Paris slain (48 s game time, 1 kill). Two ended with Paris taken (77 s, 0 kills). No script errors |
| Diomedes' Day, `--bot --god` | Complete, 113 s game time, 7 kills, 0 script errors |
| The Night Raid on Rhesus, `--bot --god` | Complete, 152 s game time, 13 kills, 0 script errors |
| Seven existing missions, `--bot --god` (horse with `--noalarm`; gate also on a phone) | All complete, 0 script errors: Ismarus 385 s (32 kills), Ithaca 302 s, Gate 361 s, Horse 622 s, Cyclops 538 s, Sirens 510 s, Gate on a phone 346 s |

## Defects found on the way, and fixed

1. **The hero killed Paris during the speeches** (the duel). The first bot run
   let the hero walk up and strike while the herald's lines were still being
   spoken. Fixed by locking movement and combat until the duel begins. No
   regression test was written for this; the evidence is that failed run and
   the passing runs after it.

2. **The slain ending said he was carried off.** When a blow killed Paris
   before he was spent, the mission ended with "PARIS IS CARRIED OFF" and the
   text about Aphrodite. Added `slain_title` and `slain_text` ("PARIS IS SLAIN")
   and used them in both death endings. The brief notes that the poem does not
   give this outcome. Verified by the bot run that took this ending: it
   completed with no errors. The card itself was not screenshotted.

3. **207 script errors in one Ismarus run.** The log showed
   `Invalid type ... previously freed` from `Soldier._valid`. The battlefield
   frees the oldest corpses past the corpse limit (70), and a living soldier can
   still hold one as his target; passing that freed node to the typed
   `_valid(Node3D)` raised the error. Six repeat Ismarus runs (three on this
   branch, three on the previous commit `d6d6aa5`) showed zero errors, so the
   error is intermittent. The fix makes `_valid` untyped and checks
   `is_instance_valid` first. Behaviour is unchanged (the call already returned
   false). Verified by the full suite and the regression runs, which show zero
   errors. A bot run cannot force this case, so there is no regression test for it.

## Voice fix

The three new missions had no voice recordings, so their lines were silent
while the mouths moved for the text's length. Two Trojans, Pandarus and
Aeneas, had no cast and would have been read by the narrator. The duel's
slain ending read the carried-off narration. All three are fixed in commit
`f86cd16`: the recordings are rendered with Kokoro, Pandarus and Aeneas have
their own voices, the slain ending plays `text_slain_text`, and three Greek
names have lexicon entries.

| Check | Result |
|---|---|
| Full suite, `tests/run_tests.gd`, with the voices | 238 tests, 4218 checks, 0 failed, exit 0 |
| `lip_sync` | 4 tests, 11 checks, 0 failed |
| The Duel, `--bot --god`, three runs | Each complete: 85 s (0 kills), 58 s (1 kill), 85 s (0 kills). No script errors, no voice errors |
| Diomedes' Day, `--bot --god` | Complete, 146 s, 9 kills, no script errors |
| The Night Raid on Rhesus, `--bot --god` | Complete, 140 s, 12 kills, no script errors |

The log does not name the Duel's ending. The 58 s run with one kill probably
took the slain ending (the earlier slain run was 48 s with one kill), but that
is an inference from the numbers. The slain line was not heard or screenshotted.

## Not verified

- **By a person.** Nobody has played these three. How they feel, how often
  Pandarus hits, how tough Aeneas is, and how fast the horses follow are all
  first guesses in the data files.
- **Voices, by ear.** The recordings are generated and measured, not listened
  to. The Greek names (Aeneas, Rhesus, Tydeus, Pandarus) are spoken from IPA
  strings that were checked against the model's vocabulary, not against a
  recording of a Greek speaker.
- **The quiet branch of the raid.** The bot does not take men silently, so only
  the alarm branch was played through. Autoplay covers the quiet branch's script,
  not its play.
- **Pandarus's hit rate.** In an earlier run without `--god`, three arrows did no
  damage to the hero; an autoplay run showed one hit of 11. This round's runs used
  `--god`, so the hit rate was not measured.
- **The horses.** They are built from primitives. The close shot reads as a
  horse, but a modelled mesh would look different.

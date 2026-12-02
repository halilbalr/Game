# Evidence: the day of glory, and men who come back to a fight

From the owner's request (2026-12-02): make the fights and the play more fun
and better, without stopping to ask. Done as two changes:

1. **The aristeia.** A prowess meter that fills as the hero fights; full, it
   starts a short day of glory (Homer's word for it, Iliad 5, 11 and 16):
   harder and faster blows with no stamina cost, the men against him falter,
   the men beside him take heart.
2. **Men come back.** A battle no longer stalls with routed men idling far
   off. Found by measurement: in the arena, two runs in six ran to the time
   cap with two men standing idle 98 m and 121 m away.

| File | What it shows |
|---|---|
| `01-arena-aristeia-hud.jpg` | The debug arena, the hero started in an aristeia (`--aristeia`). The meter under the stamina bar, the word ARISTEIA beside it |
| `02-the-meter-close.jpg` | The same, close: stamina (pale), the prowess meter (gold, draining) and its label |
| `03-browser-build-hall.jpg` | The web build in headless Chromium, the hall on Ithaca, Eumaeus speaking. No page errors |

## What changed

- `src/combat/prowess.gd`: the rules, pure functions. Gains by feat, a wound
  costs the meter (or time, inside an aristeia), idle fade, the blow and
  stamina multipliers. Numbers in `assets/data/tuning.json` under `prowess`.
- `src/actors/player.gd`: the meter, its gains (parry, riposte, guard broken,
  third blow, critical, finisher, kill), the start (a war cry, nearby enemies
  shaken, the men beside him rallied twice a second while it lasts), and the
  blow multipliers.
- `src/actors/soldier.gd`: `shaken`, `rally`, and `_rejoin_fight`: a man who
  has fought, steadied and is out of reach walks to his nearest enemy, the goal
  re-chosen as the fight moves, and fights when he is in reach. Watchmen and
  men a mission sends somewhere are not touched.
- `src/ui/hud.gd`: the meter under the stamina bar, written out (ARISTEIA) as
  well as shown in colour, on a dark backing so the word reads on any ground.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 236 tests, 4065 checks, 0 failed (was 214 before this round) |
| New `tests/unit/combat/prowess_test.gd` (14) | Pass. Gains and their cap, a wound's cost, the drain and end of an aristeia, gains ignored in it, a deep wound ending it, the idle fade, the multipliers, the shipped tuning |
| New `tests/integration/aristeia_test.gd` (5) | Pass. A full meter starts the aristeia; the Trojan near him falters and his man near him takes heart; a man far off is not moved; a deep wound ends it; no stamina cost in it; a story-named man keeps his nerve |
| New `tests/integration/fight_rejoin_test.gd` (3) | Pass. Men who fought and steadied walk back; a man who never fought stays put; and a man walking back follows the hero when the hero moves away |
| Watched failing first | The prowess tests fail to load before `prowess.gd` exists. The follow test fails on the first version of the rejoin rule: he stops at his old goal (z -18) while the hero is 200 m away. It passes after the fix (z < -40) |
| Arena, 16 Trojans against 4 allies and the hero, bot with invulnerable hero, 240 s cap | Before the rejoin rule: 2 of 6 runs stalled to the cap (two men idle at 98 m and 121 m). With the first version of the rule: 0 of 8 (longest 93.5 s). With the final version: 0 of 6 (longest 106 s). Aristeias began 1 or 2 times in every run |
| The seven missions, `--bot --god` (`--noalarm` for the horse) and gate `--mobile --phone` | All seven complete, no script errors: Cicones 50.6 s, Bow 26.6 s, gate 51.7 s, horse 77.0 s, cyclops 53.7 s, sirens 39.9 s, gate on a phone 32.2 s |
| Gate on a phone, three more runs | Complete each time (36.1 s, 36.3 s, 40.4 s). |
| Frame cost, phone path (`hbench`, gate battle, three runs each) | Before this round: 2.59 / 2.47 / 2.70 ms a frame, the soldiers' share 1.15 / 1.09 / 1.16 ms. After: 2.50 / 2.54 / 2.56 ms, soldiers 1.11 / 1.11 / 1.13 ms. Within noise |
| Web build in headless Chromium | Boots and plays to Eumaeus's first line; no page errors |

## A bug found on the way, and fixed

The first version of `_rejoin_fight` set a goal once and never updated it.
The gate on a phone then stalled: two men had walked to the place where the
hero had stood, and the hero had moved out of their reach. They stood idle.
The bot run caught it. The fix re-chooses the goal as the fight moves and
drops it when the man is in reach; `fight_rejoin_test` pins it.

## Not verified

- **By a person:** how the aristeia feels to play: how often it comes, how
  strong the payoff is, whether the men falling back are too easy. The bot
  fights are not a player's, and the numbers in `tuning.json` are a first guess.
- **The stall fix in long play:** measured in the arena and the seven missions,
  not across a whole playthrough.
- **Localisation:** the HUD's strings (ARISTEIA, the feat toasts) are written
  in English in the code, as the other feat and objective strings already are.
  The project has no localisation layer yet; that is a gap for every screen,
  not only this one.
- **Motion:** the meter has no animation apart from its own fill, so there is
  nothing to skip or reduce; the war cry is a sound, not a motion.

# Evidence: faces, hands, animation

From the owner (2026-11-26, in Swedish): fix the characters' faces and their
hands, and better animations.

| Shot | What it shows |
|---|---|
| `01-face-before-after.jpg` | Before: an egg-shaped mannequin head, a flat wedge of a nose, a thin line of a mouth, beady eyes under heavy lids. After: cheekbones, a squarer jaw and chin, a rounded nose with nostril wings, fuller lips, open eyes with lashes and a lid crease, laugh lines, matte hair falling in locks (here speaking: the mouth open) |
| `02-face-woman-before-after.jpg` | The same for a woman's face |
| `03-beard-before-after.jpg` | Before: a flat black slab cut straight across the cheeks, hiding the mouth. After: a beard that follows the cheek up into the sideburns, curls and hangs at the chin, shows grey and brown in black hair, and leaves the lips bare |
| `04-hand-before-after.jpg` | Before: a ball with a thumb. After: palm and back of the hand, four jointed fingers wrapped round the grip with knuckles and nails, and a thumb over the first finger |
| `05-first-person-hands.jpg` | The same hands in the hero's own view: on the tiller, round the bowl, round the sword, kneading wax |
| `06-talking-bearded.jpg` | A bearded man speaking: the mouth opens and shuts within the beard |
| `07-walking-stride.jpg` | Mid-stride: hips swinging with the leading leg, shoulders against them |

## Animation (in motion; a still cannot show all of it)

- Every figure blinks every two to six seconds, now and then twice; sleepers
  and the dead keep their eyes shut, and Polyphemus sleeps with his shut.
- Whoever speaks a line moves his mouth in syllables while it lasts
  (`Humanoid.speak_as`); a nameless companion speaks through the nearest.
- Friends and townsfolk within a few metres turn their heads to watch the
  hero. Enemies do not: their gaze would tell the player what their senses
  have not.
- Walking: hips swing with the stride, shoulders against them, the weight
  rolls from foot to foot, the head stays level, and spear and shield arms
  swing a little too. Standing: breathing lifts the chest and shoulders, the
  weight drifts, the gaze wanders.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 102 tests, 0 failed; three new for the mouths, the gaze and sleep, each seen failing with the feature broken |
| Gate, Horse (`--noalarm`), Cyclops, Sirens with `--bot --god`; Gate on `--mobile --phone`; Cyclops and Horse on `--web` | All complete, no script errors |
| `--tour --autoplay` | No script errors |

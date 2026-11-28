# Evidence: hands that touch, bodies with weight, falls that fall

From the owner's notes (2026-11-28): in actions the hands go through faces;
let things move for real; better character design and movement; better
physics.

Captured on the Linux engine (Forward+, software Vulkan): the takedown
stage (`--scene=takedown`; new `--td_kind=stifle` holds a watchman as
Anticlus is held, in daylight; `--td_kind=falls` strikes four men down from
four sides) and the figure line-up (`--scene=figures`).

| File | What it shows |
|---|---|
| `01-before-arm-through-his-neck.jpg` | A first jointed arm: the forearm to his mouth ran through the back of his neck |
| `02-arm-round-his-head-his-hand-on-it.jpg` | Now: elbow out past his ear, forearm along his cheek, fingers over his face, his hand on the arm |
| `03-his-hands-reach-the-arm-ik.jpg` | His hands go to the arm across his face (top: first person; bottom: from the side, where the hero has no body to see) |
| `04-before-straight-pipe-arms.jpg` | The first contact hands: straight unjointed arms like pipes, and a test watchman who woke up and walked off |
| `05-palms-on-mouth-and-brow-elbows.jpg` | Now: an open palm on his mouth and one on his brow, elbows bent, upper arms to the shoulders; he holds the arms that hold him |
| `06-falls-four-ways-gear-flies.jpg` | Four men struck from behind, in front, left and right: knees give, each topples away from the blow, bounces and lies; spears and shields fly and land |
| `07-figures-before.jpg`, `08-figures-after-weight-on-one-leg-open-hands-folds.jpg` | Before and after: weight on one leg, open relaxed hands on empty arms, arms a little bent, robes flaring in folds |

## What was wrong, and what changed

- **Hands through faces.** The first-person hands are drawn pulled toward
  the camera, so a spear never pokes through a wall. That draws them over
  anything close, even a head in front of them. For work that touches a man
  they now have hands drawn at their true depth: two open hands, and a fist
  for the knife.
  - They are laid on his skin: the palm 3.4 cm out from the lips or brow,
    facing in.
  - Each is a two-bone arm from the shoulder, its elbow found by the law of
    cosines.
  - In the takedown the elbow goes round the head.
  - The knife goes into his back (a sleeper's chest) along its own line.
- **His hands.** Two-bone arm IK for the figures (`Humanoid._apply_reach`):
  a man held takes hold of the arms holding him.
- **Movement with weight.**
  - Joints follow their poses as damped springs, so limbs overshoot a little
    and settle (`Pose.spring`).
  - The body leans forward to start and back to stop, and leans into turns
    (tan(lean) = speed x turn rate / g).
- **Falls.**
  - The knees give, then the body topples about its feet under gravity
    (3g sin(tilt) / 2L), away from the blow. It bounces with the shock
    thrown through the limbs, and lies along the slope it fell on.
  - Weapons and shields fly off as rigid bodies (no more than 24 at a time;
    each is frozen 12 s after it falls).
- **Figures at rest.**
  - Weight on one leg, which shifts now and then.
  - Hands open and relaxed when they hold nothing (the left hand is the right
    one mirrored).
  - Arms a little bent, and robes that flare and fall in folds.

## Runs

| Check | Result |
|---|---|
| `tests/run_tests.gd` | 128 tests, 0 failed |
| New: `body_physics_test.gd` (spring settles, hand reaches its point, a fall goes away from the blow and lies flat, arm bones keep their length) | Pass |
| Changed: the aim-assist tests' foe is now aware of the hero, since a blow at an unaware man's back within reach is now (rightly) a takedown | Pass |
| `--bot --god`: gate, horse `--noalarm`, cyclops, sirens; gate `--mobile --phone` | All complete, no script errors |

## Not verified

The motion seen at full speed (judged from stills), and the frame rate of
many falls with tumbling gear on a phone.

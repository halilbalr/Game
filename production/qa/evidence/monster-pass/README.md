# Evidence: the monster pass (the Sirens, Scylla, Charybdis) and the Sirens mission on a phone

The owner's report (2026-12-06), playing the Sirens mission in the browser
build on an iPhone, with a screenshot (a dark navy sky over the sea, and on
the tiller two orange arms with nobody attached): "The sky is dark for no
reason, fix it. Let the monsters be seen more and be cinematic. It is
horrible how bad they look, please fix it! And the mission itself is very
laggy, and it looks like only two arms are steering. Animate better, fix
better."

## What was wrong, and what changed

| Complaint | Cause | Change |
|---|---|---|
| Dark sky | The sky shader failed to compile in the Compatibility renderer that phones and browsers draw with: a helper function read `TIME`, which that renderer declares only inside `sky()`. The lighter tier rewrites `TIME` into a uniform, so it hid the fault; with **Full detail, as on a computer** on, the sky drew black. Two earlier evidence notes blamed the capture's virtual display; both are corrected (`../fork-pass/`, `../blender-ao/`). | `sky.gdshader` passes the time into the helper. `tests/unit/world/sky_shader_test.gd` fails if any helper function in the sky shader reads `TIME` again (seen failing on the old shader). |
| Two arms steering | At the helm the screen was his own eyes, so only the first-person arms showed on the tiller bar. | `src/sea/helm_view.gd`: at the helm (and bound to the mast) the whole Odysseus is drawn at his post, both hands on the tiller's grips, the screen over his shoulder. VIEW (on a phone it takes JUMP's place, which is hidden at a post) gives the screen back to his own eyes. `tests/integration/helm_view_test.gd`. |
| The Sirens | Never shown: the song played over an empty meadow far off ("heard and never seen"). | Shown as later Greek art shows them (Homer never says): women with a bird's wings, tail and a hawk's feet. Each crouches on her own crag (`perch` stance), wings that lift and spread wide as she sings, legs feathered in dense barred plumes down to the talons, long hair, the bones of men about the crags. Two filmed shots introduce them (low before the first; behind them over the bones, their wings spread toward the sea). During the song the view narrows on them **as through a glass** until they fill it from wherever the ship is (`song_glass`: 12 m of height fill the view; 6 degrees at most abeam, 2 at the least far off), and his own turning slows with it (`Player.look_scale`), so a swipe moves the narrowed picture no faster than at the full view. While they sing to him they turn on their crags to face the ship as it goes by, their eyes on him, so their spread wings are seen whole and not edge on. Over his shoulder the view is centred on what he looks at as far off as they are (`HelmView.focus`; it was centred 30 m out, which put them at the edge of a view narrowed to a few degrees). |
| Scylla | Each of the six necks a chain of separate scaled pieces, a head of teeth at its end. | Necks bent in a shader (`scylla_neck.gdshader`) down the cliff from her cave, sculpted heads with jaws and teeth that rear over the ship, strike, and carry men off alive; the camera rides up the cliff with a taken man. The heads now poise nearer and lower over the ship (`POISE_OUT` 11 m, `POISE_UP` 15 m), the cave mouth is a dark no daylight reaches. `tests/integration/scylla_test.gd`. |
| Charybdis | A round patch of foam on the sea, the same whether she sucked the sea down or spewed it out. | Sucking: the foam drawn out in arms that wind in to her eye, where the sea floor shows dark with sand (Odyssey 12.242-243). Spewing: the sea heaves up in a seething mound and spray is flung up in upright sheets that fall back as mist (12.237-239). The sea's ripples turn with her only within four of her radii (`VORTEX_REACH`): before, every pixel of the sea paid for the turn, and far-off water swirled too. |
| Laggy | See below. | See below. |

## The lag on a phone

What a phone pays for the Sirens mission, measured in this container with
the browser's renderer (`--rendering-driver opengl3 --rendering-method
gl_compatibility --mobile --phone`, a phone-shaped 1434x660 window). The
container draws in software, so frame times here say nothing about an
iPhone; draw calls and triangles are what the phone's GPU is given.

| Moment | Before this pass | After |
|---|---|---|
| Sailing at the helm, lighter tier | 441 draw calls, 172k triangles | 302 draw calls, 182k triangles, the whole Odysseus drawn at the helm among them |
| Sailing at the helm, Full detail | 788 draw calls, 525k triangles | 384 draw calls, 390k triangles |
| The song's first shot, lighter tier | (no Sirens were drawn) | 61 draw calls, 91k triangles |
| The song's first shot, Full detail | (no Sirens were drawn) | 85 draw calls, 223k triangles |

What changed for that:

- **Shadows.** With Full detail on a phone or in a browser, the sun's
  shadows use two layers instead of four and reach 140 m
  (`Atmosphere.FULL_COMPAT_SHADOW`): every surface that throws a shadow
  is drawn again into each layer.
- **Small parts.** The Sirens' and Scylla's many small parts throw no
  shadow on a phone; the Sirens' feathers are built into a few meshes, not
  one node a feather.
- **Multisampling** is off on phones even with Full detail on: a phone's
  pixels are already fine, and in a phone's browser it costs a whole extra
  pass.
- **Resolution.** The render scale had two sources that disagreed
  (`apply_settings` used its own table, the frame-rate adaptation the
  tier's); one function, `Game.render_scale()`, now gives it for both, and
  the adaptation gives up resolution faster when the frame rate is far too
  low (below 18 frames a second it steps down a quarter at once, to 45 %
  at the least). `tests/integration/full_detail_test.gd` checks that a
  phone draws at its tier's scale less what a slow frame rate gave up.
- **Charybdis's sea.** The whirlpool's sums are done only near her
  (above).

## Pictures

The browser's renderer (gl_compatibility) in a phone-shaped window is
marked "phone"; the rest are Forward+ (a computer). Frames from the
mission's own camera unless noted.

- `01-phone-full-detail-sky-before.jpg` and `02-phone-full-detail-sky-after.jpg`:
  sailing to the Sirens with Full detail on. Before, the sky black (the
  shader that failed to compile); after, blue.
- `03-phone-helm-two-arms-before.jpg` and `04-phone-helm-whole-odysseus-after.jpg`:
  the lighter tier at the helm. Before, the owner's two arms on the tiller
  bar; after, Odysseus himself from over his shoulder, hands on the grips,
  the fighting buttons gone and VIEW in their place.
- `05-sirens-song-opens-low.jpg`: the first shot as the song begins, low
  under the nearer Siren as her wings lift.
- `06-sirens-behind-their-wings.jpg`: the second, behind them over the
  bones, both pairs of wings spread toward the sea.
- `07-sirens-narrowed-view-before-focus-fix.jpg`: the song's narrowed view
  over his shoulder before the fix: aimed 30 m out, the Sirens up in the
  corner, their wings seen edge on.
- `08-sirens-narrowed-view.jpg`: after: in the middle of the view, turned
  on their crags to face the ship, wings spread.
- `09-phone-sirens-view-narrowing.jpg`: on a phone (the lighter tier), a
  few seconds into the song with nobody resisting: the view narrowing on
  the Sirens in its middle, the hint to look away below. (Full detail
  draws the same moment with 114 draw calls, as the lighter tier does,
  and 185k triangles to its 90k.)
- `10-phone-sirens-song-opens.jpg`: the first shot of the song on a phone
  (the lighter tier).
- `11-siren-stage-front.jpg` and `12-siren-stage-crag-and-bones.jpg`
  (`--scene=sirens`, a free camera): a Siren singing on her crag, the
  plumes down her legs and over her knees, the hawk's feet, the bones
  about the crag.
- `13-scylla-necks-down-the-cliff.jpg`, `14-scylla-heads-rear.jpg`,
  `15-scylla-strike-odysseus-at-helm.jpg`: her necks come down the cliff
  from the cave, the heads rear over the ship, and strike; Odysseus at
  the helm, right.
- `16-charybdis-sucking.jpg` (a free camera): the foam drawn in to her eye.
- `17-charybdis-spewing-before.jpg` and `18-charybdis-spewing-after.jpg`
  (a free camera, the same moment of the same run): her spray before the
  change, round white puffs, and after, upright sheets of water flung up
  over the seething mound.

## Runs

Raw lines in `run-outcomes.txt`. All bot runs with `--bot --god`,
headless.

| Run | Result |
|---|---|
| `sirens`, computer | complete, 560 s game time, 0 script errors |
| `sirens`, `--mobile --phone` | complete, 560 s game time, 0 script errors |
| `sirens`, `--web` | complete, 560 s game time, 0 script errors |
| `gate`, computer | complete, 370 s game time, 26 kills, 0 script errors |
| `gate`, `--mobile --phone` | complete, 374 s game time, 21 kills, 0 script errors |
| Full test suite | 284 tests, 4441 checks, 0 failed |

The bot does not resist the song (it never looks away), so the feat for
passing unswayed is not won; that is the bot, not the mission.

Tests seen failing before their fix: `sky_shader_test.gd` (on the old sky
shader: "helpers reading TIME ... stars"), `siren_test.gd`'s phone test
(her far parts culled at 60 m), `full_detail_test.gd`'s render scale test
(0.75 from the old table where 0.536 was due), `sirens_pull_test.gd`'s
narrowest view (they filled 25% of it from 405 m with a fixed 2.5 degree
floor), `scylla_test.gd`'s neck faces (every one drawn from inside), and
`helm_view_test.gd`'s far-off test (0.94 half-screens from the middle with
the camera aimed 30 m out).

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
| Sailing, lighter tier | 441 draw calls, 172k triangles | 242 draw calls, 162k triangles |
| Sailing, Full detail | 788 draw calls, 525k triangles | 414 draw calls, 440k triangles |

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

TODO

## Runs

TODO

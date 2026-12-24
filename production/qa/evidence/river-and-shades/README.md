# Evidence: the river and the shades

Captured on 2026-12-24. The owner asked for two new missions, one for the
*Iliad* and one for the *Odyssey*, of the highest quality in animation and
everything else; for improvements found on the way to be carried to the rest
of the game; and for their own repositories, old and new, to be gone through
for what the game can use, the lip-sync one by name.

All pictures were rendered with Mesa's software renderers on a machine with
no graphics card, from the game's own mission cameras or debug stages.

## What went in

- **Achilles and Hector** (*Iliad* 21, 22 and 24): the fight in the ford,
  Lycaon and Asteropaeus, the river that rises against him, the chase under
  the wall, the long duel, and Priam in the hut.
- **The House of the Dead** (*Odyssey* 11): see `hades/README.md`.
- **Mouths that make the sounds.** Rhubarb Lip Sync listens to every recorded
  line in the game; the lips take the shape of what is said.

### Carried to the rest of the game

| What | Where it shows |
|---|---|
| Tunics, robes and mantles of cloth that was draped on each body by simulation, with skirts that swing, are lifted by the legs and take the wind | Everyone without armour, in every mission |
| No gap between chin and neck when somebody looks up | Every face in a close-up |
| Veils of one piece of cloth, pinned over the brow, that turn with the head and lie on the shoulders | Hecuba, Penelope, Anticleia and every veiled woman |
| Fire made of tongues of flame | Every torch, hearth, brazier and burning house |
| A blow coming from outside the picture glows at that edge of it; none is wound up for less than 0.45 s | Every fight |
| A champion's rush: he backs away, gathers himself, and comes at a run | Aeneas, the captain of the Cicones, Asteropaeus, Hector |
| Water that slows and splashes | The river, and the shores of the Cicones and the Cyclops |
| Soldiers who follow their way over any ground | Every battle |
| The camera keeps clear of the listener's head, of raised shields, and of either man's spear | Every conversation and every portrait |
| A speaker's hands stay under his chin, and one who speaks seated looks up: nothing hides the face | Every conversation |
| Arms in sleeves are raised no higher than the cloth goes | Everyone in a tunic or robe |
| Spray made of small drops drawn out the way they fly, in place of round puffs | Every river, shore and ship |
| Smoke that billows | Every hearth, pyre and burning town |
| Dust and spray the sun shines through: gold against a low sun, not the colour of the sky behind | Every fight, chariot and shore |
| A spear stood on its butt stands upright, clear of its owner's face | Every spearman at ease or on watch |
| A camera shut in by a shield looks round the speaker for a clear view before it settles for a hidden face | Every conversation |
| A shield can be slung on the back by its strap | Achilles with Lycaon at his knees |

## The owner's repositories

Every repository of the owner's was listed; those that could bear on a game
were read.

| Repository | Licence | What came of it |
|---|---|---|
| rhubarb-lip-sync | MIT | **Used.** Built from the owner's fork and run once, offline, over all recorded lines. What it hears is written as letters into each mission's `lips.json`; nothing of the program ships in the game |
| gamedev-craft | MIT | **Used** as a list to check against. From it: at most two attack at once (the game had it), a least wind-up of 0.45 s, attackers outside the picture are shown, a champion's rush that is telegraphed for 0.8 s |
| bonedry, cinematic-skill, lemo-opuscar-filmstyles- | | Read, not used: they write prompts for AI video or web pages, not game scenes |
| iris, blender-anything | | Not used: need a service or a program window this work has no use for |
| VoiceStudio | AGPL | Not used: its licence would bind the game, and the voices are made with Kokoro already |
| sculta | GPL | Not used: its licence would bind the game |
| gtavi-claudecode | | Not used: a browser game in another engine |
| GodotOceanWaves, SunshineClouds2, Waterways, JoltPhysics, recastnavigation, Effekseer, Terrain3D, spatio_temporal_voxel_layer | | Judged in an earlier pass: `../fork-pass/README.md` |
| blender, polyhavenassets, map-anything, UniRig, Hunyuan3D | | Judged in an earlier pass: `../polyhaven/README.md` |


# Third-party code

Parts of the sea, the sky and the river come from three MIT-licensed Godot
projects, linked here as the forks they were taken from. Each copied file
says where it came from in its header. The noise textures those projects
shipped as image files are made in code here
(`src/world/clouds/cloud_noise.gd`, `src/world/river.gd`), as the rest of
the game's art is. The volumetric clouds are switched off for now
(`clouds.enabled` in `assets/data/tuning.json`).

| Project | Author | What came from it | Where it is |
|---|---|---|---|
| [GodotOceanWaves](https://github.com/halilbalr/godotoceanwaves) | Ethan Truong | The FFT wave spectrum, its compute shaders and the cascade driver | `assets/shaders/ocean/`, `src/sea/ocean_waves/`, sampled in `assets/shaders/sea.gdshader` |
| [SunshineClouds2](https://github.com/halilbalr/sunshineclouds2) | David House | The volumetric cloud compositor effect and its compute and display shaders | `assets/shaders/clouds/`, `src/world/clouds/cloud_volume.gd` |
| [Waterways](https://github.com/halilbalr/waterways) | Kasper Arnklit Frandsen | The river shader's flow-mapped normals, foam and refraction, ported to Godot 4 | `assets/shaders/river.gdshader`, `src/world/river.gd` |

Each is distributed under the MIT License with its own copyright line:

- Copyright (c) 2024 Ethan Truong
- Copyright (c) 2025 David House
- Copyright (c) 2021 Kasper Arnklit Frandsen

```text
MIT License

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

# Tools whose output is in the game

| Tool | Author | What it made | Where it is |
|---|---|---|---|
| [Rhubarb Lip Sync](https://github.com/halilbalr/rhubarb-lip-sync) (MIT) | Daniel S. Wolf | The mouth shapes of every recorded line | the third channel of `assets/audio/voice/<mission>/lips.json`, by `tools/audio/make_lips.py` |

The program itself is not part of the game or of this repository.

# Third-party art

The world's photographed materials and photoscanned stones come from
[Poly Haven](https://polyhaven.com) and are dedicated to the public domain
under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). No
credit is required; each asset and its authors are listed all the same in
`assets/polyhaven/NOTICE.md` (texture sets) and
`assets/polyhaven/models/NOTICE.md` (models). They are fetched by
`tools/polyhaven/fetch.py` and `tools/polyhaven/models.py` from the lists in
`tools/polyhaven/sets.json` and `tools/polyhaven/models.json`. The models are
the Poly Haven ones reduced in Blender; nothing else in them is changed.

| What | Poly Haven assets | Where it is |
|---|---|---|
| Ground, walls, timber, cliffs, sand and bark (12 texture sets, 1K colour, 512 px normal, occlusion and roughness) | listed in `assets/polyhaven/sets.json` | `assets/polyhaven/<set>/`, drawn by the world shaders in `assets/shaders/` through `Mats.photo_params` |
| Field stones, boulders and faces of rock (8 models) | listed in `assets/polyhaven/models.json` | `assets/polyhaven/models/<set>/`, drawn by `assets/shaders/scan.gdshader` through `Scans` |

The human bodies, their faces and the pictures of their skin are generated
from [MakeHuman](http://www.makehumancommunity.org) data (CC0 1.0): see
`assets/bodies/NOTICE.md` for what went in and the state of its licence.
Their hair, clothes and armour are the project's own, and so are the leaves
(`assets/foliage/leaves.png`, drawn by `tools/foliage/bake_leaves.py`).

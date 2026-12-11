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

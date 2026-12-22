// How a plant moves (foliage.gdshader, meadow.gdshader): it leans in gusts
// that run across the field, shivers, and is pushed aside by whoever wades
// through it.

group_uniforms air;
uniform vec2 wind = vec2(1.9, 0.8); // the wind over the ground (x, z), m/s
uniform float give = 1.0;           // how easily it bends: 1 grass, less for scrub

group_uniforms walkers;
// Who stands in it: feet (xyz) and how far round them it is pushed aside (w, m).
uniform vec4 walkers[4];

// Moves [p], a point of the plant rooted at [root] (both in the world), and
// turns [n], its normal, with it.
void sway(vec3 root, float across, inout vec3 p, inout vec3 n) {
	float height = max(p.y - root.y, 0.0);
	// A blade is held at the root and freest at the tip.
	float free = smoothstep(0.0, 0.5, height) * give;
	float run = dot(root.xz, wind / max(length(wind), 0.01));
	float gust = 0.5 + 0.5 * sin(run * 0.33 - TIME * 1.6 + sin(root.x * 0.11 + root.z * 0.17) * 2.0);
	float shiver = sin(TIME * 7.0 + root.x * 3.1 + root.z * 2.3 + across * 18.0) * 0.25;
	vec2 lean = wind * (0.04 + 0.1 * gust * gust) * (1.0 + shiver);
	for (int i = 0; i < 4; i++) {
		vec3 d = root - walkers[i].xyz;
		float off = length(d.xz);
		float near = (1.0 - smoothstep(0.35 * walkers[i].w, max(walkers[i].w, 0.001), off)) * step(abs(d.y), 1.0) * step(0.01, walkers[i].w);
		lean += d.xz / max(off, 0.05) * near * 1.15;
	}
	float bend = min(length(lean), 1.25);
	vec2 dir = lean / max(length(lean), 0.001);
	// Bent, not sheared: what goes sideways comes off the height.
	p.xz += dir * sin(bend) * height * free;
	p.y -= (1.0 - cos(bend)) * height * free;
	n = normalize(n + vec3(dir.x, 0.0, dir.y) * bend * 0.35 * free);
}

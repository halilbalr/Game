// The dead (see Shade): what is added to the shaders of figures and of metal
// to draw one of them. From the waist up he is as he was, ashen, lit by the
// place he is in and edged with a cold light of his own; from there down he
// thins to rising wisps and is mist before he reaches the ground, which he
// trails behind him as he goes. Written to alpha with depth, so a figure of
// many parts never shows its own inside. Targets: Forward+, Mobile and
// Compatibility. Cost: one noise lookup a vertex (four while he scatters),
// two a pixel.
// Needs n3() from the shader it is put into.

group_uniforms shade;
// The height of the ground he hangs over (world, m), and how tall he is
// against a man (his scale).
#include "res://assets/shaders/coding.gdshaderinc"

uniform float shade_ground = 0.0;
uniform float shade_tall = 1.0;
// How far he has let himself down, on his knees (m): he is whole from
// there up, and no lower is he smoke than when he stands.
uniform float shade_sink = 0.0;
// 0 scattered to nothing, 1 gathered whole.
uniform float shade_gather = 1.0;
// 0 ashen, as the dead are; 1 the colour of life back in him: the blood.
uniform float shade_life = 0.0;
// His own place in the noise, so no two waver alike.
uniform float shade_seed = 0.0;
// Where the mist at his feet lies behind him (world, m): against the way he goes.
uniform vec3 shade_trail = vec3(0.0);
// The mist he goes to, and the light he is edged with.
uniform vec3 shade_mist : source_color = vec3(0.3, 0.36, 0.4);
uniform vec3 shade_glow : source_color = vec3(0.66, 0.80, 0.88);
uniform float shade_glow_energy = 0.55;
// 1 for the smoke he goes down to from the hips, 0 for himself.
uniform float shade_tail = 0.0;
group_uniforms;

// Where he is before he drifts (world, m).
varying vec3 shade_at;

// Moves a vertex [p] (in the space of [m]; [w] where it is in the world):
// the lower he is the more he wavers and trails, his clothes stir as if
// under water, and all of him blows apart as he scatters.
vec3 shade_drift(vec3 p, vec3 n, vec3 w, mat4 m, float time) {
	float up = (w.y - shade_ground) / shade_tall + shade_sink;
	float low = clamp(1.0 - up / 1.2, 0.0, 1.0);
	low *= low;
	float t = time * 0.8 + shade_seed * 7.0;
	vec3 push = shade_trail * low;
	push.x += sin(w.y * 5.0 + t * 1.9) * 0.12 * low;
	push.z += cos(w.y * 4.3 + t * 1.6) * 0.12 * low;
	// Never the head: a face must keep its shape to be read.
	float stir = smoothstep(1.4, 1.15, up) * (0.03 + 0.1 * shade_tail);
	push += normalize(mat3(m) * n) * stir * (n3(vec3(w.x * 6.0, w.y * 4.0 - t, w.z * 6.0) + shade_seed) * 2.0 - 0.8);
	float gone = 1.0 - shade_gather;
	if (gone > 0.001) {
		vec3 q = w * 2.6 + shade_seed;
		vec3 away = vec3(n3(q + vec3(t, 0.0, 0.0)), n3(q + vec3(0.0, 31.7, t)), n3(q + vec3(57.1, t, 0.0))) - 0.5;
		push += (away * vec3(0.9, 0.5, 0.9) + vec3(0.0, 0.4, 0.0)) * gone * gone * shade_tall;
	}
	mat3 b = mat3(m);
	return p + (push * b) / max(dot(b[0], b[0]), 1e-6);
}

// The smoke he is made of at [at] (world), 0 to 1: long threads, rising.
float shade_smoke(vec3 at, float time) {
	vec3 q = vec3(at.x * 8.0, at.y * 1.7 - time * 0.4, at.z * 8.0) + shade_seed * 13.0;
	return n3(q) * 0.6 + n3(q * vec3(2.6, 2.2, 2.6) + 9.0) * 0.4;
}

// How much of him there is at [at], where the smoke is [smoke]. [facing] is
// how squarely the surface looks at the eye (0 edge on, 1 full).
float shade_alpha(vec3 at, float smoke, float facing) {
	float up = (at.y - shade_ground) / shade_tall + shade_sink;
	float gone = 1.0 - shade_gather;
	if (shade_tail > 0.5) {
		// Threads of it, thickest at the knee, none on the ground.
		float thread = smoothstep(0.38, 0.82, smoke) * smoothstep(0.0, 0.55, up) * smoothstep(1.12, 0.7, up);
		return clamp(thread * 0.5 - gone, 0.0, 1.0) * smoothstep(0.0, 0.75, facing);
	}
	float whole = smoothstep(0.38, 1.32, up);
	float here = whole * 1.75 - smoke * 1.3 * (1.0 - whole * 0.62);
	here -= gone * (1.5 + 1.6 * smoke);
	float a = smoothstep(0.0, 0.8, here);
	// The mist shows through his clothes; the face stays whole.
	float face = smoothstep(1.38, 1.52, up);
	a *= 1.0 - 0.55 * smoothstep(0.4, 0.78, smoke) * (1.0 - face);
	// His edges are mist too, all the way up: least about the face.
	float edge = smoothstep(0.55, 0.05, facing);
	return a * (1.0 - edge * mix(0.95, 0.45, face));
}

// The colour of him: [c] is what he was made of (linear).
vec3 shade_colour(vec3 c, float smoke) {
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	// Ash, the lights and darks of the living man still in it: never so pale
	// that the shape of his face or the folds of his clothes go.
	vec3 ash = vec3(0.72, 0.77, 0.79) * (0.022 + 0.52 * luma);
	// A breath of what he wore and was.
	ash = mix(ash, c, 0.12) * (0.8 + 0.4 * smoke);
	return mix(ash, c * 0.92, shade_life);
}

// The light of his own: a cold edge, and the mist he is going to.
vec3 shade_light(vec3 at, float smoke, float facing) {
	float up = (at.y - shade_ground) / shade_tall + shade_sink;
	// (Never under nothing: a power of a negative is no number at all, and one
	// such pixel burns white.)
	float rim = pow(max(1.0 - facing, 0.0), 2.0) * (0.45 + 1.1 * smoke);
	float low = 1.0 - smoothstep(0.35, 1.35, up);
	return web_lin(shade_glow) * shade_glow_energy * (rim * (1.0 - 0.6 * shade_life) + 0.015)
		+ web_lin(shade_mist) * (low * 0.8 + 0.10 * smoke) * (1.0 - 0.3 * shade_life);
}

// A coal or a burning end: a crust of ash gone black, and the fire in it seen
// through the cracks and at the thin edges, breathing slowly as the draught
// goes over it. Shines by itself, so it is unlit.
// Compatibility (web), Mobile and Forward+ alike; no texture reads, two
// noises a pixel over a few hand-breadths of the picture.
shader_type spatial;
render_mode unshaded, cull_back;

#include "res://assets/shaders/coding.gdshaderinc"

// What shows where it is hottest, and at the edge of the crust.
uniform vec3 hot_color : source_color = vec3(1.0, 0.62, 0.22);
uniform vec3 deep_color : source_color = vec3(0.9, 0.12, 0.02);
uniform vec3 crust_color : source_color = vec3(0.10, 0.075, 0.065);
// How bright the hottest of it is.
uniform float glow = 5.0;
// Lumps of the crust to the metre.
uniform float lumps = 46.0;
// How much of it is crusted over (0 none, 1 all).
uniform float crusted : hint_range(0.0, 1.0) = 0.52;

const float FINE = 2.7;
const float BREATH_SPEED = 1.3;

varying vec3 at;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(hash31(i), hash31(i + vec3(1.0, 0.0, 0.0)), hash31(i + vec3(0.0, 1.0, 0.0)), hash31(i + vec3(1.0, 1.0, 0.0)));
	vec4 high = vec4(hash31(i + vec3(0.0, 0.0, 1.0)), hash31(i + vec3(1.0, 0.0, 1.0)), hash31(i + vec3(0.0, 1.0, 1.0)), hash31(i + vec3(1.0)));
	vec4 z = mix(low, high, f.z);
	vec2 y = mix(z.xz, z.yw, f.x);
	return mix(y.x, y.y, f.y);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float broad = noise3(at * lumps);
	float fine = noise3(at * lumps * FINE + 7.0);
	// Cracks run where the noise crosses its middle.
	float crack = 1.0 - abs(2.0 * mix(broad, fine, 0.4) - 1.0);
	float breath = 0.75 + 0.25 * sin(TIME * BREATH_SPEED * (0.6 + broad) + broad * 19.0);
	float heat = smoothstep(crusted, 1.0, crack) * breath;
	vec3 fire = mix(web_lin(deep_color), web_lin(hot_color), heat * heat) * glow * (0.06 + heat);
	vec3 crust = web_lin(crust_color) * (0.5 + fine);
	ALBEDO = web_out(mix(crust, fire, smoothstep(0.02, 0.35, heat)));
}

// A horse's coat (HorseHide): short hair that lies along the skin and shines
// across its lie, dark on the points, dappled where the coat is, bare and dark
// round eye and muzzle, horn at the hooves, dusty about the feet.
//
// What a vertex carries (tools/animals/bake_horse.py): COLOR how bare the skin
// is, how far it is a "point", whether it is hoof, how open it lies; TANGENT
// the way the hair lies; CUSTOM0 its place on the horse at rest.
shader_type spatial;
render_mode cull_back;

uniform vec3 coat : source_color = vec3(0.8, 0.78, 0.75);
uniform vec3 points : source_color = vec3(0.6, 0.58, 0.55);
uniform vec3 skin : source_color = vec3(0.27, 0.22, 0.21);
uniform vec3 horn : source_color = vec3(0.17, 0.145, 0.125);
uniform vec3 dust : source_color = vec3(0.52, 0.44, 0.32);
uniform float dapple : hint_range(0.0, 1.0) = 0.1;

#include "res://assets/shaders/coding.gdshaderinc"

varying vec3 at;
varying vec3 v_along;

float h3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), u.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), u.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}

// Nearest of points strewn in space: the pale middles of the dapples.
float spots(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float near = 1.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1)) + step(0.5, f) - 1.0;
		float h = h3(i + c);
		vec3 d = c + 0.25 + 0.5 * vec3(h, fract(h * 17.3), fract(h * 71.7)) - f;
		near = min(near, dot(d, d));
	}
	return sqrt(near);
}

void vertex() {
	at = CUSTOM0.xyz;
	v_along = (MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz;
}

void fragment() {
	float bare = COLOR.r;
	float point = COLOR.g;
	float hoof = COLOR.b;
	vec3 along = normalize(v_along);
	float near = 1.0 - smoothstep(1.5, 9.0, -VERTEX.z);
	// Patches where the hair turns, and streaks along its lie.
	float broad = n3(at * 5.0 + 3.1);
	float mid = n3(at * 23.0);
	float fine = near > 0.0 ? mix(n3(at * vec3(210.0, 95.0, 95.0)), n3(at * vec3(420.0, 170.0, 170.0)), 0.5) : 0.5;
	vec3 c = web_lin(coat);
	if (dapple > 0.0) {
		float ring = spots(at * 14.0 + 0.9 * broad);
		float where = smoothstep(0.7, 1.0, at.y) * smoothstep(0.35, 0.6, broad + 0.25);
		c *= 1.0 + dapple * where * (0.75 * smoothstep(0.42, 0.12, ring) - 0.35 * smoothstep(0.3, 0.55, ring));
	}
	// Darker along the back, paler beneath.
	c *= mix(1.12, 0.9, smoothstep(0.85, 1.3, at.y));
	c = mix(c, web_lin(points), smoothstep(0.15, 0.75, point + (mid - 0.5) * 0.35));
	c *= (0.84 + 0.32 * broad) * (0.93 + 0.14 * mid) * mix(1.0, 0.84 + 0.32 * fine, near);
	c = mix(c, web_lin(skin) * (0.8 + 0.4 * mid), smoothstep(0.1, 0.8, bare + (fine - 0.5) * 0.4));
	float low = smoothstep(0.5, 0.03, at.y);
	c = mix(c, web_lin(dust) * (0.7 + 0.5 * mid), low * low * (0.2 + 0.4 * broad) * (1.0 - 0.6 * hoof));
	float rings = 0.88 + 0.12 * sin(at.y * 700.0 + mid * 3.0);
	c = mix(c, web_lin(horn) * rings * (0.8 + 0.4 * n3(at * vec3(160.0, 12.0, 160.0))), hoof);
	ALBEDO = web_out(c);
	vec3 n = normalize(NORMAL);
	// Hair by hair the skin is not smooth: each lies a little its own way.
	vec3 across = normalize(cross(n, along));
	NORMAL = normalize(n + (across * (fine - 0.5) * 0.35 + along * (mid - 0.5) * 0.16) * near * (1.0 - hoof));
	ROUGHNESS = mix(mix(0.56, 0.42, bare), 0.5, hoof);
	SPECULAR = mix(0.28, 0.4, max(bare, hoof));
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.45;
}

#include "res://assets/shaders/web_light.gdshaderinc"

void light() {
	float ndl = dot(NORMAL, LIGHT);
	vec3 lit = LIGHT_COLOR * ATTENUATION;
	DIFFUSE_LIGHT += clamp((ndl + 0.12) / 1.12, 0.0, 1.0) * lit / PI;
	// The gloss of a groomed coat: a band across the lie of the hair.
	vec3 h = normalize(LIGHT + VIEW);
	float a = dot(normalize(v_along), h);
	float gloss = pow(max(1.0 - a * a, 0.0), 26.0) * pow(max(dot(NORMAL, h), 0.0), 10.0);
	SPECULAR_LIGHT += gloss * 0.075 * smoothstep(0.0, 0.25, ndl) * lit * SPECULAR_AMOUNT;
	WEB_SUN_APART
}

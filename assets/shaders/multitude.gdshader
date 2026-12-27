// The thousands of the dead, far off in the mist (Odyssey 11.42, 632): one
// simple figure drawn hundreds of times, each drifting on a round of its
// own, whole at the head and gone to smoke at the knee. Near the eye they
// thin to nothing: those close at hand are real figures (Shade).
//
// INSTANCE_CUSTOM: x when it gathers (0 first, 1 last), y its phase,
// z how fast it drifts, w how pale it is.
// Targets every renderer (Forward+, Mobile, Compatibility). One value-noise
// lookup of three dimensions a pixel.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

#include "res://assets/shaders/coding.gdshaderinc"

uniform vec3 ash : source_color = vec3(0.50, 0.57, 0.60);
uniform vec3 mist : source_color = vec3(0.30, 0.36, 0.40);
// How many have gathered (0 none, 1 all).
uniform float gathered : hint_range(0.0, 1.0) = 0.0;
// They press toward here (x, z), this share of the way, and halt z..w off.
uniform vec2 toward = vec2(0.0);
uniform float press : hint_range(0.0, 1.0) = 0.0;
uniform float halt = 9.0;
uniform float near_fade = 6.0;
uniform float whole = 0.8;

varying vec3 body;
varying vec4 who;

float h31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float smoke3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), u.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), u.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}

void vertex() {
	who = INSTANCE_CUSTOM;
	body = VERTEX;
	float t = TIME * (0.25 + 0.35 * who.z) + who.y * 6.2832;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// Round and round, as leaves on a pool.
	vec3 roam = vec3(sin(t) * 1.7, 0.06 * sin(t * 3.1), cos(t * 0.8) * 1.7);
	vec2 to = toward - at.xz;
	float d = max(length(to), 0.01);
	float go = max(d - halt - 5.0 * who.x, 0.0) * press;
	roam.xz += to / d * go;
	// Turned to where they are going.
	float yaw = mix(who.y * 6.2832 + t * 0.4, atan(-to.x, -to.y), clamp(press * 3.0, 0.0, 1.0));
	mat2 r = mat2(vec2(cos(yaw), -sin(yaw)), vec2(sin(yaw), cos(yaw)));
	vec3 v = VERTEX;
	float low = clamp(1.0 - v.y / 1.3, 0.0, 1.0);
	v.x += sin(v.y * 4.0 + t * 5.0) * 0.12 * low;
	v.xz = r * v.xz;
	vec3 n = NORMAL;
	n.xz = r * n.xz;
	mat3 b = mat3(MODEL_MATRIX);
	VERTEX = v + (roam * b) / max(dot(b[0], b[0]), 1e-5);
	NORMAL = n;
}

void fragment() {
	float up = body.y;
	float here = smoothstep(who.x, who.x + 0.12, gathered * 1.12);
	float s = smoke3(vec3(body.x * 7.0 + who.y * 40.0, body.y * 2.2 - TIME * 0.5, body.z * 7.0));
	float a = smoothstep(0.0, 0.7, smoothstep(0.15, 1.35, up) * 1.7 - s * 1.2);
	a *= 1.0 - 0.45 * smoothstep(0.35, 0.8, s);
	float facing = abs(dot(normalize(NORMAL), VIEW));
	a *= mix(0.25, 1.0, smoothstep(0.05, 0.6, facing));
	a *= here * whole * smoothstep(near_fade * 0.5, near_fade, length(VERTEX));
	if (a < 0.01) {
		discard;
	}
	vec3 col = web_lin(ash) * (0.35 + 0.65 * who.w) * (0.7 + 0.5 * s);
	ALBEDO = OUTPUT_IS_SRGB ? pow(col, vec3(1.0 / 2.2)) : col;
	EMISSION = web_out(web_lin(mist) * (0.55 + 0.6 * pow(max(1.0 - facing, 0.0), 2.0) + 0.3 * (1.0 - smoothstep(0.2, 1.3, up))) * (0.5 + 0.5 * who.w));
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	ALPHA = a;
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.1
#include "res://assets/shaders/web_light.gdshaderinc"

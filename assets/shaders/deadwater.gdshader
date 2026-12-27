// The rivers of the dead (Odyssey 10.513-515): one of fire under a dark
// crust that breaks and closes as it runs, one of black water with a cold
// gleam, by their colours alone. A ribbon from River.build_mesh: UV.x across
// it (0 to 1), UV.y along it.
//
// Targets every renderer (Forward+, Mobile, Compatibility). Six value-noise
// lookups a pixel, no textures.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

#include "res://assets/shaders/coding.gdshaderinc"

// The crust, or the water where nothing gleams.
uniform vec3 dark : source_color = vec3(0.022, 0.014, 0.012);
uniform vec3 glow : source_color = vec3(1.0, 0.30, 0.05);
uniform vec3 hot : source_color = vec3(1.0, 0.74, 0.32);
uniform float glow_energy = 2.6;
// How much of it lies open (0 all crust, 1 all fire).
uniform float open_share : hint_range(0.0, 1.0) = 0.5;
uniform float speed = 0.5;
uniform float roughness : hint_range(0.0, 1.0) = 0.5;
// Metres across, for a pattern as fine on a brook as on a river.
uniform float across = 3.0;
// How far the pattern is drawn out along the flow: 1 on the level, more in
// a fall, where it breaks into threads.
uniform float drawn_out = 1.0;
// How ragged its banks are.
uniform float ragged : hint_range(0.0, 1.0) = 0.10;

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), u.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	// Faster in the middle, dragging at the banks.
	float mid = 1.0 - abs(UV.x * 2.0 - 1.0);
	vec2 p = vec2(UV.x * across, UV.y * 12.0 / drawn_out);
	float t = TIME * speed;
	vec2 slip = vec2(0.0, -t * (0.65 + 0.35 * mid));
	vec2 warp = vec2(vn(p * 0.9 + slip), vn(p * 0.9 + slip + 17.0)) - 0.5;
	float plates = vn(p * 1.5 + warp * 2.2 + slip * 1.5);
	float fine = vn(p * 4.6 + warp * 3.0 + slip * 4.6);
	// Where its grain is finer than a pixel, none of it.
	vec2 grain = fwidth(p) * 4.6;
	fine = mix(fine, 0.5, smoothstep(0.35, 1.1, max(grain.x, grain.y)));
	float seam = 1.0 - abs(plates * 2.0 - 1.0);
	float heat = smoothstep(1.0 - open_share, 1.12 - open_share * 0.4, seam + 0.30 * (fine - 0.5) + 0.25 * mid * open_share);
	vec3 fire = mix(web_lin(glow), web_lin(hot), heat * heat * smoothstep(0.3, 1.0, mid));
	vec3 col = web_lin(dark) * (0.6 + 0.8 * fine);
	ALBEDO = OUTPUT_IS_SRGB ? pow(col, vec3(1.0 / 2.2)) : col;
	EMISSION = web_out(fire * heat * glow_energy * (0.85 + 0.15 * sin(TIME * 2.3 + UV.y * 9.0)));
	ROUGHNESS = mix(roughness, 0.8, heat);
	SPECULAR = 0.6;
	float eaten = ragged * ((fine - 0.5) + 2.0 * (plates - 0.5));
	float bank = smoothstep(0.0, 0.16, UV.x + eaten) * smoothstep(1.0, 0.84, UV.x + eaten);
	if (bank < 0.35) {
		discard;
	}
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.6
#include "res://assets/shaders/web_light.gdshaderinc"

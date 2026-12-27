// Mist lying on the ground: a sheet that follows the lie of the land, its
// thickness drawn from two layers of cloud drifting across each other. Laid
// in two or three sheets, one over another, it closes over feet and thins
// at the knee. It opens round a place kept clear (the pit) and before the
// eye, and takes the glow of a fire near it.
//
// Targets every renderer. In Forward+ it reads the depth behind it (a third
// texture read) and thins out before whatever stands in it, so a trunk is not
// cut by a line; Mobile and Compatibility go without. No loops.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://assets/shaders/coding.gdshaderinc"

uniform vec3 tone : source_color = vec3(0.30, 0.35, 0.37);
uniform sampler2D cloud : hint_default_white, filter_linear_mipmap, repeat_enable;
// 0 none, 1 nothing seen through its thickest parts.
uniform float thick : hint_range(0.0, 1.0) = 0.6;
// Which sheet this is: each drifts its own way.
uniform float layer = 0.0;
// A place kept clearer: middle (x, z), clear within, whole beyond (m).
uniform vec4 clearing = vec4(0.0, 0.0, 1.0, 6.0);
uniform float clear_to : hint_range(0.0, 1.0) = 0.15;
// Firelight in it: where, how far (m), what colour.
uniform vec3 fire_at = vec3(0.0);
uniform float fire_reach = 0.0;
uniform vec3 fire_color : source_color = vec3(1.0, 0.36, 0.10);

// How far off (m) a thing behind the sheet begins to thin it.
uniform float soft : hint_range(0.05, 4.0) = 1.3;

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
#endif

varying vec3 lie;

void vertex() {
	lie = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = lie.xz * 0.021 + vec2(layer * 0.37, layer * 0.61);
	float n = texture(cloud, q + TIME * vec2(0.0042, 0.0021 + 0.0015 * layer)).r;
	n = n * 0.6 + texture(cloud, q * 2.7 - TIME * vec2(0.0061, 0.0034)).r * 0.4;
	float a = smoothstep(0.30, 0.72, n) * thick;
	float away = distance(lie, CAMERA_POSITION_WORLD);
	a *= smoothstep(0.7, 4.5, away);
	a *= mix(clear_to, 1.0, smoothstep(clearing.z, clearing.w, distance(lie.xz, clearing.xy)));
	// The sheet's own edge is never seen.
	a *= COLOR.a;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
	a *= smoothstep(0.0, soft, VERTEX.z - behind.z / behind.w);
#endif
	vec3 col = web_lin(tone) * (0.75 + 0.5 * n);
	if (fire_reach > 0.0) {
		float near = clamp(1.0 - distance(lie, fire_at) / fire_reach, 0.0, 1.0);
		col += web_lin(fire_color) * near * near * (0.35 + 0.65 * n);
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(col, vec3(1.0 / 2.2)) : col;
	ALPHA = a;
}

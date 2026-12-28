// Blood on the ground under a fallen man (Blood.pool): run out unevenly, thick
// and near black in its middle, a red film at its rim, spatters round it.
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;

#include "res://assets/shaders/coding.gdshaderinc"

#include "res://assets/shaders/world_common.gdshaderinc"

uniform vec3 blood : source_color = vec3(0.30, 0.012, 0.01);
instance uniform float own = 0.0;

varying vec2 on;

float lies(vec2 p) {
	float r = length(p) * 2.0;
	float edge = 0.62 + 0.42 * (fbm(p * 5.0 + own) - 0.5) + 0.16 * (vnoise(p * 23.0 + own) - 0.5);
	float body = edge - r;
	// Drops flung clear of it.
	vec2 cell = floor(p * 15.0);
	vec2 off = vec2(hash21(cell + own), hash21(cell + own + 7.0)) * 0.6 + 0.2;
	float drop = (0.04 + 0.2 * hash21(cell + 3.0 + own)) * step(0.6, hash21(cell + 11.0 + own)) - distance(fract(p * 15.0), off);
	return max(body, drop * 0.3 * step(r, 0.93));
}

void vertex() {
	on = UV - 0.5;
	WORLD_UV(VERTEX, NORMAL, MODEL_MATRIX)
}

void fragment() {
	float h = lies(on);
	float thick = smoothstep(0.0, 0.3, h);
	vec2 e = vec2(0.012, 0.0);
	vec2 slope = vec2(smoothstep(0.0, 0.08, lies(on + e.xy)) - smoothstep(0.0, 0.08, h), smoothstep(0.0, 0.08, lies(on + e.yx)) - smoothstep(0.0, 0.08, h));
	vec3 col = web_lin(blood) * mix(vec3(0.95, 0.7, 0.6), vec3(0.42, 0.22, 0.2), thick);
	ALBEDO = web_out(col);
	ALPHA = smoothstep(0.0, 0.03, h) * mix(0.72, 0.97, thick);
	// (Half sunk in the earth it mirrors little: under a blue sky a bright
	// mirror would make it violet.)
	ROUGHNESS = mix(0.45, 0.2, thick);
	SPECULAR = 0.26;
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz * 0.5);
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.26
#include "res://assets/shaders/web_light.gdshaderinc"

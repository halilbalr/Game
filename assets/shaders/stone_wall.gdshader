// Coursed limestone ashlar, as in the Troy VI citadel walls. The blocks,
// their joints and bevels are procedural. With use_photo the face of each
// block is a photographed stone surface (Poly Haven, CC0) read at its own
// offset into the picture, so no two blocks match and the picture never
// shows a repeat, toned to the block's colour; the weathering below is laid
// over either. Targets: Forward+, Mobile and Compatibility; photographed,
// 3 texture reads a pixel (the bevel bump is computed, not read).
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

#include "res://assets/shaders/coding.gdshaderinc"

#include "world_common.gdshaderinc"
#include "photo_set.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.74, 0.68, 0.55);
uniform vec3 joint_color : source_color = vec3(0.22, 0.19, 0.15);
uniform vec2 block_size = vec2(0.95, 0.46);
uniform float bevel = 0.035;
uniform float variation = 0.16;
uniform float bump = 1.0;
uniform float weathering = 0.55;
uniform float soot = 0.0;

float block_height(vec2 uv, out vec2 id, out float edge) {
	float row = floor(uv.y / block_size.y);
	float w = block_size.x * mix(0.75, 1.55, hash11(row * 1.37 + 3.1));
	float off = hash11(row + 17.0) * w * 3.0;
	float x = (uv.x + off) / w;
	id = vec2(floor(x), row);
	vec2 cell = vec2(w, block_size.y);
	vec2 f = vec2(fract(x) * w, uv.y - row * block_size.y);
	vec2 d = min(f, cell - f);
	edge = min(d.x, d.y);
	float h = smoothstep(0.0, bevel, edge);
	// Each block sits a little proud or shy of its neighbours.
	h *= 0.82 + 0.18 * hash21(id + 4.7);
	return h;
}

float surface(vec2 uv, float fade) {
	vec2 id;
	float edge;
	float h = block_height(uv, id, edge) * 0.022;
	h += (fbm(uv * 9.0) - 0.5) * 0.010 * fade;
	h += (vnoise(uv * 38.0) - 0.5) * 0.003 * fade;
	return h;
}

void vertex() {
	WORLD_UV(VERTEX, NORMAL, MODEL_MATRIX)
}

void fragment() {
	vec2 id;
	float edge;
	float fade = detail_fade(uv_m, block_size.y);
	float blk = block_height(uv_m, id, edge);
	float tint = (hash21(id) - 0.5) * 2.0 * variation;
	vec3 stone = web_lin(base_color) * (1.0 + tint);
	stone = mix(stone, stone * vec3(1.06, 0.98, 0.86), hash21(id + 9.1) * 0.5);
	float grain = fbm(uv_m * 6.0);
	stone *= 0.82 + 0.36 * grain;
	// Rain streaks and lichen run down from the top of each course.
	float streak = fbm(vec2(uv_m.x * 2.4, uv_m.y * 0.22));
	float lichen = smoothstep(0.55, 0.8, fbm(uv_m * 0.7 + 11.0));
	stone = mix(stone, stone * vec3(0.62, 0.60, 0.55), smoothstep(0.45, 0.8, streak) * weathering);
	stone = mix(stone, vec3(0.42, 0.43, 0.30), lichen * 0.28 * weathering);
	stone = mix(stone, vec3(0.05, 0.045, 0.04), soot * smoothstep(0.3, 0.9, fbm(uv_m * 0.5 + 3.0)));
	if (use_photo) {
		// The picture in metres, upright; each block reads it at its own
		// offset. The slopes for the mip level come from the unbroken
		// coordinates, so the joints do not show a seam of blur.
		vec2 st = vec2(uv_m.x, -uv_m.y) / photo_size;
		vec2 sdx = dFdx(st);
		vec2 sdy = dFdy(st);
		vec2 at = st + hash22(id + 2.3) * 9.0;
		vec3 pa = web_lin(textureGrad(photo_albedo, at, sdx, sdy).rgb);
		vec2 pn = textureGrad(photo_normal, at, sdx, sdy).rg * 2.0 - 1.0;
		vec3 parm = textureGrad(photo_arm, at, sdx, sdy).rgb;
		vec3 tone = web_lin(base_color) * (1.0 + tint);
		tone = mix(tone, tone * vec3(1.06, 0.98, 0.86), hash21(id + 9.1) * 0.5);
		vec3 s = photo_tone(pa, photo_mean, tone, photo_tone_amount);
		s = mix(s, s * vec3(0.62, 0.60, 0.55), smoothstep(0.45, 0.8, streak) * weathering);
		s = mix(s, vec3(0.42, 0.43, 0.30), lichen * 0.28 * weathering);
		s = mix(s, vec3(0.05, 0.045, 0.04), soot * smoothstep(0.3, 0.9, fbm(uv_m * 0.5 + 3.0)));
		ALBEDO = web_out(mix(web_lin(joint_color), s, mix(1.0, blk, fade)) * COLOR.rgb);
		ROUGHNESS = clamp(parm.g, 0.6, 1.0);
		SPECULAR = 0.3;
		AO = parm.r * mix(1.0, 0.55 + 0.45 * blk, fade);
		AO_LIGHT_AFFECT = 0.4;
		vec3 n = photo_surface_normal(pn, photo_bump * bump);
		if (fade > 0.01) {
			// The bevels of the blocks, from the procedural courses.
			float e = 0.012;
			vec2 i0;
			float e0;
			float h0 = block_height(uv_m, i0, e0);
			vec2 grad = vec2(block_height(uv_m + vec2(e, 0.0), i0, e0) - h0, block_height(uv_m + vec2(0.0, e), i0, e0) - h0) / e * 0.022;
			n = bump_on(n, grad, bump * fade);
		}
		NORMAL = to_view(n, VIEW_MATRIX);
	} else {
		vec3 col = mix(web_lin(joint_color), stone, mix(1.0, blk, fade)) * COLOR.rgb;
		ALBEDO = web_out(col);
		ROUGHNESS = 0.93 - 0.08 * grain;
		SPECULAR = 0.25;
		AO = mix(1.0, 0.55 + 0.45 * blk, fade);
		AO_LIGHT_AFFECT = 0.4;
		if (fade > 0.01 && detail_scale > 0.5) {
			float e = 0.012;
			float h0 = surface(uv_m, fade);
			vec2 grad = vec2(surface(uv_m + vec2(e, 0.0), fade) - h0, surface(uv_m + vec2(0.0, e), fade) - h0) / e;
			NORMAL = bump_normal(grad, bump * fade, VIEW_MATRIX);
		}
	}
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.25
#include "res://assets/shaders/web_light.gdshaderinc"

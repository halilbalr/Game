// Unworked fieldstone laid in mud: house footings, terraces, paving.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

#include "res://assets/shaders/coding.gdshaderinc"

#include "world_common.gdshaderinc"
#include "photo_set.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.62, 0.57, 0.48);
uniform vec3 joint_color : source_color = vec3(0.25, 0.21, 0.16);
uniform float stone_scale = 3.2;
uniform float joint_width = 0.045;
uniform float variation = 0.22;
uniform float bump = 1.0;
uniform float polish = 0.0;
// Moss and grass in the joints, and the grime of feet and weather (0 to 1).
uniform float moss = 0.0;
uniform float grime = 0.0;

float surface(vec2 uv, float fade) {
	vec2 id;
	float e = voronoi_edge(uv * stone_scale, id) / stone_scale;
	float h = smoothstep(0.0, joint_width, e) * 0.02;
	h += (fbm(uv * 11.0) - 0.5) * 0.008 * fade * (1.0 - polish * 0.7);
	return h;
}

void vertex() {
	WORLD_UV(VERTEX, NORMAL, MODEL_MATRIX)
}

void fragment() {
	float fade = detail_fade(uv_m, 0.6 / stone_scale);
	vec2 id;
	float e = voronoi_edge(uv_m * stone_scale, id) / stone_scale;
	float m = smoothstep(0.0, joint_width, e);
	vec3 stone = web_lin(base_color) * (1.0 + (hash21(id) - 0.5) * 2.0 * variation);
	stone = mix(stone, stone * vec3(0.9, 0.86, 0.95), hash21(id + 5.5) * 0.4);
	// Some stones warmer, some cooler: no two quite alike.
	stone = mix(stone, stone * vec3(1.06, 0.97, 0.86), step(0.7, hash21(id + 9.1)) * 0.6);
	stone *= 0.85 + 0.3 * fbm(uv_m * 7.0);
	// Worn smooth and paler in the middle by feet, darker toward the joints.
	float worn = smoothstep(joint_width * 0.8, joint_width * 4.0, e);
	stone *= mix(1.0, 0.86 + 0.2 * worn, grime);
	// Stains and damp patches across many stones.
	stone *= 1.0 - grime * 0.22 * smoothstep(0.5, 0.78, fbm(uv_m * 0.16 + 13.0));
	vec3 joints = web_lin(joint_color);
	// Green in the joints where the stones are least walked.
	float green = moss * smoothstep(0.45, 0.7, fbm(uv_m * 0.5 + 41.0));
	// Not a line of colour: the moss comes and goes along each joint.
	green *= smoothstep(0.35, 0.65, vnoise(uv_m * 6.0 + 3.0));
	joints = mix(joints, vec3(0.17, 0.22, 0.09), green);
	if (use_photo) {
		// Photographed stones (Poly Haven, CC0) toned to base_color, with the
		// same grime and moss laid over them, the moss in the picture's
		// hollows rather than along procedural joints.
		Photo ph = photo(photo_albedo, photo_normal, photo_arm, uv_m, photo_size, false);
		vec3 tone = web_lin(base_color) * (1.0 + (fbm(uv_m * 0.3 + 2.0) - 0.5) * 2.0 * variation);
		tone *= 1.0 - grime * 0.22 * smoothstep(0.5, 0.78, fbm(uv_m * 0.16 + 13.0));
		vec3 s = photo_tone(ph.albedo, photo_mean, tone, photo_tone_amount);
		float hollow = 1.0 - smoothstep(0.35, 0.8, ph.ao);
		s = mix(s, vec3(0.17, 0.22, 0.09), green * hollow);
		ALBEDO = web_out(s * COLOR.rgb);
		ROUGHNESS = clamp(mix(ph.rough, ph.rough * 0.7, polish), 0.45, 1.0);
		SPECULAR = 0.25;
		AO = ph.ao;
		AO_LIGHT_AFFECT = 0.4;
		NORMAL = to_view(photo_surface_normal(ph.nrm, photo_bump * bump), VIEW_MATRIX);
	} else {
		vec3 col = mix(joints, stone, mix(1.0, m, fade)) * COLOR.rgb;
		// Moss creeping a little onto the stones' edges.
		col = mix(col, vec3(0.24, 0.3, 0.13) * COLOR.rgb, green * (1.0 - smoothstep(0.0, joint_width * 2.5, e)) * 0.6 * fade);
		ALBEDO = web_out(col);
		ROUGHNESS = mix(0.94, 0.62, polish * m);
		SPECULAR = 0.25;
		AO = mix(1.0, 0.6 + 0.4 * m, fade);
		if (fade > 0.01 && detail_scale > 0.5) {
			float d = 0.012;
			float h0 = surface(uv_m, fade);
			vec2 grad = vec2(surface(uv_m + vec2(d, 0.0), fade) - h0, surface(uv_m + vec2(0.0, d), fade) - h0) / d;
			NORMAL = bump_normal(grad, bump * fade, VIEW_MATRIX);
		}
	}
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.25
#include "res://assets/shaders/web_light.gdshaderinc"

// Terrain of the Troad: packed earth in the streets, dry summer grass on the
// plain, scree on the scarp. Vertex colour: R dirt/path, G grass, B rock, A wet.
// With [photo], each of the three is a photographed Poly Haven set (CC0)
// toned to the colours below and blended by its own height, so grass gives
// way to earth around the stones rather than along a soft line; without,
// procedural noise alone (the fallback when the sets are missing).
// Targets: Forward+, Mobile and Compatibility. Photographed: 9 texture
// reads a pixel on phones, 18 elsewhere (two looks against repetition).
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

#include "res://assets/shaders/coding.gdshaderinc"

#include "world_common.gdshaderinc"

uniform vec3 dirt_color : source_color = vec3(0.50, 0.40, 0.28);
uniform vec3 grass_color : source_color = vec3(0.50, 0.46, 0.24);
uniform vec3 grass_green : source_color = vec3(0.28, 0.33, 0.14);
uniform vec3 rock_color : source_color = vec3(0.56, 0.52, 0.45);
uniform float soot = 0.0;

group_uniforms photo;
uniform bool use_photo = false;
// How far each photograph's colour is moved onto the colours above (0 as taken).
uniform float photo_tone_amount : hint_range(0.0, 1.0) = 0.7;
uniform float photo_bump : hint_range(0.0, 3.0) = 1.0;
// How sharply the layers part along their own heights.
uniform float height_blend : hint_range(0.0, 1.0) = 0.6;
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grass_size = 2.0;
uniform vec3 grass_mean = vec3(0.3);
uniform sampler2D earth_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float earth_size = 4.0;
uniform vec3 earth_mean = vec3(0.3);
uniform sampler2D scree_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scree_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scree_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scree_size = 2.0;
uniform vec3 scree_mean = vec3(0.3);
group_uniforms;

// Wildflower cells per metre, and the most of them that bloom (in a meadow).
const float FLOWER_CELLS = 2.2;
const float FLOWER_SHARE = 0.16;

varying vec3 blend;

float surface(vec2 p, vec3 w, float fade) {
	float dirt = (fbm(p * 2.5) - 0.5) * 0.03 + smoothstep(0.72, 0.9, vnoise(p * 9.0)) * 0.012 * fade;
	float grass = (vnoise(p * vec2(18.0, 23.0)) - 0.5) * 0.05 * fade + (fbm(p * 1.1) - 0.5) * 0.05;
	float rock = (fbm(p * 1.7) - 0.5) * 0.14 + (vnoise(p * 12.0) - 0.5) * 0.02 * fade;
	return dirt * w.r + grass * w.g + rock * w.b;
}

void vertex() {
	WORLD_UV(VERTEX, NORMAL, MODEL_MATRIX)
	blend = COLOR.rgb;
}

void fragment() {
	vec2 p = w_pos.xz;
	float fade = detail_fade(p, 0.12);
	float far_fade = detail_fade(p, 2.0);
	vec3 w = max(blend, vec3(0.0));
	// Break up the blend borders so paths do not end in straight lines.
	float n = fbm(p * 0.35) - 0.5;
	w.r = clamp(w.r + n * 0.5, 0.0, 1.0);
	float slope = 1.0 - clamp(normalize(w_nrm).y, 0.0, 1.0);
	w.b = clamp(w.b + smoothstep(0.22, 0.5, slope), 0.0, 1.0);
	w.g = clamp(w.g * (1.0 - w.r) * (1.0 - w.b), 0.0, 1.0);
	w.r = clamp(w.r * (1.0 - w.b * 0.6), 0.0, 1.0);
	float total = max(w.r + w.g + w.b, 0.001);
	w /= total;

	float big = fbm(p * 0.045);
	vec3 dirt = web_lin(dirt_color) * (0.82 + 0.36 * fbm(p * 1.9));
	dirt = mix(dirt, dirt * vec3(0.72, 0.68, 0.62), smoothstep(0.55, 0.8, fbm(p * 0.6 + 4.0)));
	vec3 dirt_tone = dirt;
	float pebble = smoothstep(0.74, 0.9, vnoise(p * 9.0)) * fade;
	dirt = mix(dirt, web_lin(rock_color) * 0.95, pebble * 0.6);

	float patch = smoothstep(0.35, 0.7, fbm(p * 0.12 + 9.0));
	vec3 grass = mix(web_lin(grass_color), web_lin(grass_green), patch * 0.75);
	// Sun-bleached straw on the rises, a warmer, redder gold here and there.
	grass = mix(grass, web_lin(grass_color) * vec3(1.12, 1.0, 0.78), smoothstep(0.55, 0.8, fbm(p * 0.03 + 21.0)) * 0.5);
	float blades = vnoise(p * vec2(26.0, 31.0));
	// The grass's tone before its fine noise, for the photographed path.
	vec3 grass_tone = mix(grass * (0.9 + 0.2 * (big - 0.5)), dirt, smoothstep(0.7, 0.84, fbm(p * 0.21 + 31.0)) * 0.5);
	grass *= 0.72 + 0.45 * mix(0.5, blades, fade) + 0.2 * (big - 0.5);
	grass = mix(grass, dirt, smoothstep(0.62, 0.8, fbm(p * 0.9 + 2.0)) * 0.55);
	// Bare, trodden earth showing through in patches.
	grass = mix(grass, dirt * 1.04, smoothstep(0.7, 0.84, fbm(p * 0.21 + 31.0)) * 0.65);
	// Wildflowers where the grass is greenest, near enough to see: poppies,
	// asphodel and chamomile, one in a hand's-breadth cell at most.
	vec2 fp = p * FLOWER_CELLS;
	vec2 fid = floor(fp);
	vec2 fc = fid + 0.2 + 0.6 * hash22(fid + 3.1);
	float bloom = step(1.0 - FLOWER_SHARE * smoothstep(0.4, 0.72, fbm(p * 0.05 + 3.0) + patch * 0.25), hash21(fid));
	float petal = smoothstep(0.17, 0.09, length(fp - fc)) * bloom * fade;
	float kind = hash21(fid + 7.7);
	vec3 flower = mix(mix(vec3(0.72, 0.07, 0.04), vec3(0.93, 0.9, 0.84), step(0.45, kind)), vec3(0.94, 0.76, 0.18), step(0.82, kind));
	grass = mix(grass, flower, petal);

	vec3 rock = web_lin(rock_color) * (0.75 + 0.5 * fbm(p * 1.4));
	rock = mix(rock, dirt, smoothstep(0.4, 0.75, fbm(p * 0.8 + 17.0)) * 0.5);

	if (use_photo) {
		// The ground seen from above: the picture's x along +x, its y along -z.
		vec2 g = vec2(p.x, -p.y);
		Photo pg = photo(grass_albedo, grass_normal, grass_arm, g, grass_size, true);
		Photo pe = photo(earth_albedo, earth_normal, earth_arm, g, earth_size, true);
		Photo ps = photo(scree_albedo, scree_normal, scree_arm, g, scree_size, true);
		// Each layer stands as high as its picture is open (stones proud,
		// cracks low), so a thin layer shows first on its own high points.
		vec3 h = vec3(pe.ao, pg.ao, ps.ao);
		vec3 hw = w * mix(vec3(1.0), 0.15 + h, height_blend);
		hw = pow(hw, vec3(1.0 + 3.0 * height_blend));
		hw /= max(hw.r + hw.g + hw.b, 1e-4);
		// The procedural colours above give each photograph its tone.
		vec3 cg = photo_tone(pg.albedo, grass_mean, grass_tone, photo_tone_amount);
		cg = mix(cg, flower, petal);
		vec3 ce = photo_tone(pe.albedo, earth_mean, dirt_tone, photo_tone_amount);
		vec3 cs = photo_tone(ps.albedo, scree_mean, rock, photo_tone_amount);
		vec3 pcol = ce * hw.r + cg * hw.g + cs * hw.b;
		pcol *= 0.9 + 0.2 * mix(0.5, big, far_fade);
		ALBEDO = web_out(mix(pcol, vec3(0.05, 0.045, 0.04), soot * smoothstep(0.3, 0.8, fbm(p * 0.3))));
		ROUGHNESS = clamp(pe.rough * hw.r + pg.rough * hw.g + ps.rough * hw.b, 0.5, 1.0);
		SPECULAR = 0.2;
		AO = pe.ao * hw.r + pg.ao * hw.g + ps.ao * hw.b;
		AO_LIGHT_AFFECT = 0.25;
		vec2 nrm = pe.nrm * hw.r + pg.nrm * hw.g + ps.nrm * hw.b;
		vec3 wn = photo_normal_axes(nrm, photo_bump, vec3(1.0, 0.0, 0.0), vec3(0.0, 0.0, -1.0));
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	} else {
		vec3 col = dirt * w.r + grass * w.g + rock * w.b;
		col *= 0.9 + 0.2 * mix(0.5, big, far_fade);
		col = mix(col, vec3(0.05, 0.045, 0.04), soot * smoothstep(0.3, 0.8, fbm(p * 0.3)));
		ALBEDO = web_out(col);
		ROUGHNESS = 0.97;
		SPECULAR = 0.12;
		if (fade > 0.01 && detail_scale > 0.5) {
			float e = 0.03;
			float h0 = surface(p, w, fade);
			vec2 grad = vec2(surface(p + vec2(e, 0.0), w, fade) - h0, surface(p + vec2(0.0, e), w, fade) - h0) / e;
			vec3 nrm = normalize(w_nrm);
			vec3 wn = normalize(nrm - vec3(grad.x, 0.0, grad.y) * 0.9 * fade);
			NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		}
	}
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.12
#include "res://assets/shaders/web_light.gdshaderinc"

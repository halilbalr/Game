// Aegean islands: wet sand at the waterline, scrub and dry grass on the
// gentle slopes, pale limestone where it is too steep for anything to hold.
// With use_photo, grass, cliff and sand are photographed Poly Haven sets
// (CC0) toned to the colours below, the cliff read on the face itself from
// two sides; without, procedural noise alone. Targets: Forward+, Mobile and
// Compatibility; photographed, 17 texture reads a pixel (14 on phones),
// and three more where rock looks down.
shader_type spatial;

#include "res://assets/shaders/coding.gdshaderinc"

#include "world_common.gdshaderinc"

uniform vec3 sand : source_color = vec3(0.72, 0.64, 0.48);
uniform vec3 wet_sand : source_color = vec3(0.42, 0.37, 0.28);
uniform vec3 rock : source_color = vec3(0.64, 0.61, 0.55);
uniform vec3 scrub : source_color = vec3(0.30, 0.34, 0.17);
uniform vec3 grass : source_color = vec3(0.58, 0.52, 0.30);
// Ways trodden bare: the points a way runs through (x, z), how many of them
// are set, and how wide it is worn (m). See Island.track.
uniform vec2 track[12];
uniform int track_points = 0;
uniform float track_width = 1.5;
uniform vec3 earth : source_color = vec3(0.50, 0.41, 0.29);
uniform float meadow = 0.0; // 1: green and flowering (the Sirens' meadow)

group_uniforms photo;
uniform bool use_photo = false;
// How far each photograph's colour is moved onto the colours above (0 as taken).
uniform float photo_tone_amount : hint_range(0.0, 1.0) = 0.65;
uniform float photo_bump : hint_range(0.0, 3.0) = 1.0;
uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grass_size = 2.0;
uniform vec3 grass_mean = vec3(0.3);
uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cliff_size = 6.0;
uniform vec3 cliff_mean = vec3(0.3);
uniform sampler2D sand_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sand_size = 15.0;
uniform vec3 sand_mean = vec3(0.3);
group_uniforms;

// How far a way's middle is from [param p], in its own half widths.
float off_track(vec2 p) {
	float best = 1e6;
	for (int i = 0; i < track_points - 1; i++) {
		vec2 a = track[i];
		vec2 ab = track[i + 1] - a;
		vec2 d = p - a - ab * clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
		best = min(best, dot(d, d));
	}
	return sqrt(best) / track_width;
}

void vertex() {
	WORLD_UV(VERTEX, NORMAL, MODEL_MATRIX)
}

// Limestone on a face, at (across, up) [param f]. Adds its bedding joint
// strength to [param joint].
vec3 cliff(vec2 f, vec3 base, inout float joint) {
	float blocks = fbm(f * vec2(0.06, 0.18));
	float grain = fbm(f * 0.7 + 7.0);
	// Bedding: layers of limestone a few metres thick, wavering.
	float bed = sin(f.y * 0.45 + blocks * 7.0 + sin(f.y * 0.13) * 2.0);
	float j = smoothstep(0.93, 0.995, abs(bed)) * smoothstep(0.3, 0.6, grain + blocks * 0.5);
	joint += j;
	// Upright cracks between the blocks, staggered from layer to layer.
	float crack = smoothstep(0.47, 0.497, abs(fract(f.x * 0.11 + floor(f.y * 0.45 / 3.14159) * 0.37 + blocks) - 0.5));
	float speck = fbm(f * 2.6 + 3.0);
	// Rain-streaks of darker weathering hanging down from each ledge.
	float streak = smoothstep(0.55, 0.85, fbm(vec2(f.x * 0.35, f.y * 0.03) + 11.0));
	vec3 stone = base * (0.72 + 0.4 * grain) * (0.86 + 0.26 * blocks) * (0.85 + 0.3 * speck);
	stone *= 1.0 - 0.3 * j - 0.25 * crack - 0.16 * streak;
	return mix(stone, stone * vec3(1.05, 0.97, 0.86), smoothstep(0.4, 0.7, blocks));
}

// Where the one picture of rock is read for [param f] on a face: layer by
// layer, each pushed along and stretched its own way and parted from the next
// by a wavering joint, so that no great wall shows the same stones in rows.
vec2 bedded(vec2 f, float size) {
	float layer = f.y / size + (fbm(vec2(f.x * 0.045, 3.0)) - 0.5) * 1.7;
	float h = hash21(vec2(floor(layer), 17.0));
	return vec2(f.x * mix(0.72, 1.18, fract(h * 7.3)) + h * 53.0, f.y + fract(h * 31.7) * size);
}

// The same rock read [constant WIDE] times as large, for a wall seen from the
// sea: there the picture itself would come round every few metres, row upon
// row like masonry, and a stone of it is no more than a pixel or two.
const float WIDE = 7.0;
vec3 far_rock(vec2 f, float size) {
	// Leant over, so that its bedding does not lie on the near one's.
	vec2 p = vec2(f.x + 0.11 * f.y, f.y - 0.11 * f.x + 6.0 * fbm(f * 0.021 + 9.0)) / (size * WIDE);
	return web_lin(texture(cliff_albedo, vec2(p.x, -p.y)).rgb);
}

void fragment() {
	float up = normalize(w_nrm).y;
	float y = w_pos.y;
	float n = fbm(w_pos.xz * 0.08);
	float fine = fbm(w_pos.xz * 0.9 + 3.0);
	vec3 green = mix(web_lin(grass), web_lin(scrub), smoothstep(0.35, 0.65, n));
	green = mix(green, vec3(0.22, 0.4, 0.14), meadow);
	float worn = 0.0;
	if (track_points > 1) {
		// Its edges wander, and grass creeps in between the feet.
		float off = off_track(w_pos.xz + (vec2(n, fine) - 0.5) * 1.6);
		worn = smoothstep(1.25, 0.45, off + (fine - 0.5) * 0.7);
	}
	vec3 col = mix(green, web_lin(earth), worn);
	// Steep ground is bare stone, banded by its bedding.
	float steep = smoothstep(0.82, 0.62, up + (n - 0.5) * 0.2);
	// On a cliff face the ground plane's noise runs straight down the rock
	// in streaks: sample the face itself instead, once looking along x and
	// once along z, blended by which way the face turns.
	vec3 an = abs(normalize(w_nrm));
	vec2 wt = pow(an.xz, vec2(4.0));
	wt /= max(wt.x + wt.y, 1e-4);
	float joint = 0.0;
	vec3 stone = cliff(vec2(w_pos.z, y), web_lin(rock), joint) * wt.x + cliff(vec2(w_pos.x, y), web_lin(rock), joint) * wt.y;
	joint *= 0.5;
	col = mix(col, stone, steep);
	// Sand on the shore, darker where the sea wets it.
	float shore = smoothstep(2.2, 1.0, y + (n - 0.5) * 0.8);
	col = mix(col, mix(web_lin(sand), web_lin(wet_sand), smoothstep(0.9, 0.1, y)) * (0.9 + 0.2 * fine), shore * (1.0 - steep * 0.6));
	// Wildflowers in the meadow: a round head in one cell in ten, white,
	// yellow or now and then red, each with a darker eye. Far off, where a
	// cell is smaller than a pixel, a soft pale speckle in the green instead.
	if (meadow > 0.0) {
		vec2 cell = w_pos.xz * 3.0;
		vec2 id = floor(cell);
		float h = hash21(id);
		vec2 at = vec2(hash21(id + 1.7), hash21(id + 5.3)) * 0.5 + 0.25;
		float d = length(fract(cell) - at);
		vec3 petal = mix(vec3(0.95, 0.93, 0.86), vec3(0.96, 0.8, 0.28), step(0.955, h));
		petal = mix(petal, vec3(0.78, 0.16, 0.12), step(0.988, h));
		petal *= mix(0.55, 1.0, smoothstep(0.035, 0.07, d));
		float far = smoothstep(0.25, 0.8, fwidth(cell.x) + fwidth(cell.y));
		float bloom = step(0.9, h) * mix(smoothstep(0.22, 0.15, d), 0.35, far);
		col = mix(col, petal, bloom * meadow * (1.0 - steep) * (1.0 - shore));
	}
	if (use_photo) {
		// Ground from above (picture x along +x, y along -z) for grass and sand.
		vec2 g = vec2(w_pos.x, -w_pos.z);
		Photo pg = photo(grass_albedo, grass_normal, grass_arm, g, grass_size, true);
		Photo pd = photo(sand_albedo, sand_normal, sand_arm, g, sand_size, true);
		// The cliff on the face itself: looking along x (picture x along +z)
		// and along z (picture x along +x), blended as the face turns.
		Photo pa = photo(cliff_albedo, cliff_normal, cliff_arm, bedded(vec2(w_pos.z, y), cliff_size), cliff_size, false);
		Photo pb = photo(cliff_albedo, cliff_normal, cliff_arm, bedded(vec2(w_pos.x, y), cliff_size), cliff_size, false);
		vec3 cn = normalize(photo_normal_axes(pa.nrm, photo_bump, vec3(0.0, 0.0, 1.0), vec3(0.0, 1.0, 0.0)) * wt.x
			+ photo_normal_axes(pb.nrm, photo_bump, vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0)) * wt.y);
		Photo pc = photo_mix(pa, pb, wt.y);
		// What looks down (the roof of an arch, a brow) is read from below, or
		// the pictures of the faces beside it run through it in streaks.
		float under = smoothstep(-0.42, -0.68, up);
		if (up < -0.4) {
			Photo pu = photo(cliff_albedo, cliff_normal, cliff_arm, w_pos.xz, cliff_size, false);
			pc = photo_mix(pc, pu, under);
			cn = normalize(mix(cn, photo_normal_axes(pu.nrm, photo_bump, vec3(1.0, 0.0, 0.0), vec3(0.0, 0.0, 1.0)), under));
		}
		float far_off = smoothstep(14.0, 85.0, length(VERTEX));
		vec3 wide = far_rock(vec2(w_pos.z, y), cliff_size) * wt.x + far_rock(vec2(w_pos.x, y), cliff_size) * wt.y;
		// (Darker than in the near picture where it is dark: a wide crack.)
		pc.albedo = mix(pc.albedo, mix(cliff_mean, pc.albedo, 0.3) * mix(vec3(1.0), wide / cliff_mean, 1.15), far_off);
		cn = normalize(mix(cn, normalize(w_nrm), 0.72 * far_off));
		vec3 gn = photo_normal_axes(pg.nrm, photo_bump, vec3(1.0, 0.0, 0.0), vec3(0.0, 0.0, -1.0));
		vec3 dn = photo_normal_axes(pd.nrm, photo_bump, vec3(1.0, 0.0, 0.0), vec3(0.0, 0.0, -1.0));
		vec3 cg = photo_tone(pg.albedo, grass_mean, green, photo_tone_amount);
		// Trodden earth: the turf's own picture, dry, pale and flattened.
		cg = mix(cg, web_lin(earth) * (0.75 + 0.5 * dot(pd.albedo / sand_mean, vec3(0.333))) * 0.85, worn);
		gn = normalize(mix(gn, mix(dn, vec3(0.0, 1.0, 0.0), 0.4), worn));
		vec3 cc = photo_tone(pc.albedo, cliff_mean, web_lin(rock) * (0.86 + 0.26 * fbm(vec2(w_pos.x + w_pos.z, y) * 0.06)), photo_tone_amount);
		// What no one picture of rock can show: rain that has run black down the
		// face from the ledges, iron bled out in ochre, and paler falls.
		vec2 face = vec2(w_pos.x + w_pos.z, y);
		float run = smoothstep(0.5, 0.8, fbm(vec2(face.x * 0.35, y * 0.03) + 11.0)) * (0.55 + 0.45 * fbm(face * vec2(1.1, 0.12)));
		cc *= mix(vec3(1.0), vec3(0.50, 0.49, 0.50), run);
		cc *= mix(vec3(1.0), vec3(1.12, 0.86, 0.62), smoothstep(0.52, 0.74, fbm(face * vec2(0.055, 0.09) + 31.0)) * 0.75);
		cc *= 0.82 + 0.4 * fbm(face * 0.045 + 5.0);
		vec3 cd = photo_tone(pd.albedo, sand_mean, mix(web_lin(sand), web_lin(wet_sand), smoothstep(0.9, 0.1, y)), photo_tone_amount);
		// Grass, then cliff over it where steep, then sand on the shore.
		float sh = shore * (1.0 - steep * 0.6);
		vec3 c = mix(mix(cg, cc, steep), cd, sh);
		if (meadow > 0.0) {
			vec2 cell = w_pos.xz * 3.0;
			vec2 id = floor(cell);
			float h = hash21(id);
			vec2 at = vec2(hash21(id + 1.7), hash21(id + 5.3)) * 0.5 + 0.25;
			float d = length(fract(cell) - at);
			vec3 petal = mix(vec3(0.95, 0.93, 0.86), vec3(0.96, 0.8, 0.28), step(0.955, h));
			petal = mix(petal, vec3(0.78, 0.16, 0.12), step(0.988, h));
			petal *= mix(0.55, 1.0, smoothstep(0.035, 0.07, d));
			float far = smoothstep(0.25, 0.8, fwidth(cell.x) + fwidth(cell.y));
			float bloom = step(0.9, h) * mix(smoothstep(0.22, 0.15, d), 0.35, far);
			c = mix(c, petal, bloom * meadow * (1.0 - steep) * (1.0 - shore));
		}
		// (The rock of a hole goes dark with its depth: see Island.den.)
		ALBEDO = web_out(c * COLOR.rgb);
		float wet = sh * smoothstep(0.9, 0.0, y);
		ROUGHNESS = mix(mix(mix(pg.rough, pc.rough, steep), pd.rough, sh), 0.35, wet);
		AO = mix(mix(pg.ao, pc.ao, steep), pd.ao, sh);
		AO_LIGHT_AFFECT = 0.3;
		vec3 wn = normalize(mix(mix(gn, cn, steep), dn, sh));
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	} else {
		ALBEDO = web_out(col * COLOR.rgb * mix(0.85 + 0.25 * fine, 1.0, steep));
		ROUGHNESS = mix(0.95, 0.6, shore * smoothstep(0.9, 0.0, y));
		if (detail_scale > 0.5) {
			float e = 0.15;
			float h0 = fbm(uv_m * 1.3);
			vec2 g = vec2(fbm((uv_m + vec2(e, 0.0)) * 1.3) - h0, fbm((uv_m + vec2(0.0, e)) * 1.3) - h0) / e;
			// The ground's bump is projected per vertex and smears on a curved
			// cliff: there, only the ledges where the bedding joints cut back.
			g = g * (1.0 - steep) + vec2(0.0, -0.8 * joint) * steep;
			NORMAL = bump_normal(g, 0.35 * (0.4 + steep), VIEW_MATRIX);
		}
	}
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.3
#include "res://assets/shaders/web_light.gdshaderinc"

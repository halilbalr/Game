// The look of a tree's bark, for bark.gdshader and, under the axe,
// bark_cut.gdshader (FELLED).
#include "res://assets/shaders/coding.gdshaderinc"
#include "world_common.gdshaderinc"
#include "photo_set.gdshaderinc"

uniform vec3 lichen : source_color = vec3(0.42, 0.44, 0.33);

varying vec3 stands;

#ifdef FELLED
// Where the axe has opened it (Felling), in the mesh's own space: the trunk's
// middle at that height, the way out of the wedge (x, z), how far out from the
// middle its bottom lies, and how wide it gapes for each metre outward (half).
uniform vec3 cut_at = vec3(0.0);
uniform vec2 cut_way = vec2(0.0, 1.0);
uniform float cut_deep = 0.0;
uniform float cut_open = 0.0;
// Parted: 1 only what is above the cut, -1 only what is below, 0 all of it.
uniform float cut_part = 0.0;

varying vec3 own;
#endif

void vertex() {
	stands = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef FELLED
	own = VERTEX;
#endif
	w_nrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
#ifdef FELLED
	vec3 off = own - cut_at;
	float gape = max(cut_open * (dot(off.xz, cut_way) - cut_deep), 0.0);
	if (cut_part == 0.0 ? abs(off.y) < gape : off.y * cut_part < gape) {
		discard;
	}
#endif
	vec3 col = COLOR.rgb;
	float mottled = fbm(stands.xz * 1.7 + stands.y * 1.3);
	if (use_photo) {
		vec2 st = vec2(UV.x, -UV.y) / photo_size;
		vec3 alb = web_lin(texture(photo_albedo, st).rgb);
		vec3 m = texture(photo_arm, st).rgb;
		col = photo_tone(alb, photo_mean, col, photo_tone_amount);
		NORMAL_MAP = texture(photo_normal, st).rgb;
		NORMAL_MAP_DEPTH = photo_bump * 1.5;
		ROUGHNESS = clamp(m.g, 0.6, 1.0);
		AO = m.r * COLOR.a;
	} else {
		float furrow = abs(fract(UV.x * 9.0 + fbm(vec2(UV.x * 3.0, UV.y * 0.8)) * 3.0) - 0.5) * 2.0;
		col *= 0.55 + 0.6 * smoothstep(0.1, 0.6, furrow);
		ROUGHNESS = 0.92;
		AO = COLOR.a;
	}
	col *= 0.8 + 0.4 * mottled;
	float grey = smoothstep(0.55, 0.75, mottled) * smoothstep(-0.2, 0.7, -w_nrm.z + 0.4 * w_nrm.y);
	col = mix(col, web_lin(lichen) * (0.5 + 0.9 * mottled), grey * 0.5);
	ALBEDO = web_out(col);
	AO_LIGHT_AFFECT = 0.5;
	SPECULAR = 0.2;
}

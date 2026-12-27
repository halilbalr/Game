// The bark of a tree (Tree): a photographed one (Poly Haven, CC0) toned to its
// kind, wound round trunk and limbs by the mesh's own coordinates in metres;
// deeper furrows toward the foot, lichen on the side away from the sun.
shader_type spatial;
render_mode cull_back;

#include "res://assets/shaders/coding.gdshaderinc"
#include "world_common.gdshaderinc"
#include "photo_set.gdshaderinc"

uniform vec3 lichen : source_color = vec3(0.42, 0.44, 0.33);

varying vec3 stands;

void vertex() {
	stands = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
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

#define WEB_LIGHT
#define WEB_SPECULAR 0.2
#include "res://assets/shaders/web_light.gdshaderinc"

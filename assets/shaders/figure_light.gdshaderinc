// How light falls on a figure, skin and cloth alike (figure.gdshader and
// garment.gdshader): in two broad tones with a soft step between. The shader
// that includes this has: uniform float stylize, translucent; varying float
// v_sheen, v_skin, v_hair, v_wet.

#include "res://assets/shaders/web_light.gdshaderinc"

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Two broad tones with a soft step between, and a little light wrapping
	// round into the shade so it never goes dead.
	float band = smoothstep(-0.04, 0.22, ndl);
	float wrap = clamp((ndl + 0.45) / 1.45, 0.0, 1.0);
	float d = mix(max(ndl, 0.0), band * 0.78 + wrap * 0.22, stylize);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	// The highlight: a soft-edged spot on smooth things, none on rough.
	vec3 h = normalize(LIGHT + VIEW);
	float shine = pow(max(dot(NORMAL, h), 0.0), mix(80.0, 8.0, ROUGHNESS));
	// (Hair takes it soft and spread along the locks, in its own colour.)
	float spot = mix(shine, smoothstep(0.3, 0.8, shine), stylize * (1.0 - v_hair));
	SPECULAR_LIGHT += mix(vec3(1.0), min(ALBEDO * 5.0 + 0.12, vec3(1.0)) * 1.4, v_hair) * spot * (1.0 - ROUGHNESS) * 0.22 * ATTENUATION * LIGHT_COLOR / PI;
	// Water on the eye and in tears: a small hard glint of every light.
	SPECULAR_LIGHT += v_wet * smoothstep(0.25, 0.6, pow(max(dot(NORMAL, h), 0.0), 90.0)) * 1.3 * min(ATTENUATION, 1.0) * LIGHT_COLOR / PI;
	// The rim: an edge of light on the silhouette where the light reaches it.
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += edge * (0.12 * stylize + v_sheen) * smoothstep(-0.3, 0.3, ndl) * ATTENUATION * LIGHT_COLOR / PI;
	// Skin: light scattered under the surface comes out warm and red where
	// the light gives way to shade, as on a living face, never grey.
	float scatter = v_skin * smoothstep(-0.3, 0.05, ndl) * (1.0 - smoothstep(0.05, 0.4, ndl));
	DIFFUSE_LIGHT += vec3(0.55, 0.16, 0.07) * scatter * 0.6 * ATTENUATION * LIGHT_COLOR / PI;
	// Light through cloth from behind.
	DIFFUSE_LIGHT += ALBEDO * translucent * clamp(-ndl, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	WEB_SUN_APART
}

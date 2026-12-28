// A single great stone that is moved: the stone across the Cyclops' door, the
// crags he throws. The mountains' photographed limestone (Poly Haven, CC0)
// laid on it from its own three sides and in its own frame, so that it goes
// with the stone as it rolls and flies and does not swim over it.
//
// Targets every renderer (Forward+, Mobile, Compatibility): nine texture reads
// a pixel, no loops; without the photograph, procedural noise alone.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

#include "world_common.gdshaderinc"

uniform vec3 rock : source_color = vec3(0.60, 0.56, 0.49);
// How sharply one side's picture gives way to the next's.
uniform float seam_sharpness : hint_range(1.0, 16.0) = 6.0;

group_uniforms photo;
uniform bool use_photo = false;
uniform float photo_tone_amount : hint_range(0.0, 1.0) = 0.6;
uniform float photo_bump : hint_range(0.0, 3.0) = 1.0;
uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cliff_size = 6.0;
uniform vec3 cliff_mean = vec3(0.3);
group_uniforms;

// The point in the stone's own frame, in metres, and which way it faces there.
varying vec3 own_pos;
varying vec3 own_nrm;

void vertex() {
	WORLD_UV(VERTEX, NORMAL, MODEL_MATRIX)
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	own_pos = VERTEX * size;
	own_nrm = NORMAL / size;
}

void fragment() {
	vec3 ax = normalize(MODEL_MATRIX[0].xyz);
	vec3 ay = normalize(MODEL_MATRIX[1].xyz);
	vec3 az = normalize(MODEL_MATRIX[2].xyz);
	vec3 share = pow(abs(normalize(own_nrm)), vec3(seam_sharpness));
	share /= share.x + share.y + share.z;
	float broad = fbm(own_pos.xy * 0.35 + own_pos.z * 0.21);
	float fine = fbm(own_pos.zy * 1.7 + own_pos.x * 1.1);
	vec3 stone = web_lin(rock) * (0.74 + 0.5 * broad);
	float rough = 0.92;
	if (use_photo) {
		Photo px = photo(cliff_albedo, cliff_normal, cliff_arm, own_pos.zy, cliff_size, false);
		Photo py = photo(cliff_albedo, cliff_normal, cliff_arm, own_pos.xz + 1.7, cliff_size, false);
		Photo pz = photo(cliff_albedo, cliff_normal, cliff_arm, own_pos.xy + 3.1, cliff_size, false);
		vec3 albedo = px.albedo * share.x + py.albedo * share.y + pz.albedo * share.z;
		stone = photo_tone(albedo, cliff_mean, stone, photo_tone_amount);
		rough = px.rough * share.x + py.rough * share.y + pz.rough * share.z;
		AO = px.ao * share.x + py.ao * share.y + pz.ao * share.z;
		AO_LIGHT_AFFECT = 0.35;
		vec3 wn = photo_normal_axes(px.nrm, photo_bump, az, ay) * share.x
			+ photo_normal_axes(py.nrm, photo_bump, ax, az) * share.y
			+ photo_normal_axes(pz.nrm, photo_bump, ax, ay) * share.z;
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn), 0.0)).xyz);
	} else {
		stone *= 0.7 + 0.6 * fine;
	}
	// Weather has blackened it in patches and bled iron out of it.
	stone *= mix(vec3(1.0), vec3(0.62, 0.6, 0.6), smoothstep(0.55, 0.75, broad) * 0.8);
	stone *= mix(vec3(1.0), vec3(1.1, 0.9, 0.7), smoothstep(0.5, 0.72, fine) * 0.5);
	ALBEDO = web_out(stone);
	ROUGHNESS = clamp(rough, 0.6, 1.0);
	SPECULAR = 0.3;
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.3
#include "res://assets/shaders/web_light.gdshaderinc"

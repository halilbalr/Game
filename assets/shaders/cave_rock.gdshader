// The rock within a round cave: photographed limestone laid round its walls as
// they run, flat across the roof and whatever ledge looks up or down, and
// through the sides of what stands out of the wall, so that nothing smears it;
// dark with soot above and with the flocks' grease below, and wet where water
// comes down it.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

#include "world_common.gdshaderinc"

uniform vec3 rock : source_color = vec3(0.56, 0.51, 0.44);
uniform float floor_y = 0.0; // the cave's floor, in the world
uniform float roof = 9.0; // metres over it where the soot is thickest
uniform vec2 middle = vec2(0.0); // the cave's middle, in the world (x, z)
uniform float height = 10.5;

group_uniforms photo;
uniform bool use_photo = false;
uniform float photo_tone_amount : hint_range(0.0, 1.0) = 0.75;
uniform float photo_bump : hint_range(0.0, 3.0) = 1.3;
uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cliff_size = 6.0;
uniform vec3 cliff_mean = vec3(0.3);
group_uniforms;

void vertex() {
	WORLD_UV(VERTEX, NORMAL, MODEL_MATRIX)
}

void fragment() {
	float y = w_pos.y - floor_y;
	// Round the wall from the back of the cave, whose join is in the doorway.
	vec2 out_ = w_pos.xz - middle;
	float round_ = atan(-out_.x, -out_.y);
	float turns = floor(6.28318 * 13.0 / cliff_size);
	vec2 wall = vec2(round_ / 6.28318 * turns * cliff_size, height * asin(clamp(y / height, 0.0, 1.0)));
	vec3 along = normalize(vec3(-out_.y, 0.0, out_.x));
	vec3 facing = normalize(w_nrm);
	float over = smoothstep(0.52, 0.76, abs(facing.y));
	float aside = smoothstep(0.55, 0.8, abs(dot(facing, along))) * (1.0 - over);
	float broad = fbm(vec2(w_pos.x + w_pos.z * 0.7, y * 1.3 - w_pos.z * 0.4) * 0.22);
	vec3 stone = web_lin(rock) * COLOR.rgb * (0.72 + 0.5 * broad);
	float rough = 0.9;
	if (use_photo) {
		Photo pw = photo(cliff_albedo, cliff_normal, cliff_arm, wall, cliff_size, false);
		Photo pr = photo(cliff_albedo, cliff_normal, cliff_arm, vec2(w_pos.x, -w_pos.z), cliff_size, false);
		Photo p = photo_mix(pw, pr, over);
		vec3 wn = photo_normal_axes(pw.nrm, photo_bump, along, vec3(0.0, 1.0, 0.0)) * (1.0 - over)
			+ photo_normal_axes(pr.nrm, photo_bump, vec3(1.0, 0.0, 0.0), vec3(0.0, 0.0, -1.0)) * over;
		// (On a phone the sides of a bulge are drawn as the wall is.)
		if (detail_scale > 0.5) {
			Photo ps = photo(cliff_albedo, cliff_normal, cliff_arm, vec2(length(out_), y), cliff_size, false);
			p = photo_mix(p, ps, aside);
			wn = mix(wn, photo_normal_axes(ps.nrm, photo_bump, normalize(vec3(out_.x, 0.0, out_.y)), vec3(0.0, 1.0, 0.0)), aside);
		}
		stone = photo_tone(p.albedo, cliff_mean, stone, photo_tone_amount);
		rough = p.rough;
		AO = p.ao;
		AO_LIGHT_AFFECT = 0.55;
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn), 0.0)).xyz);
	}
	float soot = smoothstep(0.35, 1.0, y / roof + (broad - 0.5) * 0.5);
	stone = mix(stone, stone * vec3(0.16, 0.14, 0.13), soot * 0.85);
	float rubbed = smoothstep(1.5, 0.2, y + (broad - 0.5) * 0.9);
	stone = mix(stone, stone * vec3(0.42, 0.36, 0.3), rubbed * 0.7);
	float seep = smoothstep(0.62, 0.82, fbm(vec2((w_pos.x + w_pos.z) * 0.42, y * 0.05) + 5.0)) * (1.0 - soot * 0.5);
	stone *= 1.0 - 0.45 * seep;
	ALBEDO = web_out(stone);
	ROUGHNESS = mix(clamp(rough, 0.6, 1.0), 0.32, seep * 0.8);
	SPECULAR = mix(0.25, 0.5, seep);
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.3
#include "res://assets/shaders/web_light.gdshaderinc"

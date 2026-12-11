// One photographed Poly Haven set (CC0) for a whole material: included by
// the architectural shaders after world_common.gdshaderinc. Mats sets these
// from assets/polyhaven/sets.json (Mats.photo_params); with use_photo off the
// shader draws its procedural surface alone.

group_uniforms photo;
uniform bool use_photo = false;
uniform sampler2D photo_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D photo_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D photo_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// Metres one repeat of the picture covers, and its mean colour (linear).
uniform float photo_size = 2.0;
uniform vec3 photo_mean = vec3(0.3);
// How far the picture's colour is moved onto the material's own (0 as taken).
uniform float photo_tone_amount : hint_range(0.0, 1.0) = 0.6;
// How much steeper than the picture's relief the surface is drawn.
uniform float photo_bump : hint_range(0.0, 3.0) = 1.0;
group_uniforms;

// The view-space normal for a world normal.
vec3 to_view(vec3 wn, mat4 view) {
	return normalize((view * vec4(wn, 0.0)).xyz);
}

// [base] (a world normal) bent further by a height-field gradient in metres.
vec3 bump_on(vec3 base, vec2 grad, float strength) {
	vec3 t = normalize(w_udir - base * dot(w_udir, base));
	vec3 b = normalize(w_vdir - base * dot(w_vdir, base));
	return normalize(base - strength * (grad.x * t + grad.y * b));
}

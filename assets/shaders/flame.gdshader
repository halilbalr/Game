// A tongue of flame (Fire): one upright quad a particle. Noise streams up it
// and eats it into licks, more the higher and the older it is; the heart is
// yellow-white, the body orange, the ragged edge red. Laid over what is
// behind it, not added, so that it keeps its colour against a bright sky.
// (Premultiplied alpha would do both; in 4.6 the browser's renderer does
// not compile it.)
// Drawn by GPUParticles3D: COLOR is the particle's colour over its life,
// INSTANCE_CUSTOM.y how much of that life is spent.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://assets/shaders/coding.gdshaderinc"

group_uniforms shape;
// Tileable noise; r is read.
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
// How fast the noise streams up the flame, in its own heights a second.
uniform float rise : hint_range(0.0, 4.0) = 1.25;
// How deeply the noise eats into it.
uniform float ragged : hint_range(0.0, 3.0) = 1.5;
group_uniforms;

group_uniforms heat;
uniform vec3 heart_color : source_color = vec3(1.0, 0.74, 0.3);
uniform vec3 edge_color : source_color = vec3(0.78, 0.13, 0.02);
// Brightness over white, which the glow takes up.
uniform float brightness : hint_range(0.0, 8.0) = 1.35;
// How thick it is: 1 hides what is behind it.
uniform float cover : hint_range(0.0, 1.0) = 0.9;
group_uniforms;

varying float age;
varying vec2 own;
// How much finer the noise is on a great flame than on a torch's.
varying float finer;

void vertex() {
	age = INSTANCE_CUSTOM.y;
	// Each particle reads its own part of the noise.
	own = vec2(fract(float(INSTANCE_ID) * 0.617), fract(float(INSTANCE_ID) * 0.381));
	// Turned to the eye about the upright only, so that a flame stands.
	vec3 toward = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	toward.y *= 0.35;
	vec3 z = normalize(toward);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	vec3 y = cross(z, x);
	float size = length(MODEL_MATRIX[1].xyz);
	finer = clamp(0.8 + size * 0.35, 1.0, 2.2);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x * size, 0.0), vec4(y * size, 0.0), vec4(z * size, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float up = 1.0 - UV.y;
	float across = UV.x * 2.0 - 1.0;
	float slow = texture(noise_tex, vec2(UV.x * 0.4, UV.y * 0.35) * finer + vec2(0.0, TIME * rise * 0.35) + own).r;
	float fine = texture(noise_tex, vec2(UV.x * 1.1, UV.y * 0.55) * finer + vec2(0.0, TIME * rise * 0.8) + own.yx).r;
	// It sways, more the higher it stands.
	across += (slow - 0.5) * 1.5 * up;
	// Soft at the foot, narrowing upward: a shape with no edge of its own.
	float body = exp(-across * across * mix(4.5, 16.0, up)) * smoothstep(0.0, 0.3, up) * (1.0 - up * up * 0.75);
	float eaten = body - (slow * 0.45 + fine * 0.75) * ragged * (0.16 + 0.5 * up + 0.35 * age);
	// It is born and dies by being eaten, never by fading: a pale flame is no flame.
	eaten -= (1.0 - COLOR.a) * 0.42;
	float a = smoothstep(0.0, 0.34, eaten) * smoothstep(0.0, 0.1, COLOR.a);
	float heart = smoothstep(0.25, 0.8, eaten + (0.5 - fine) * 0.5) * (1.0 - age);
	vec3 hue = mix(web_lin(edge_color), COLOR.rgb * vec3(1.0, 0.72, 0.5), smoothstep(0.05, 0.5, eaten));
	ALBEDO = web_out(mix(hue, web_lin(heart_color), heart) * brightness);
	ALPHA = a * cover;
}

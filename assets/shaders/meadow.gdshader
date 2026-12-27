// The grass underfoot (Meadow): one carpet of tufts that goes wherever the
// eye goes. Each tuft has a fixed place in a square that repeats across the
// plain, so a tuft passed on one side is the same that comes in, unseen, at
// the far edge on the other; nothing is moved or uploaded as the hero walks.
// [field] says how high the ground is and how much grows on it.
// Targets: Forward+, Mobile and Compatibility. Cost: vertex work only, eight
// texel fetches a vertex (none in a loop); no texture is read per pixel.
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;

#include "res://assets/shaders/coding.gdshaderinc"

#include "foliage_sway.gdshaderinc"

group_uniforms place;
uniform sampler2D field : filter_nearest, repeat_disable; // r height (m), g how much grass (0 to 1)
uniform vec4 field_rect = vec4(0.0, 0.0, 1.0, 1.0);        // its corner (x, z) and metres per texel (z, w)
uniform float square = 48.0;                                // side of the square that repeats (m)

group_uniforms surface;
uniform vec3 dry : source_color = vec3(0.62, 0.53, 0.30);
uniform vec3 green : source_color = vec3(0.36, 0.42, 0.17);
uniform float shine_through = 0.4;

varying vec3 v_col;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// The field at a point of the plain, between its four nearest samples (by
// hand: phones cannot filter textures of this precision).
vec2 field_at(vec2 at) {
	vec2 t = (at - field_rect.xy) / field_rect.zw;
	ivec2 size = textureSize(field, 0);
	vec2 inside = clamp(t, vec2(0.0), vec2(size) - 1.001);
	ivec2 i = ivec2(floor(inside));
	vec2 f = inside - floor(inside);
	vec2 v = mix(mix(texelFetch(field, i, 0).rg, texelFetch(field, i + ivec2(1, 0), 0).rg, f.x),
		mix(texelFetch(field, i + ivec2(0, 1), 0).rg, texelFetch(field, i + ivec2(1, 1), 0).rg, f.x), f.y);
	v.y *= step(distance(t, inside), 0.01);
	return v;
}

void vertex() {
	vec2 home = MODEL_MATRIX[3].xz;
	vec2 eye = CAMERA_POSITION_WORLD.xz;
	vec2 at = home + square * floor((eye - home) / square + 0.5);
	vec2 here = field_at(at);
	float luck = hash(home * 0.37);
	float patch = soft(at * 0.09);
	// How tall: by the ground, in patches, dying away toward the edge.
	float edge = 1.0 - smoothstep(square * 0.34, square * 0.49, distance(at, eye));
	float thick = sqrt(here.y);
	float grows = step(luck, thick * (0.25 + 1.25 * patch)) * edge;
	float tall = (0.55 + 1.15 * patch * thick) * (0.7 + 0.6 * hash(home + 3.1)) * grows;
	vec3 local = mat3(MODEL_MATRIX) * VERTEX * vec3(0.4 + 0.6 * tall, tall, 0.4 + 0.6 * tall);
	vec3 root = vec3(at.x, here.x - 0.02, at.y);
	vec3 p = root + local;
	vec3 up = vec3(0.0, 1.0, 0.0);
	sway(root, local.x, p, up);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = mat3(VIEW_MATRIX) * up;
	float tip = UV.y;
	v_col = mix(web_lin(dry), web_lin(green), clamp(patch * 1.5 - 0.55 + 0.4 * (hash(home + 7.7) - 0.5), 0.0, 1.0)) * mix(0.5, 1.12, tip) * (0.85 + 0.3 * luck);
}

void fragment() {
	ALBEDO = web_out(v_col);
	ROUGHNESS = 0.88;
	SPECULAR = 0.2;
	BACKLIGHT = v_col * shine_through;
	// Lit from above on both faces: a blade has no dark side at this size.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.2
#include "res://assets/shaders/web_light.gdshaderinc"

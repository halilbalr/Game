// Wool or shaggy hair on a hide, as shells: the same surface drawn again and
// again a little farther out (see Fur), each time only where a lock still
// reaches. Locks lie along the way of the fall and part where the hide folds.
shader_type spatial;
render_mode cull_disabled;

#include "res://assets/shaders/coding.gdshaderinc"

uniform vec3 wool = vec3(0.7, 0.64, 0.52); // sRGB
uniform vec3 root = vec3(0.3, 0.23, 0.16); // sRGB: dirt and shadow at the skin
uniform float shell : hint_range(0.0, 1.0) = 0.0;
uniform float long_hair = 0.035; // metres
uniform float lock_size = 0.016; // metres across a lock
uniform vec3 fall = vec3(0.0, -0.6, 0.0); // how it lies, in the body's space
// 0: by its place on the body (garments: CUSTOM0); 1: by its place in the mesh.
uniform bool by_place = false;

instance uniform vec4 blown : instance_index(0) = vec4(1.2, 0.0, 0.5, 0.0);

varying vec3 at;

float h3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// Distance to the nearest lock's middle (x) and that lock's own number (y).
vec2 lock_at(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float near = 9.0;
	float id = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1)) + step(0.5, f) - 1.0;
		float h = h3(i + c);
		vec3 d = c + 0.25 + 0.5 * vec3(h, fract(h * 17.3), fract(h * 71.7)) - f;
		float r = dot(d, d);
		if (r < near) {
			near = r;
			id = h;
		}
	}
	return vec2(sqrt(near), id);
}

void vertex() {
	at = by_place ? VERTEX : CUSTOM0.xyz;
	float up = shell * long_hair;
	vec3 lie = fall * shell * shell * long_hair;
	float stir = sin(TIME * 2.3 + at.x * 19.0 + at.y * 13.0) * 0.06 * min(length(blown.xyz), 5.0);
	VERTEX += NORMAL * up + lie + vec3(stir, 0.0, stir * 0.6) * shell * shell * long_hair;
}

void fragment() {
	// Locks hang longer than wide.
	vec3 p = at * vec3(1.0, 0.62, 1.0) / lock_size;
	vec2 big = lock_at(p);
	vec2 strand = lock_at(p * 3.7 + 11.0);
	float reach = 0.45 + 0.55 * fract(big.y * 7.7);
	float body = 1.0 - big.x * 1.15;
	float hair = body * 0.62 + (1.0 - strand.x) * 0.5;
	if (shell > 0.0 && hair < 0.3 + 0.62 * shell / reach) {
		discard;
	}
	vec3 tip = pow(wool, vec3(2.2)) * (0.72 + 0.5 * fract(big.y * 13.1)) * (0.85 + 0.3 * strand.y);
	vec3 deep = pow(root, vec3(2.2));
	ALBEDO = web_out(mix(deep, tip, smoothstep(0.0, 0.75, shell)));
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	BACKLIGHT = tip * 0.25 * shell;
	AO = mix(0.35, 1.0, shell);
	AO_LIGHT_AFFECT = 0.5;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.2
#include "res://assets/shaders/web_light.gdshaderinc"

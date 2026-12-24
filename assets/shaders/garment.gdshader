// The cloth of a tunic or a robe (see Garment): dyed, bordered at hem, cuffs
// and neck with a woven key, darker in its folds, the threads lying as they
// were woven. About 5 noise lookups on a desktop, 2 on a phone.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 cloth_tint = vec3(0.8, 0.75, 0.65); // sRGB
uniform vec3 trim_tint = vec3(0.45, 0.12, 0.1);
// The border: 0 a plain hem, 1 a key, 2 teeth.
uniform int border = 1;
// 1 on desktops; 0 on phones, where the threads and fine creases are dropped.
uniform float detail_scale = 1.0;
uniform float stylize = 1.0;
uniform float translucent = 0.3;

// The air it feels, and the blood on it: as in figure.gdshader.
instance uniform vec4 blown : instance_index(0) = vec4(1.2, 0.0, 0.5, 0.0);
instance uniform vec4 stain : instance_index(1) = vec4(0.0);

varying vec3 rest;    // its place on the body, from the spine's joint (m)
varying float v_fold; // -1 on a ridge, 1 deep in a fold
varying float v_sheen;
varying float v_skin;
varying float v_hair;
varying float v_wet;

float h3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), u.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), u.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}

// The running key, six threads long and five high: which are dyed.
float key(vec2 p) {
	int x = int(floor(fract(p.x) * 6.0));
	int y = int(floor(clamp(p.y, 0.0, 0.999) * 5.0));
	int row = y == 0 ? 63 : y == 1 ? 1 : y == 2 ? 29 : y == 3 ? 17 : 31;
	return float((row >> x) & 1);
}

void vertex() {
	rest = CUSTOM0.xyz;
	v_fold = CUSTOM0.w;
	// The hem stirs in the air.
	float free = smoothstep(0.2, 0.0, UV2.x);
	float gale = min(length(blown.xyz), 6.0);
	VERTEX += NORMAL * sin(TIME * (2.0 + gale) + UV.x * 23.0 + rest.z * 9.0) * (0.0012 + 0.0011 * gale) * free;
}

void fragment() {
	vec3 col = pow(cloth_tint, vec3(2.2));
	vec3 trim = pow(trim_tint, vec3(2.2));
	// Its borders: a band at the very edge, a line, and the pattern between.
	bool at_hem = UV2.x < UV2.y;
	float e = min(UV2.x, UV2.y);
	float along = at_hem ? UV.x : UV.y + UV.x;
	float soft = max(fwidth(e), 0.0004);
	float wide = at_hem ? 1.0 : 0.62;
	float band = 1.0 - smoothstep(0.009 * wide - soft, 0.009 * wide + soft, e);
	float line = smoothstep(soft, 0.0, abs(e - 0.047 * wide) - 0.0022);
	float dyed = max(band, line);
	float h = 0.026 * wide;
	float up = (e - 0.0145 * wide) / h;
	if (border > 0 && up > 0.0 && up < 1.0) {
		float mark = border == 1 ? key(vec2(along / h * 0.83, up)) : step(up, 1.0 - abs(fract(along / h) * 2.0 - 1.0));
		// Far off the pattern runs together into one tone.
		dyed = max(dyed, mix(mark, 0.55, smoothstep(0.12, 0.3, fwidth(along) / h)));
	}
	col = mix(col, trim, dyed * 0.94);
	// Wool takes the dye unevenly; the sun and wear fade it.
	float broad = n3(rest * 7.0 + 3.0);
	col *= 0.9 + 0.2 * broad;
	// Folds: dark in the hollows, bleached on the ridges.
	float deep = clamp(v_fold, 0.0, 1.0);
	col *= 1.0 - 0.45 * deep;
	col *= 1.0 + 0.1 * clamp(-v_fold, 0.0, 1.0);
	if (detail_scale > 0.5) {
		float fw = max(fwidth(UV.x), fwidth(UV.y)) * 1100.0;
		float fade = clamp(1.5 - fw, 0.0, 1.0);
		vec2 w = sin(UV * 1100.0);
		col *= 1.0 + 0.13 * w.x * w.y * fade;
		// Slubs in the yarn, and the fine creases it was folded and sat into.
		float slub = n3(vec3(UV.x * 420.0, UV.y * 26.0, 1.0)) - 0.5;
		col *= 1.0 + 0.12 * slub;
		float crease = n3(vec3(UV.x * 75.0 + broad * 3.0, UV.y * 17.0, rest.z * 8.0)) - 0.5;
		vec3 across = normalize(cross(NORMAL, (VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) + vec3(1e-4));
		NORMAL = normalize(NORMAL + across * crease * 0.34);
	}
	float rough = 0.93;
	if (stain.w > 0.0) {
		float runs = n3(rest * vec3(58.0, 15.0, 58.0)) * 0.6 + n3(rest * vec3(150.0, 85.0, 150.0)) * 0.4;
		float b = smoothstep(0.0, 0.2, runs - 0.36 - 0.42 * distance(rest, stain.xyz) / stain.w);
		col = mix(col, mix(vec3(0.14, 0.008, 0.006), vec3(0.03, 0.002, 0.002), b), min(b * 1.8, 0.94));
		rough = mix(rough, 0.45, b);
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		// Inside it is dark.
		col *= 0.55;
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)) : col;
	ROUGHNESS = rough;
	SPECULAR = 0.2;
	AO = 1.0 - 0.6 * deep;
	AO_LIGHT_AFFECT = 0.35;
	v_sheen = 0.06;
	v_skin = 0.0;
	v_hair = 0.0;
	v_wet = 0.0;
}

#include "res://assets/shaders/figure_light.gdshaderinc"

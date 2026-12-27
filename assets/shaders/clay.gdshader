// Fired clay thrown on a wheel (Pottery): the potter's finger lines, a body
// speckled with grit, dark slip painted on with a brush that ran dry, and the
// dust of the ground at its foot. No texture reads.
shader_type spatial;

#include "res://assets/shaders/coding.gdshaderinc"

uniform vec3 body : source_color = vec3(0.70, 0.45, 0.29);
uniform vec3 slip : source_color = vec3(0.20, 0.10, 0.07);
uniform vec3 dust : source_color = vec3(0.58, 0.49, 0.36);
// 0 plain, 1 bands, 2 bands with a wave running round the shoulder, 3 rope
// pattern (a great storage jar).
uniform int painted = 1;

varying vec3 at;
varying float turned;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
	// Each pot a firing of its own.
	vec3 o = MODEL_MATRIX[3].xyz;
	turned = h2(o.xz * 3.7);
}

void fragment() {
	// UV: once round (x), foot to lip (y). A handle has x past 1.
	float handle = step(1.5, UV.x);
	float round_ = UV.x * 6.2831853;
	vec2 skin = vec2(atan(at.z, at.x) * 0.25, at.y);
	float grain = n2(skin * vec2(90.0, 160.0));
	float blotch = n2(skin * vec2(6.0, 7.0) + turned * 9.0);
	vec3 clay = web_lin(body) * (0.72 + 0.34 * blotch + 0.16 * grain) * (0.85 + 0.3 * turned);
	// Where the flame licked it: a grey-black cloud on one side.
	float cloud = smoothstep(0.62, 0.9, n2(skin * vec2(2.2, 2.6) + turned * 31.0));
	clay = mix(clay, clay * vec3(0.42, 0.42, 0.45), cloud * 0.6);
	clay = mix(clay, web_lin(vec3(0.86, 0.78, 0.64)), step(0.975, h2(floor(skin * vec2(420.0, 420.0)))) * 0.45);
	float lines = sin(UV.y * 190.0 + n2(vec2(round_, UV.y * 8.0)) * 2.4);
	float paint = 0.0;
	if (painted > 0 && painted < 3) {
		float v = UV.y;
		float shake = (n2(vec2(round_ * 2.0, v * 14.0)) - 0.5) * 0.009;
		for (int i = 0; i < 4; i++) {
			vec2 b = i == 0 ? vec2(0.30, 0.012) : (i == 1 ? vec2(0.345, 0.006) : (i == 2 ? vec2(0.60, 0.014) : vec2(0.93, 0.03)));
			paint = max(paint, smoothstep(b.y + 0.003, b.y - 0.001, abs(v - b.x + shake)));
		}
		if (painted == 2) {
			float wave = 0.475 + 0.035 * sin(round_ * 7.0 + turned * 6.0);
			paint = max(paint, smoothstep(0.013, 0.008, abs(v - wave + shake)));
			// A dot in each hollow.
			float k = fract(round_ * 7.0 / 6.2831853 + turned * 6.0 / 6.2831853);
			paint = max(paint, smoothstep(0.30, 0.22, length(vec2((k - 0.75) * 1.6, (v - 0.488) * 17.0))));
		}
		paint = max(paint, handle * smoothstep(0.35, 0.6, abs(fract(UV.y * 5.0) - 0.5) + 0.2));
		// The brush running dry, and wear.
		paint *= smoothstep(0.16, 0.5, n2(vec2(round_ * 9.0, v * 110.0)) * 0.6 + blotch * 0.6);
	}
	vec3 col = mix(clay, web_lin(slip) * (0.7 + 0.6 * blotch), paint * 0.93);
	float low = smoothstep(0.14, 0.0, at.y) * (0.4 + 0.6 * n2(skin * vec2(14.0, 20.0)));
	col = mix(col, web_lin(dust), low * 0.7);
	ALBEDO = web_out(col);
	ROUGHNESS = mix(0.86, 0.5, paint) + 0.1 * low;
	SPECULAR = 0.35;
	// The finger lines, and rope pressed into a great jar's bands.
	float bump = lines * 0.0002 + grain * 0.0003;
	if (painted == 3) {
		for (int i = 0; i < 3; i++) {
			float b = i == 0 ? 0.34 : (i == 1 ? 0.55 : 0.74);
			float on = smoothstep(0.022, 0.012, abs(UV.y - b));
			bump += on * (0.006 + 0.004 * sin(round_ * 34.0 + (UV.y - b) * 160.0));
		}
	}
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	float det = dot(px, r1);
	float near = clamp(1.6 - length(VERTEX) * 0.12, 0.0, 1.0);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(bump) * r1 + dFdy(bump) * r2) * near);
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.8;
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.35
#include "res://assets/shaders/web_light.gdshaderinc"

// Scylla's necks (Odyssey 12.90): each one long tube, bent along a cubic
// curve from her cave to the back of a head. The mesh is a straight tube
// whose UV.x runs from the root (0) to the head (1) and UV.y once round;
// the curve's four points come from Scylla (src/sea/scylla.gd) each frame,
// so a neck moves without its mesh being rebuilt. Its MeshInstance3D stands
// at the world's origin, so the points are world positions.
// Drawn by every renderer: Forward+ on computers, Compatibility on phones
// and in browsers. A vertex does a cubic and its tangent; a pixel, a few
// multiplies for the scales.
shader_type spatial;

#include "res://assets/shaders/coding.gdshaderinc"

group_uniforms curve;
uniform vec3 p0;  // the root, inside the cave
uniform vec3 p1;
uniform vec3 p2;
uniform vec3 p3;  // inside the back of the head
// The neck's right hand, level: the ring of scales is set square to it, so
// it does not twist where the neck turns down.
uniform vec3 side = vec3(0.0, 0.0, -1.0);
uniform float r_root = 1.25;  // radius where it leaves her (m)
uniform float r_tip = 0.55;   // and where it meets the head

group_uniforms skin;
uniform vec3 back_color : source_color = vec3(0.10, 0.13, 0.10);
uniform vec3 belly_color : source_color = vec3(0.34, 0.29, 0.20);
uniform float scale_rows = 170.0;   // rings of scales, root to head
uniform float scales_round = 14.0;  // scales once round
uniform float spines = 0.24;        // the ridge down her back, as a share of the radius
uniform float spine_count = 46.0;   // its spines, root to head
// The stylised light the figures share (see figure.gdshader): 0 plain.
uniform float stylize = 1.0;

varying float v_belly;
varying float v_s;

vec3 bez(float s) {
	float t = 1.0 - s;
	return t * t * t * p0 + 3.0 * t * t * s * p1 + 3.0 * t * s * s * p2 + s * s * s * p3;
}

vec3 bez_d(float s) {
	float t = 1.0 - s;
	return 3.0 * t * t * (p1 - p0) + 6.0 * t * s * (p2 - p1) + 3.0 * s * s * (p3 - p2);
}

void vertex() {
	float s = UV.x;
	float a = UV.y * TAU;
	vec3 tng = normalize(bez_d(s) + vec3(0.0, 1e-4, 0.0));
	// Her right, square to the curve; her back, square to both.
	vec3 rt = side - tng * dot(side, tng);
	rt = length(rt) > 1e-3 ? normalize(rt) : normalize(cross(tng, vec3(0.0, 1.0, 0.0)) + vec3(1e-3, 0.0, 0.0));
	vec3 back = cross(rt, tng);
	vec3 dir = rt * cos(a) + back * sin(a);
	float r = mix(r_root, r_tip, smoothstep(0.0, 1.0, s));
	// A spine every so often down the middle of her back.
	float crest = pow(max(sin(a), 0.0), 14.0) * pow(0.5 + 0.5 * cos(s * spine_count * TAU), 3.0);
	r *= 1.0 + spines * crest * smoothstep(0.0, 0.1, s);
	VERTEX = bez(s) + dir * r;
	NORMAL = dir;
	v_belly = -sin(a);
	v_s = s;
}

void fragment() {
	// Rows of scales, each a low dome, every other row set half a scale over.
	float row = v_s * scale_rows;
	float col = UV.y * scales_round + 0.5 * floor(row);
	vec2 cell = vec2(fract(col) - 0.5, fract(row) - 0.35);
	float dome = 1.0 - clamp(length(cell * vec2(1.5, 1.25)) * 1.6, 0.0, 1.0);
	float edge = smoothstep(0.0, 0.35, dome);
	// The belly in broad pale plates; the back dark.
	float belly = smoothstep(0.05, 0.6, v_belly);
	float plate = smoothstep(0.0, 0.12, fract(v_s * scale_rows * 0.3));
	vec3 c = mix(web_lin(back_color), web_lin(belly_color), belly);
	c *= mix(mix(0.6, 1.08, edge), 0.78 + 0.22 * plate, belly);
	ALBEDO = web_out(c);
	// Wet: the domes of the scales catch the light.
	ROUGHNESS = mix(0.55, 0.28, edge);
	SPECULAR = 0.5;
}

#include "res://assets/shaders/web_light.gdshaderinc"

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.04, 0.22, ndl);
	float wrap = clamp((ndl + 0.45) / 1.45, 0.0, 1.0);
	DIFFUSE_LIGHT += mix(max(ndl, 0.0), band * 0.78 + wrap * 0.22, stylize) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float shine = pow(max(dot(NORMAL, h), 0.0), mix(80.0, 8.0, ROUGHNESS));
	SPECULAR_LIGHT += mix(shine, smoothstep(0.3, 0.8, shine), stylize) * (1.0 - ROUGHNESS) * 0.4 * ATTENUATION * LIGHT_COLOR / PI;
	// An edge of light on the silhouette, so the necks read against the cliff.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += rim * 0.3 * smoothstep(-0.3, 0.3, ndl) * ATTENUATION * LIGHT_COLOR / PI;
	WEB_SUN_APART
}

// Hair and beards as ribbons of strands (see HairGroom and
// tools/makehuman/bake_hair.py). Each ribbon is a lock; its picture says
// where there is hair, how light each strand is and how deep it lies.
// Targets: Forward+, Mobile and Compatibility. One texture lookup a pixel.
//
// What a vertex carries: UV its place on the strands' picture, TANGENT the
// way the hair runs, COLOR how much of the sky it sees, the lock's own tone,
// how far along the lock it is, and how free of the head.
shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;

group_uniforms look;
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hair_tint = vec3(0.1, 0.07, 0.05);
// 1 on desktops; 0 on phones, where hair has one sheen instead of two.
uniform float detail_scale = 1.0;
uniform float stylize = 0.0;
group_uniforms;

// How far its ends have swung out behind the head (m, in its own space; see
// HairSway).
instance uniform vec3 swing : instance_index(0) = vec3(0.0);
// Blood on it (see Blood.stain); 0 none.
instance uniform vec4 stain : instance_index(1) = vec4(0.0);

// The eight strips lie side by side on 1024 pixels, 768 from root to tip.
const vec2 PICTURE = vec2(1024.0, 768.0);
// How light (linear) hair is where it begins to count as fair, and where it does.
const vec2 FAIR = vec2(0.06, 0.24);
// How much of the sky a strand gives back, where the renderer does not say.
const vec3 WEB_GLEAM = vec3(0.1, 0.09, 0.07);

varying vec3 lp;
varying vec3 v_along;
varying vec3 v_round;
varying vec3 v_hair;    // its colour, for the sheen
varying float v_own;    // a number of the strand's own
varying float v_seen;   // how much light reaches it
varying float v_hollow; // and how much of the sky's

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

vec3 lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

#define WEB_HOLLOW v_hollow
#include "res://assets/shaders/web_light.gdshaderinc"

void vertex() {
	lp = VERTEX;
	VERTEX += swing * COLOR.a * COLOR.a;
	v_along = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
}

void fragment() {
	vec4 s = texture(strands, UV);
	// Smaller pictures are thinner: what is lost with distance is given back.
	vec2 wide = fwidth(UV) * PICTURE;
	float small = log2(max(max(wide.x, wide.y), 1.0));
	ALPHA = clamp((s.a * (1.0 + small * 0.28) - 0.5) / max(fwidth(s.a), 0.12) + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * PICTURE;
	// The way out of the head, on whichever side of the ribbon one looks.
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	float seen = COLOR.r * mix(0.55, 1.0, s.g);
	// Lock from lock, strand from strand, and lighter toward the tip.
	vec3 col = lin(hair_tint);
	col = mix(vec3(dot(col, vec3(0.4, 0.45, 0.15))), col, 0.8) * 1.15 + vec3(0.0085, 0.0066, 0.0054);
	float tone = mix(0.78, 1.24, COLOR.g) * mix(0.5, 1.45, s.r) * mix(0.88, 1.18, COLOR.b);
	col *= tone;
	// Warm where strands are thin, greyer where they are light.
	col = mix(col, col * vec3(1.12, 1.0, 0.9), (s.b - 0.4) * 0.5);
	v_hair = col;
	v_own = s.b;
	v_seen = seen;
	v_round = n;
	// Light goes on from strand to strand in fair hair, so that it is not
	// black in its hollows as dark hair is.
	float fair = smoothstep(FAIR.x, FAIR.y, dot(lin(hair_tint), vec3(0.4, 0.45, 0.15)));
	col *= mix(mix(0.35, 0.72, fair), 1.0, seen);
	if (stain.w > 0.0) {
		float runs = n3(lp * 70.0);
		col = mix(col, vec3(0.05, 0.004, 0.003), smoothstep(0.0, 0.2, runs - 0.35 - 0.4 * distance(lp, stain.xyz) / max(stain.w, 0.001)));
	}
	NORMAL = n;
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)) : col;
	ROUGHNESS = 0.62;
	SPECULAR = 0.12;
	v_hollow = mix(mix(0.25, 0.7, fair), 1.0, seen);
	AO = v_hollow;
	AO_LIGHT_AFFECT = 0.55;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// A browser's renderer gives hair no gleam of the sky, and a dark beard
	// would be one black blot.
	vec3 gleam = web_sky((INV_VIEW_MATRIX * vec4(n, 0.0)).y) * WEB_GLEAM * mix(0.3, 1.5, s.r) * mix(0.4, 1.0, seen);
	EMISSION = OUTPUT_IS_SRGB ? pow(max(gleam, vec3(0.0)), vec3(1.0 / 2.2)) : gleam;
#endif
}

void light() {
	vec3 lit = LIGHT_COLOR / PI * ATTENUATION;
	float ndl = dot(NORMAL, LIGHT);
	// Light comes some way through a head of hair, and comes out coloured.
	float d = clamp((ndl + 0.35) / 1.35, 0.0, 1.0);
	DIFFUSE_LIGHT += d * d * lit * mix(0.5, 1.0, v_seen) * 1.15;
	vec3 h = normalize(LIGHT + VIEW);
	// A strand shines across its run: the light's own colour near the tip's
	// side, the hair's colour farther down (after Marschner).
	vec3 along = normalize(v_along);
	vec3 up = normalize(NORMAL - along * dot(NORMAL, along) + 1e-5);
	float shift = (v_own - 0.5) * 0.22;
	vec3 t1 = normalize(along + up * (0.10 + shift));
	float a = dot(t1, h);
	float one = pow(max(1.0 - a * a, 0.0), 90.0);
	float facing = smoothstep(-0.15, 0.45, ndl) * v_seen;
	vec3 sheen = (vec3(0.02) + v_hair * 0.4) * one * mix(0.3, 1.5, v_own);
	if (detail_scale > 0.5) {
		vec3 t2 = normalize(along + up * (-0.16 + shift));
		float b = dot(t2, h);
		sheen += (v_hair * 0.8 + 0.007) * pow(max(1.0 - b * b, 0.0), 18.0) * 0.8;
	} else {
		sheen *= 1.6;
	}
	SPECULAR_LIGHT += sheen * facing * LIGHT_COLOR * ATTENUATION * 1.1;
	// The sun behind it: the edge of the hair is alight.
	float behind = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 5.0) * (1.0 - abs(dot(NORMAL, VIEW)));
	DIFFUSE_LIGHT += behind * lit * 2.4 * v_seen;
	WEB_SUN_APART
}

// Worked bronze, gold and silver: hammer marks, tarnish in the hollows, and
// for scale armour the overlapping rows of small plates.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.83, 0.56, 0.27);
uniform float rough = 0.3;
uniform float hammer = 1.0;   // depth of the planishing marks
uniform float tarnish = 0.3;  // how much dark patina sits on it
uniform float scales = 0.0;   // rows per metre; 0 for plate
// 1 on desktops; 0 on phones, where the hammer marks are dropped.
uniform float detail_scale = 1.0;
// Blood on it (see Blood.stain): its middle in the part's own space, and how
// far it reaches (m); 0 none. Two noise lookups where there is any.
instance uniform vec4 stain : instance_index(1) = vec4(0.0);

// Turns the noise's grid askew to every plate: cut straight across, its cells
// show as rows of little squares in the sheen.
const mat3 ASKEW = mat3(vec3(0.36, 0.48, -0.8), vec3(-0.8, 0.6, 0.0), vec3(0.48, 0.64, 0.6));

// How much of a mirror worn metal is: the rest scatters the light in its own
// colour, so that it is not black where there is nothing for it to mirror.
const float MIRROR = 0.86;

// What a surface is made of is read from the vertex alpha in tenths. Between
// vertices a full alpha comes out a hair under 1, now here, now there, and
// would be read as the tenth below: single pixels of skin in the hair.
const float SLACK = 0.1;

varying vec3 lp;
varying vec3 ln;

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

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	// Which metal, from the vertex alpha (see Sculpt.METAL); a full alpha
	// means "as the material's own settings say".
	float m_rough = rough;
	float m_hammer = hammer;
	float m_tarnish = tarnish;
	float m_scales = scales;
	int kind = int(floor(COLOR.a * 10.0 + SLACK));
	if (kind < 10) {
		m_scales = 0.0;
		if (kind == 9) { m_rough = 0.3; m_tarnish = 0.3; m_hammer = 1.0; }          // bronze
		else if (kind == 7) { m_rough = 0.5; m_tarnish = 0.55; m_hammer = 1.0; }    // dull bronze
		else if (kind == 5) { m_rough = 0.24; m_tarnish = 0.05; m_hammer = 0.6; }   // gold
		else if (kind == 3) { m_rough = 0.3; m_tarnish = 0.35; m_hammer = 0.5; }    // silver
		else { m_rough = 0.38; m_tarnish = 0.3; m_hammer = 0.4; m_scales = 34.0; }  // scale armour
	}
	// The colour is worked out in linear light; the Compatibility renderer takes its colours
	// in sRGB (and would otherwise darken them twice).
	vec3 col = (OUTPUT_IS_SRGB ? pow(base_color, vec3(2.2)) : base_color) * pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec3 ap = ASKEW * lp;
	float broad = n3(ap * 7.0) * 0.6 + n3(ap * 19.0) * 0.4;
	float grime = smoothstep(0.5, 0.82, broad) * m_tarnish;
	col *= 0.9 + 0.2 * broad;
	col = mix(col, col * vec3(0.38, 0.42, 0.32), grime);
	float r = m_rough + 0.3 * grime;
	vec3 bend = vec3(0.0);
	if (m_scales > 0.0) {
		// Rows round the body, each row half a scale along from the last.
		float a = atan(lp.z, lp.x) * 0.16 * m_scales;
		float y = lp.y * m_scales;
		float row = floor(y);
		vec2 f = vec2(fract(a + 0.5 * row), fract(y));
		float lip = smoothstep(0.0, 0.16, f.y) * smoothstep(0.0, 0.1, min(f.x, 1.0 - f.x));
		col *= mix(0.3, 1.0, lip) * (0.85 + 0.3 * h3(vec3(floor(a + 0.5 * row), row, 1.0)));
		bend.y = (f.y - 0.6) * 0.9;
		r += 0.1;
	}
	if (detail_scale > 0.5 && m_hammer > 0.0) {
		// Each dent tips the surface a little its own way.
		vec3 q = ap * 48.0;
		bend += (vec3(n3(q), n3(q + 17.3), n3(q + 41.9)) - 0.5) * 0.16 * m_hammer;
		r += (n3(q * 0.5 + 5.0) - 0.5) * 0.12 * m_hammer;
	}
	float metal = MIRROR;
	if (stain.w > 0.0) {
		float blot = n3(lp * 42.0) * 0.6 + n3(lp * 130.0) * 0.4;
		float b = smoothstep(0.0, 0.16, blot - 0.15 - 0.6 * distance(lp, stain.xyz) / max(stain.w, 0.001));
		col = mix(col, mix(vec3(0.24, 0.010, 0.006), vec3(0.085, 0.004, 0.003), b), min(b * 2.6, 0.97));
		r = mix(r, 0.42, b);
		metal = MIRROR * (1.0 - min(b * 2.6, 1.0));
		// (Little of the sky in it: blue on so dark a red is purple.)
		SPECULAR = mix(0.5, 0.18, b);
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)) : col;
	METALLIC = metal;
	ROUGHNESS = clamp(r, 0.14, 0.95);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * bend);
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.5
#include "res://assets/shaders/web_light.gdshaderinc"

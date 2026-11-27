// Skin, cloth, hair and leather on figures and gear. Colour is painted per
// vertex; this adds what paint cannot: the grain of skin, the weave of wool,
// the dapple of an ox-hide, a sheen where light grazes. Noise is taken from
// the part's own space, so it stays put as the limb moves.
shader_type spatial;

uniform float rough = 0.7;
uniform float grain = 0.12;      // mottling, as a share of brightness
uniform float grain_size = 60.0; // blotches per metre
uniform float weave = 0.0;       // threads per metre; 0 for none
uniform float dapple = 0.0;      // ox-hide patches: 0 plain, 1 bold
uniform float sheen = 0.0;       // rim light, for skin and hair
uniform float strands = 0.0;     // streaks along the part's height, for hair
// 1 on desktops; 0 on phones, where the fine weave is dropped.
uniform float detail_scale = 1.0;
// The stylised look: light falls in two broad, softly stepped tones with a
// clean highlight and a rim, colours a little richer and surfaces cleaner;
// 0 is plain physically based light.
uniform float stylize = 1.0;
// Light let through from behind (one thickness of cloth: a sail, a cloak).
uniform float translucent = 0.0;

// Speech: the jaw drops and the lips part, draw back or round. Only the
// speaker's head gets these (a copy of its materials, see Humanoid); 0 and
// 0.5 leave a figure as sculpted. Positions are in the head's own space.
uniform float jaw_open = 0.0;   // 0 shut, 1 as wide as speech opens it
uniform float jaw_wide = 0.5;   // 0 rounded ("oo"), 1 drawn back ("ee")
uniform vec3 mouth_at = vec3(0.0, 0.082, -0.094); // where the lips meet
uniform vec3 jaw_hinge = vec3(0.0, 0.112, 0.004); // the jaw's joint, before the ears
const float JAW_SWING = 0.09;   // radians at jaw_open = 1 (about 10 mm at the lips)

varying vec3 lp;
varying float v_sheen;
varying float v_skin;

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
	if (jaw_open > 0.0005 || abs(jaw_wide - 0.5) > 0.01) {
		vec3 r = VERTEX - mouth_at;
		// The lips: drawn back for "ee", pushed out and narrowed for "oo".
		float lips = exp(-(r.x * r.x) / 0.0009 - (r.y * r.y) / 0.00025) * smoothstep(0.05, 0.0, r.z);
		float spread = (jaw_wide - 0.5) * 2.0;
		VERTEX.x += r.x * 0.22 * spread * lips;
		VERTEX.z += (0.0018 * max(-spread, 0.0) - 0.0012 * max(spread, 0.0)) * lips * -1.0;
		// The upper lip lifts a little off the teeth.
		VERTEX.y += 0.0012 * jaw_open * lips * smoothstep(-0.0005, 0.0015, r.y);
		// Below the line where the lips meet, the face swings down and back
		// on the jaw: a clean parting at the mouth, a soft stretch across the
		// cheeks, nothing behind the joint.
		float band = mix(0.0006, 0.012, smoothstep(0.018, 0.045, abs(r.x)));
		float below = smoothstep(band, -band, r.y);
		float w = below * smoothstep(0.03, -0.01, VERTEX.z - jaw_hinge.z);
		float a = -JAW_SWING * jaw_open * w;
		vec3 h = VERTEX - jaw_hinge;
		float c = cos(a);
		float sn = sin(a);
		VERTEX = jaw_hinge + vec3(h.x, h.y * c - h.z * sn, h.y * sn + h.z * c);
		NORMAL = normalize(vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * sn, NORMAL.y * sn + NORMAL.z * c));
	}
}

void fragment() {
	// What this is made of, from the vertex alpha (see Sculpt.KIND); a full
	// alpha means "as the material's own settings say".
	float m_rough = rough;
	float m_grain = grain;
	float m_size = grain_size;
	float m_weave = weave;
	float m_dapple = dapple;
	float m_sheen = sheen;
	float m_strands = strands;
	int kind = int(floor(COLOR.a * 10.0));
	if (kind < 10) {
		m_weave = 0.0; m_dapple = 0.0; m_sheen = 0.0; m_strands = 0.0;
		if (kind == 9) { m_rough = 0.58; m_grain = 0.07; m_size = 90.0; m_sheen = 0.22; }       // skin
		else if (kind == 8) { m_rough = 0.72; m_grain = 0.12; m_size = 60.0; m_strands = 0.85; m_sheen = 0.1; } // hair
		else if (kind == 7) { m_rough = 0.92; m_grain = 0.1; m_size = 25.0; m_weave = 900.0; }  // wool, linen
		else if (kind == 6) { m_rough = 0.62; m_grain = 0.2; m_size = 40.0; }                    // leather
		else if (kind == 5) { m_rough = 0.7; m_grain = 0.14; m_size = 30.0; m_dapple = 1.0; }    // ox-hide
		else if (kind == 4) { m_rough = 0.12; m_grain = 0.0; }                                    // eye
		else if (kind == 3) { m_rough = 0.4; m_grain = 0.08; m_size = 50.0; }                    // ivory
		else { m_rough = 0.8; m_grain = 0.08; m_size = 60.0; }
	}
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	m_grain *= 1.0 - 0.4 * stylize;
	if (kind == 9) {
		// Living skin is never one colour: a blush here, a sallow patch there.
		float blot = n3(lp * 14.0 + 5.0);
		col *= mix(vec3(0.97, 1.0, 1.0), vec3(1.05, 0.95, 0.94), blot);
	}
	float n = n3(lp * m_size) * 0.65 + n3(lp * m_size * 2.7) * 0.35;
	col *= 1.0 + m_grain * (n - 0.5) * 2.0;
	if (m_dapple > 0.0) {
		// Brown-and-white or black-and-white hides, as on the frescoes.
		float d = n3(lp * 4.2 + 3.1) * 0.7 + n3(lp * 9.5) * 0.3;
		col = mix(col, vec3(0.03, 0.022, 0.018), smoothstep(0.56, 0.6, d) * m_dapple);
		col = mix(col, vec3(0.62, 0.57, 0.47), smoothstep(0.4, 0.36, d) * m_dapple * 0.8);
		// Hair lies one way across the hide.
		col *= 0.92 + 0.16 * n3(vec3(lp.x * 30.0, lp.y * 240.0, lp.z * 30.0));
	}
	if (m_strands > 0.0) {
		col *= 1.0 + m_strands * (n3(vec3(lp.x * 260.0, lp.y * 14.0, lp.z * 260.0)) - 0.5);
	}
	if (m_weave > 0.0 && detail_scale > 0.5) {
		float fw = fwidth(lp.y) * m_weave;
		float fade = clamp(1.6 - fw, 0.0, 1.0);
		vec3 w = sin(lp * m_weave);
		col *= 1.0 + 0.13 * (w.x * w.y + w.y * w.z) * fade;
	}
	// Richer colour, as a painter would lay it.
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, 1.0 + 0.16 * stylize);
	ALBEDO = col;
	ROUGHNESS = m_rough;
	v_sheen = m_sheen;
	v_skin = kind == 9 ? 1.0 : 0.0;
	SPECULAR = 0.35;
	RIM = m_sheen;
	RIM_TINT = 0.6;
}


void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Two broad tones with a soft step between, and a little light wrapping
	// round into the shade so it never goes dead.
	float band = smoothstep(-0.04, 0.22, ndl);
	float wrap = clamp((ndl + 0.45) / 1.45, 0.0, 1.0);
	float d = mix(max(ndl, 0.0), band * 0.78 + wrap * 0.22, stylize);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	// The highlight: a soft-edged spot on smooth things, none on rough.
	vec3 h = normalize(LIGHT + VIEW);
	float shine = pow(max(dot(NORMAL, h), 0.0), mix(80.0, 8.0, ROUGHNESS));
	float spot = mix(shine, smoothstep(0.3, 0.8, shine), stylize);
	SPECULAR_LIGHT += spot * (1.0 - ROUGHNESS) * 0.22 * ATTENUATION * LIGHT_COLOR / PI;
	// The rim: an edge of light on the silhouette where the light reaches it.
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += edge * (0.12 * stylize + v_sheen) * smoothstep(-0.3, 0.3, ndl) * ATTENUATION * LIGHT_COLOR / PI;
	// Skin: light scattered under the surface comes out warm and red where
	// the light gives way to shade, as on a living face, never grey.
	float scatter = v_skin * smoothstep(-0.3, 0.05, ndl) * (1.0 - smoothstep(0.05, 0.4, ndl));
	DIFFUSE_LIGHT += vec3(0.55, 0.16, 0.07) * scatter * 0.6 * ATTENUATION * LIGHT_COLOR / PI;
	// Light through cloth from behind.
	DIFFUSE_LIGHT += ALBEDO * translucent * clamp(-ndl, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}

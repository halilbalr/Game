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
// A MakeHuman body (see MHBody): its vertex colour is the skin's own light
// and dark at half strength (lips, the skin round the eyes), tinted here to
// the figure's skin; hair (the lashes) tinted to his hair.
uniform bool mh = false;
uniform vec3 skin_tint = vec3(1.0);
uniform vec3 hair_tint = vec3(1.0);
// Its ambient occlusion, baked by Blender (tools/blender/bake_ao.py) into
// UV2.y: how shut in each vertex is. ao_strength is how much of the sky's
// light that takes away; ao_light, how much of the sun's (the folds of an
// ear or a nostril are deeper than a shadow map can see).
uniform float ao_strength = 0.0;
uniform float ao_light = 0.0;

// Speech: the jaw drops and the lips part, draw back or round. Only the
// speaker's head gets these (a copy of its materials, see Humanoid); 0 and
// 0.5 leave a figure as sculpted. Positions are in the head's own space.
uniform float jaw_open = 0.0;   // 0 shut, 1 as wide as speech opens it
uniform float jaw_wide = 0.5;   // 0 rounded ("oo"), 1 drawn back ("ee")
uniform vec3 mouth_at = vec3(0.0, 0.082, -0.094); // where the lips meet
uniform vec3 jaw_hinge = vec3(0.0, 0.112, 0.004); // the jaw's joint, before the ears
const float JAW_SWING = 0.09;   // radians at jaw_open = 1 (about 10 mm at the lips)

// Expression (see FaceExpression): like the jaw, only on a face that shows
// one. Marks are on the face's right (+x) side and mirrored to the left.
uniform float brow_raise = 0.0; // -1 lowered, 1 raised
uniform float brow_inner = 0.0; // -1 inner ends down (anger), 1 up (sorrow, fear)
uniform float brow_knit = 0.0;  // 0 to 1: drawn together
uniform float smile = 0.0;      // -1 corners down, 1 up and back
uniform float lid_open = 0.0;   // -1 narrowed, 1 wide
uniform vec2 gaze = vec2(0.0);  // the eyes turned: yaw (+ to the face's left), pitch (+ up), radians
uniform vec3 eye_at = vec3(0.0285, 0.1386, -0.0854);     // centre of the eyeball
uniform vec3 brow_in = vec3(0.0113, 0.1553, -0.1022);    // inner end of the brow
uniform vec3 brow_out = vec3(0.0418, 0.1481, -0.0874);   // outer end
uniform vec3 corner_at = vec3(0.0258, 0.0825, -0.0933);  // corner of the mouth
uniform vec3 cheek_at = vec3(0.0441, 0.1015, -0.0876);   // top of the cheek
const float BROW_LIFT = 0.0045;  // metres at brow_raise = 1
const float BROW_TILT = 0.006;   // inner end, metres at brow_inner = 1
const float BROW_PULL = 0.004;   // inward, metres at brow_knit = 1
const float LID_SWING = 0.3;     // upper lid, radians at lid_open = 1
const float CORNER_LIFT = 0.0035; // metres at smile = 1
const float CORNER_DROP = 0.0028; // metres at smile = -1
const float CHEEK_LIFT = 0.0022;  // metres at smile = 1

// [p] turned by [a] radians about the x axis through [c]: + brings the
// front (-z) up.
vec3 turn_x(vec3 p, vec3 c, float a) {
	vec3 h = p - c;
	return c + vec3(h.x, h.y * cos(a) - h.z * sin(a), h.y * sin(a) + h.z * cos(a));
}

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
	if (abs(brow_raise) + abs(brow_inner) + brow_knit + abs(smile) + abs(lid_open) + abs(gaze.x) + abs(gaze.y) > 0.001) {
		float side = sign(VERTEX.x);
		float ax = abs(VERTEX.x);
		vec3 m = vec3(ax, VERTEX.y, VERTEX.z);
		vec3 eye = vec3(side * eye_at.x, eye_at.y, eye_at.z);
		vec3 to_eye = VERTEX - eye;
		float r = length(to_eye);
		int kind = int(floor(COLOR.a * 10.0));
		if (kind == 4) {
			// The eyeball turns in its socket: yaw about y, then pitch.
			float cy = cos(gaze.x);
			float sy = sin(gaze.x);
			vec3 h = vec3(to_eye.x * cy + to_eye.z * sy, to_eye.y, -to_eye.x * sy + to_eye.z * cy);
			vec3 n = vec3(NORMAL.x * cy + NORMAL.z * sy, NORMAL.y, -NORMAL.x * sy + NORMAL.z * cy);
			VERTEX = turn_x(eye + h, eye, gaze.y);
			NORMAL = normalize(turn_x(n, vec3(0.0), gaze.y));
		} else {
			// The lids (shells round the ball, and the lashes on the upper):
			// each swings about the eye's centre, the edge most, the crease
			// least, so the eye opens wide or narrows without a gap. The upper
			// lid follows the eye up and down; a smile pushes the lower up.
			float on_lid = smoothstep(0.0235, 0.0195, r) * smoothstep(0.006, -0.004, to_eye.z);
			if (on_lid > 0.0) {
				float from_top = acos(clamp(to_eye.y / max(r, 1e-5), -1.0, 1.0));
				float upper = smoothstep(1.62, 1.5, from_top);
				float a_up = (LID_SWING * lid_open + 0.6 * gaze.y) * smoothstep(0.25, 1.0, from_top);
				float a_low = (-0.22 * lid_open + 0.18 * max(smile, 0.0) + 0.3 * gaze.y) * smoothstep(PI - 0.3, PI - 1.05, from_top);
				VERTEX = turn_x(VERTEX, eye, mix(a_low, a_up, upper) * on_lid);
			}
			// The front of the face, where the brows and mouth can move.
			float front = smoothstep(-0.06, -0.08, VERTEX.z);
			// The brows, and the forehead above them, rise and fall; the inner
			// ends tilt and draw in. Nothing in the socket moves with them.
			float t = clamp((ax - brow_in.x) / (brow_out.x - brow_in.x), 0.0, 1.0);
			float dy = VERTEX.y - mix(brow_in.y, brow_out.y, t);
			float reach = dy > 0.0 ? exp(-dy * dy / 0.0004) : exp(-dy * dy / 0.000016);
			float across = smoothstep(brow_in.x - 0.014, brow_in.x, ax) * smoothstep(brow_out.x + 0.014, brow_out.x, ax);
			float brow_w = reach * across * front * smoothstep(0.0165, 0.022, r);
			// The knit crosses the middle: the skin between the brows bunches.
			float mid = exp(-ax * ax / 0.00008) * exp(-dy * dy / 0.00005) * front;
			// In anger the outer ends lift a little as the inner come down: a V.
			VERTEX.y += (BROW_LIFT * brow_raise + BROW_TILT * brow_inner * (1.0 - t)
				+ 0.35 * BROW_TILT * max(-brow_inner, 0.0) * t) * brow_w;
			VERTEX.y -= 0.0012 * brow_knit * mid;
			VERTEX.x -= side * BROW_PULL * brow_knit * (1.0 - 0.7 * t) * brow_w;
			// The corners of the mouth up and back, or down; the cheeks bunch
			// up under the eyes with a smile.
			vec3 dc = m - corner_at;
			float corner_w = exp(-(dc.x * dc.x + dc.y * dc.y) / 0.000144) * smoothstep(0.004, 0.02, ax) * front;
			float up = smile > 0.0 ? CORNER_LIFT * smile : CORNER_DROP * smile;
			VERTEX.y += up * corner_w;
			VERTEX.z += 0.002 * max(smile, 0.0) * corner_w;
			VERTEX.x += side * 0.0015 * max(smile, 0.0) * corner_w;
			vec3 dk = m - cheek_at;
			float cheek_w = exp(-dot(dk, dk) / 0.000256) * front * smoothstep(0.0165, 0.022, r);
			VERTEX.y += CHEEK_LIFT * max(smile, 0.0) * cheek_w;
			VERTEX.z -= 0.0012 * max(smile, 0.0) * cheek_w;
		}
	}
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
	if (mh && kind == 9) {
		col = pow(clamp(skin_tint * COLOR.rgb * 2.0, vec3(0.0), vec3(1.0)), vec3(2.2));
		// The brows (their density in UV2.x), in the hair's colour.
		col = mix(col, pow(hair_tint, vec3(2.2)) * 0.85, clamp(UV2.x, 0.0, 1.0) * 0.6);
	} else if (mh && kind == 8) {
		col = pow(clamp(hair_tint * COLOR.rgb * 2.0, vec3(0.0), vec3(1.0)), vec3(2.2));
	}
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
	if (mh) {
		AO = 1.0 - ao_strength * clamp(UV2.y, 0.0, 1.0);
		AO_LIGHT_AFFECT = ao_light;
	}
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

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
uniform float flow = 0.0;        // 1: they fall from the crown of a head instead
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
// Its eyes, drawn here point by point on the ball (about 4 noise lookups on
// an eye's pixels, none elsewhere): the iris with its fibres and dark edge,
// the pupil, and the white, pinker toward the corners.
uniform vec3 iris_tint = vec3(0.34, 0.2, 0.1);
// Grief: 0 dry, 1 tears down to the jaw. They wet the lower lid first.
uniform float tears = 0.0;
// A blind man's eyes: 0 clear, 1 a white film over iris and pupil.
uniform float clouded = 0.0;
// The folds a feeling cuts in the skin, 0 to 1 each: across the forehead,
// between the brows, from the nose to the corners of the mouth, and over
// the bridge of the nose; and those that age has left there for good.
uniform vec4 creases = vec4(0.0);
uniform vec4 worn = vec4(0.0);
// Its ambient occlusion, baked by Blender (tools/blender/bake_ao.py) into
// UV2.y: how shut in each vertex is. ao_strength is how much of the sky's
// light that takes away; ao_light, how much of the sun's (the folds of an
// ear or a nostril are deeper than a shadow map can see).
uniform float ao_strength = 0.0;
uniform float ao_light = 0.0;

// The air a hanging cloak and a horsehair crest feel: wind less the wearer's
// own movement, in the world (m/s). Set per figure where the renderer allows
// (see Mats.shader); elsewhere all share the steady wind.
instance uniform vec4 blown : instance_index(0) = vec4(1.2, 0.0, 0.5, 0.0);
// Blood on it (see Blood.stain): its middle in the part's own space, and how
// far it reaches (m); 0 none. Two noise lookups where there is any.
instance uniform vec4 stain : instance_index(1) = vec4(0.0);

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

// How deep in a fold a point [p] of a face lies (0 to 1); [f] as creases.
// Laid out from where the eyes and the mouth are.
float fold(vec3 p, vec4 f) {
	float ax = abs(p.x);
	float up = p.y - eye_at.y;
	float front = smoothstep(eye_at.z + 0.03, eye_at.z + 0.01, p.z);
	// Three lines across the forehead, bowed over the brows.
	float bow = up - 0.036 - 0.05 * ax + 5.0 * ax * ax;
	float line = abs(fract(bow / 0.0085 + 0.5) - 0.5) * 0.0085;
	float brow = f.x * smoothstep(0.0021, 0.0004, line) * smoothstep(-0.004, 0.0, bow) * smoothstep(0.023, 0.018, bow) * smoothstep(0.042, 0.02, ax);
	// Two standing between the brows, leaning together at the top.
	float knit = f.y * smoothstep(0.0034, 0.0004, abs(ax - 0.0062 + 0.06 * (up - 0.018))) * smoothstep(0.004, 0.012, up) * smoothstep(0.029, 0.016, up) * 0.8;
	// From the wing of the nose round the corner of the mouth.
	float t = clamp((mouth_at.y + 0.031 - p.y) / 0.037, 0.0, 1.0);
	float side = f.z * smoothstep(0.0034, 0.0005, abs(ax - mix(0.0165, 0.031, pow(t, 0.8)))) * smoothstep(0.0, 0.2, t) * smoothstep(1.0, 0.7, t);
	// Short ones over the bridge.
	float rung = abs(fract(up / 0.0052 + 0.3) - 0.5) * 0.0052;
	float nose = f.w * smoothstep(0.0016, 0.0003, rung) * smoothstep(0.011, 0.006, ax) * smoothstep(-0.019, -0.013, up) * smoothstep(0.006, 0.0, up);
	return clamp(max(max(brow, knit), max(side, nose)) * front, 0.0, 1.0);
}

// What a surface is made of is read from the vertex alpha in tenths. Between
// vertices a full alpha comes out a hair under 1, now here, now there, and
// would be read as the tenth below: single pixels of skin in the hair.
const float SLACK = 0.1;

varying vec3 lp;
varying float v_sheen;
varying float v_skin;
varying float v_hair;
varying float v_wet; // eyes and tears: how sharply they throw the light back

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

// How bloody a point [p] is (0 to 1): in runs and spatters, never a coat;
// most of them near the middle, single drops at the edge.
float blood_at(vec3 p) {
	float runs = n3(p * vec3(58.0, 15.0, 58.0)) * 0.6 + n3(p * vec3(150.0, 85.0, 150.0)) * 0.4;
	return smoothstep(0.0, 0.16, runs - 0.4 - 0.42 * distance(p, stain.xyz) / max(stain.w, 0.001)) * step(0.001, stain.w);
}

// Cloth and horsehair in the air: [air] in the part's own space (-z ahead).
void hang(int kind, vec3 air, inout vec3 p, inout vec3 n) {
	float gale = length(air);
	if (kind == 1) {
		// A cloak: pinned at the shoulders, free at the hem. It streams out
		// behind a running man, never into his back, and ripples as it goes.
		float free = clamp((0.42 - p.y) / 0.88, 0.0, 1.0);
		free *= free;
		vec3 push = vec3(air.x * 0.03, 0.0, max(air.z, -0.4) * 0.058);
		float out_by = min(length(push), 0.62);
		push = normalize(push + vec3(0.0, 0.0, 1e-5)) * out_by;
		float wave = TIME * (2.2 + 1.5 * gale) + p.y * 9.0 + p.x * 7.0;
		float ripple = (0.006 + 0.007 * min(gale, 6.0)) * free;
		p += push * free + vec3(0.0, out_by * out_by * 0.6 * free, sin(wave) * ripple + ripple * 0.6);
		n = normalize(n + vec3(0.0, -cos(wave) * ripple * 9.0, 0.0));
	} else if (kind == 0) {
		// A crest: stiff at its roots on the bronze, its tips nodding.
		float free = smoothstep(0.16, 0.27, length(p - vec3(0.0, 0.13, 0.0)));
		float nod = sin(TIME * (3.0 + gale) + p.z * 14.0) * (0.002 + 0.0012 * min(gale, 6.0));
		p += (clamp(air, vec3(-7.0), vec3(7.0)) * vec3(0.004, 0.0, 0.005) + vec3(nod, 0.0, 0.0)) * free;
	}
}

void vertex() {
	lp = VERTEX;
	int part = int(floor(COLOR.a * 10.0 + SLACK));
	if (!mh && part <= 1) {
		hang(part, blown.xyz * mat3(MODEL_MATRIX), VERTEX, NORMAL);
	}
	if (abs(brow_raise) + abs(brow_inner) + brow_knit + abs(smile) + abs(lid_open) + abs(gaze.x) + abs(gaze.y) > 0.001) {
		float side = sign(VERTEX.x);
		float ax = abs(VERTEX.x);
		vec3 m = vec3(ax, VERTEX.y, VERTEX.z);
		vec3 eye = vec3(side * eye_at.x, eye_at.y, eye_at.z);
		vec3 to_eye = VERTEX - eye;
		float r = length(to_eye);
		int kind = int(floor(COLOR.a * 10.0 + SLACK));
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

// Hair on a head: where the whorl of the crown is (x and z in the head's
// space), how many strands and broader locks lie side by side round it (per
// radian), how often they change along their length (per metre), and how
// far they wave (radians) and how closely (radians a metre).
const vec2 WHORL = vec2(0.004, 0.028);
const vec2 STRANDS = vec2(30.0, 10.0);
const vec2 ALONG = vec2(16.0, 9.0);
const vec2 WAVE = vec2(0.035, 0.016);
const vec2 WAVES = vec2(62.0, 141.0);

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
	int kind = int(floor(COLOR.a * 10.0 + SLACK));
	if (kind < 10) {
		m_weave = 0.0; m_dapple = 0.0; m_sheen = 0.0; m_strands = 0.0;
		if (kind == 9) { m_rough = 0.58; m_grain = 0.07; m_size = 90.0; m_sheen = 0.22; }       // skin
		else if (kind == 8) { m_rough = 0.72; m_grain = 0.12; m_size = 60.0; m_strands = 0.85; m_sheen = 0.1; } // hair
		else if (kind == 7) { m_rough = 0.92; m_grain = 0.1; m_size = 25.0; m_weave = 900.0; }  // wool, linen
		else if (kind == 6) { m_rough = 0.62; m_grain = 0.2; m_size = 40.0; }                    // leather
		else if (kind == 5) { m_rough = 0.7; m_grain = 0.14; m_size = 30.0; m_dapple = 1.0; }    // ox-hide
		else if (kind == 4) { m_rough = 0.12; m_grain = 0.0; }                                    // eye
		else if (kind == 3) { m_rough = 0.4; m_grain = 0.08; m_size = 50.0; }                    // ivory
		else if (kind == 1) { m_rough = 0.92; m_grain = 0.1; m_size = 25.0; m_weave = 900.0; }  // a cloak's wool
		else if (kind == 0) { m_rough = 0.72; m_grain = 0.12; m_size = 60.0; m_strands = 0.85; m_sheen = 0.1; } // a crest
		else { m_rough = 0.8; m_grain = 0.08; m_size = 60.0; }
	}
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	if (mh && kind == 9) {
		col = pow(clamp(skin_tint * COLOR.rgb * 2.0, vec3(0.0), vec3(1.0)), vec3(2.2));
		// The brows (their density in UV2.x), in the hair's colour.
		col = mix(col, pow(hair_tint, vec3(2.2)) * 0.85, clamp(UV2.x, 0.0, 1.0) * 0.82);
		if (dot(creases + worn, vec4(1.0)) > 0.01) {
			col *= mix(vec3(1.0), vec3(0.5, 0.4, 0.37), fold(lp, min(creases + worn, vec4(1.0))));
		}
	} else if (mh && kind == 8) {
		col = pow(clamp(hair_tint * COLOR.rgb * 2.0, vec3(0.0), vec3(1.0)), vec3(2.2));
	}
	float wet = 0.0;
	if (mh && kind == 4) {
		// How far round the ball from the middle of the pupil (radians).
		vec3 e = normalize(lp - vec3(sign(lp.x) * eye_at.x, eye_at.yz));
		float ring = acos(clamp(-e.z, -1.0, 1.0));
		float turn = atan(e.y, e.x);
		float fibre = n3(vec3(cos(turn) * 9.0, sin(turn) * 9.0, ring * 3.0));
		vec3 iris = pow(iris_tint, vec3(2.2)) * mix(0.55, 1.25, fibre) * mix(1.2, 0.75, smoothstep(0.18, 0.4, ring));
		// Light through the cornea gathers on the far side: brighter below.
		iris *= 1.0 + 0.7 * smoothstep(0.1, -0.35, e.y);
		vec3 white = mix(vec3(0.66, 0.62, 0.56), vec3(0.5, 0.26, 0.2), smoothstep(0.55, 1.1, ring) * 0.6);
		// The upper lid's shadow lies across the top of the ball.
		white *= mix(1.0, 0.45, smoothstep(0.12, 0.5, e.y));
		iris *= mix(1.0, 0.5, smoothstep(0.15, 0.42, e.y));
		white = mix(white, vec3(0.6, 0.3, 0.26), 0.35 * tears);
		col = mix(iris, vec3(0.02), smoothstep(0.33, 0.41, ring) * 0.85);
		col = mix(vec3(0.004), col, smoothstep(0.14, 0.17, ring));
		col = mix(col, vec3(0.34, 0.37, 0.37) * (0.8 + 0.4 * fibre), 0.86 * clouded);
		col = mix(col, white, smoothstep(0.4, 0.44, ring));
		wet = 1.0;
	} else if (mh && kind == 9 && tears > 0.0) {
		// A track from the lower lid down the cheek, wandering a little, and
		// the lid's own edge brimming.
		float side = sign(lp.x);
		float down = eye_at.y - 0.0075 - lp.y;
		float path = eye_at.x + 0.002 + 0.004 * sin(lp.y * 70.0 + side * 1.7) * smoothstep(0.0, 0.03, down) + 0.0012 * sin(lp.y * 310.0);
		float across = abs(abs(lp.x) - path);
		float front = smoothstep(eye_at.z + 0.012, eye_at.z - 0.004, lp.z);
		float track = smoothstep(0.0016, 0.0005, across) * (0.45 + 0.55 * smoothstep(0.3, 0.7, n3(vec3(lp.xy * 160.0, side)))) * step(0.0, down) * smoothstep(0.075 * tears, 0.075 * tears - 0.008, down);
		float brim = smoothstep(0.0035, 0.001, abs(down - 0.001)) * smoothstep(0.013, 0.009, across);
		wet = clamp(max(track, brim) * front * smoothstep(0.0, 0.25, tears), 0.0, 1.0);
		m_rough = mix(m_rough, 0.08, wet);
		col = mix(col, col * 1.25 + 0.03, wet * 0.6);
		col = mix(col, col * vec3(0.9, 0.72, 0.68), smoothstep(0.02, 0.006, across) * front * smoothstep(0.02, 0.0, abs(down - 0.004)) * 0.6 * tears);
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
		vec3 fine = vec3(lp.x * 260.0, lp.y * 14.0, lp.z * 260.0);
		vec3 broad = vec3(lp.x * 95.0, lp.y * 9.0 + 3.0, lp.z * 95.0);
		vec3 across = cross(NORMAL, (VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		if (flow > 0.5) {
			// Out from the whorl and down, waving a little.
			vec2 out_from = lp.xz - WHORL;
			float far = length(out_from);
			float down = far - lp.y;
			vec2 to = out_from / max(far, 0.001);
			float bend = WAVE.x * sin(down * WAVES.x + to.x * 4.0) + WAVE.y * sin(down * WAVES.y + to.y * 9.0);
			to = normalize(to + vec2(-to.y, to.x) * bend);
			fine = vec3(to.x * STRANDS.x, down * ALONG.x, to.y * STRANDS.x);
			broad = vec3(to.x * STRANDS.y, down * ALONG.y + 3.0, to.y * STRANDS.y);
			across = (VIEW_MATRIX * MODEL_MATRIX * vec4(-to.y, 0.0, to.x, 0.0)).xyz * smoothstep(0.0, 0.02, far);
		}
		// Finer than a pixel they are left out, or they would glitter.
		float clear_fine = clamp(1.5 - 1.2 * length(fwidth(fine)), 0.0, 1.0);
		float clear_broad = clamp(1.5 - 1.2 * length(fwidth(broad)), 0.0, 1.0);
		float lock = (n3(fine) - 0.5) * clear_fine;
		// The light runs along the locks in streaks, not in one pool: each
		// leans its own way about the head (one more lookup).
		float curl = (n3(broad) - 0.5) * clear_broad;
		col *= 1.0 + m_strands * (lock + flow * 0.5 * curl);
		across /= max(length(across), 0.25);
		NORMAL = normalize(NORMAL + across * (lock * 0.7 + curl * 0.9) * detail_scale);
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
	if (mh && kind <= 3) {
		col *= kind == 3 ? vec3(0.8, 0.72, 0.6) : vec3(0.8, 0.4, 0.38);
	}
	float bled = 0.0;
	if (stain.w > 0.0) {
		float b = blood_at(lp);
		// Thin at its edges, where the skin shows through; near black where it lies thick.
		col = mix(col, mix(vec3(0.14, 0.008, 0.006), vec3(0.03, 0.002, 0.002), b), min(b * 1.8, 0.94));
		m_rough = mix(m_rough, 0.36, b);
		bled = b;
	}
	// Worked out in linear light; the Compatibility renderer takes its colours
	// in sRGB (and would otherwise darken them twice).
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)) : col;
	ROUGHNESS = m_rough;
	v_sheen = m_sheen;
	v_skin = kind == 9 ? 1.0 - bled : 0.0;
	v_wet = wet;
	v_hair = min(m_strands, 1.0);
	SPECULAR = 0.35;
	RIM = m_sheen;
	RIM_TINT = 0.6;
	if (mh) {
		AO = 1.0 - ao_strength * clamp(UV2.y, 0.0, 1.0);
		AO_LIGHT_AFFECT = ao_light;
		if (kind <= 3) {
			// Teeth and tongue stand in the dark of the mouth: little of the
			// sky's light finds them, and they must not shine blue with it.
			AO = 0.3;
			AO_LIGHT_AFFECT = 0.6;
			SPECULAR = 0.05;
		}
	}
}


#include "res://assets/shaders/figure_light.gdshaderinc"

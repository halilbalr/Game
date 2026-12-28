// The skin of a human body (see MHBody), and what is in its face: eyes,
// teeth, tongue, gums and lashes, all one surface. The skin's colour is
// painted from photographs (tools/makehuman/bake_skins.py) and tinted to the
// figure; its relief, the folds a feeling cuts, the brows and the pores bend
// the light rather than being drawn. Targets: Forward+, Mobile and
// Compatibility. Texture lookups on a pixel of the face: 7 on a desktop (10
// where a fold shows), 3 on a phone (detail_scale 0); 2 to 4 elsewhere.
//
// What a vertex carries: UV its place in the skin's picture, or from 2 up
// what else it is (UV.x / 2: 1 an eye, 2 a tooth, 3 the tongue, 4 an upper
// lash, 5 a lower lash, 6 the gums); UV2 its place on the plane of the face
// (across -1 to 1, down 0 to 1; below 0 it has none); COLOR how shut in it
// is, how thick the hair of the scalp grows there, how thin the flesh is
// (on a tooth: how light), and how thick a beard.
shader_type spatial;

group_uniforms pictures;
uniform sampler2D skin_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform sampler2D relief_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D folds_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D brows_map : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform sampler2D pores_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D eye_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

group_uniforms look;
uniform vec3 skin_tint = vec3(0.7, 0.5, 0.36);
uniform vec3 hair_tint = vec3(0.1, 0.07, 0.05);
uniform vec3 iris_tint = vec3(0.34, 0.2, 0.1);
// Which of the four pictures of brows are his, and how full.
uniform vec4 brow_pick = vec4(1.0, 0.0, 0.0, 0.0);
// How much higher than in the picture their inner ends lie (mm): the face at
// rest, and more as sorrow draws them up (see MHBody.brow_lift).
uniform float brow_lift = 0.0;
// How much hair the skin itself shows: the roots of a head of hair, and a
// beard's (its shadow on a shaven man is a little of it).
uniform float scalp_hair = 1.0;
uniform float beard_hair = 0.0;
// 1 where only the wreath of his hair is left (see bare_crown, bake_hair.py).
uniform float bald = 0.0;
uniform float relief_depth = 1.0; // of the skin's own relief
uniform float pore_depth = 1.0;
uniform float fold_depth = 1.0;
uniform float rough = 0.5;
uniform float wetness = 1.0;      // of eyes and lips
// 1 on desktops; 0 on phones, where relief and pores are left out.
uniform float detail_scale = 1.0;
// How much light goes into the skin and comes out again beside where it fell.
uniform float scatter = 1.0;

group_uniforms feeling;
// Grief: 0 dry, 1 tears down to the jaw. They wet the lower lid first.
uniform float tears = 0.0;
// A blind man's eyes: 0 clear, 1 a white film over iris and pupil.
uniform float clouded = 0.0;
// The folds a feeling cuts in the skin, 0 to 1 each: across the forehead,
// between the brows, from the nose round the corners of the mouth, and over
// the bridge of the nose; then beside the eyes, on the chin, beside it, and
// under the eyes. And those that age has left there for good.
uniform vec4 creases = vec4(0.0);
uniform vec4 creases_low = vec4(0.0);
uniform vec4 worn = vec4(0.0);
uniform vec4 worn_low = vec4(0.0);
uniform vec2 gaze = vec2(0.0);  // the eyes turned: yaw (+ to the face's left), pitch (+ up), radians
uniform vec3 eye_at = vec3(0.0285, 0.1386, -0.0854); // centre of the (right, +x) eyeball
// A Cyclops's one eye: its centre, and how many times a man's it is (0: he is
// a man; see OneEye).
uniform vec4 one_eye = vec4(0.0);
uniform vec3 mouth_at = vec3(0.0, 0.082, -0.094);    // where the lips meet

group_uniforms shade;
// Ambient occlusion, baked by Blender (tools/blender/bake_ao.py): how much
// of the sky's light it takes away, and how much of the sun's (the folds of
// an ear are deeper than a shadow map can see).
uniform float ao_strength = 0.0;
uniform float ao_light = 0.0;
group_uniforms;

// Blood on it (see Blood.stain): its middle in the part's own space, and how
// far it reaches (m); 0 none. Two noise lookups where there is any.
instance uniform vec4 stain : instance_index(1) = vec4(0.0);

// Linear light of the skin's middle tone in its picture (MID in bake_skins.py).
const float SKIN_MID = 0.36;
// What a slope of 1 is in the relief's picture (SLOPE in bake_skins.py).
const float RELIEF = 5.0;
// The size of the skin's picture, the folds' and one tile of pores (pixels of
// the skin's picture), and the box of the brows on the plane of the face
// (from, size; see BROW_BOX in bake_skins.py).
const vec2 SKIN_SIZE = vec2(1536.0, 1376.0);
const vec2 FOLD_SIZE = vec2(256.0, 512.0);
const float PORE_TILE = 30.0;
const vec4 BROW_BOX = vec4(0.0, 0.140625, 0.75, 0.234375);
const float BROW_HIGH = 45.0; // the box's height, mm
// Where on the plane of the face two sets of folds that share a channel part.
const vec4 PART = vec4(0.26, 0.53, 0.755, 0.151);
// The iris: how far round the ball it reaches (radians), the pupil's share of
// it, and how large it lies in its picture.
const float IRIS = 0.42;
const float IRIS_IN_MAP = 0.428;
// Lashes to a lid, above and below.
const vec2 LASHES = vec2(46.0, 34.0);

varying vec3 lp;
varying flat int kind;
varying vec3 v_round;  // the way out of the flesh, its relief left out
varying float v_thin;
varying float v_skin;
varying float v_wet;
varying float v_oil;
varying float v_eye;

// [p] turned by [a] radians about the x axis through [c]: + brings the
// front (-z) up.
vec3 turn_x(vec3 p, vec3 c, float a) {
	vec3 h = p - c;
	return c + vec3(h.x, h.y * cos(a) - h.z * sin(a), h.y * sin(a) + h.z * cos(a));
}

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

// How bloody a point [p] is (0 to 1): in runs and spatters, never a coat.
float blood_at(vec3 p) {
	float far = distance(p, stain.xyz) / max(stain.w, 0.001);
	float runs = n3(p * vec3(64.0, 17.0, 64.0)) * 0.55 + n3(p * vec3(170.0, 90.0, 170.0)) * 0.3 + n3(p * 420.0) * 0.15;
	float run = smoothstep(0.0, 0.2, runs - 0.42 - 0.42 * far);
	// Fine spatter round about it.
	float spot = smoothstep(0.80, 0.86, n3(p * 310.0 + 9.0)) * smoothstep(1.5, 0.4, far) * 0.7;
	return max(run, spot) * step(0.001, stain.w);
}

vec3 lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

// The two directions across a surface in which [uv] grows, from how it and
// the point [p] change from one pixel to the next; [n] is its normal.
void ways(vec3 n, vec3 p, vec2 uv, out vec3 along, out vec3 down) {
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	vec2 ux = dFdx(uv);
	vec2 uy = dFdy(uv);
	vec3 a = cross(py, n);
	vec3 b = cross(n, px);
	vec3 t = a * ux.x + b * uy.x;
	vec3 s = a * ux.y + b * uy.y;
	float k = inversesqrt(max(max(dot(t, t), dot(s, s)), 1e-24));
	along = t * k;
	down = s * k;
}

// The centre of the eyeball that [p] belongs to.
vec3 eye_of(vec3 p) {
	return one_eye.w > 0.0 ? one_eye.xyz : vec3(sign(p.x) * eye_at.x, eye_at.yz);
}

void vertex() {
	lp = VERTEX;
	kind = UV.x < 1.5 ? 0 : int(floor(UV.x * 0.5));
	if (abs(gaze.x) + abs(gaze.y) > 0.001 && UV2.y >= 0.0) {
		vec3 eye = eye_of(VERTEX);
		vec3 to_eye = VERTEX - eye;
		if (kind == 1) {
			// The eyeball turns in its socket: yaw about y, then pitch.
			float cy = cos(gaze.x);
			float sy = sin(gaze.x);
			vec3 h = vec3(to_eye.x * cy + to_eye.z * sy, to_eye.y, -to_eye.x * sy + to_eye.z * cy);
			vec3 n = vec3(NORMAL.x * cy + NORMAL.z * sy, NORMAL.y, -NORMAL.x * sy + NORMAL.z * cy);
			VERTEX = turn_x(eye + h, eye, gaze.y);
			NORMAL = normalize(turn_x(n, vec3(0.0), gaze.y));
		} else {
			// The lids go up and down with the eye, the edge most.
			float r = length(to_eye);
			float on_lid = smoothstep(0.0235, 0.0195, r / max(one_eye.w, 1.0)) * smoothstep(0.006, -0.004, to_eye.z);
			float from_top = acos(clamp(to_eye.y / max(r, 1e-5), -1.0, 1.0));
			float upper = smoothstep(1.62, 1.5, from_top);
			float a_up = 0.6 * gaze.y * smoothstep(0.25, 1.0, from_top);
			float a_low = 0.3 * gaze.y * smoothstep(PI - 0.3, PI - 1.05, from_top);
			VERTEX = turn_x(VERTEX, eye, mix(a_low, a_up, upper) * on_lid);
		}
	}
}

void fragment() {
	vec3 col = vec3(0.0);
	vec3 n = normalize(NORMAL);
	v_round = n;
	v_thin = 0.0;
	v_skin = 0.0;
	v_wet = 0.0;
	v_oil = 0.0;
	v_eye = 0.0;
	float shut_in = COLOR.r;
	float dull = rough;
	float shine = 0.35;
	bool fine = detail_scale > 0.5;
	// How far the picture's pixels are from the screen's: pores finer than
	// that are left out, and roughen the skin instead.
	if (kind == 0) {
		vec3 paint = texture(skin_map, UV).rgb / SKIN_MID;
		float light = dot(paint, vec3(0.35, 0.5, 0.15));
		float redness = paint.r / max(paint.g, 0.05);
		float front = UV2.y < 0.0 ? 0.0 : smoothstep(eye_at.z + 0.034, eye_at.z + 0.014, lp.z);
		vec2 on_face = vec2(abs(UV2.x), UV2.y);
		vec3 skin = lin(skin_tint);
		// The picture's own colour, laid over the figure's: a dark skin shows
		// less of the red.
		col = skin * paint;
		float lips = smoothstep(1.28, 1.6, redness) * front * smoothstep(0.62, 0.7, on_face.y);
		v_skin = 1.0;
		v_thin = COLOR.b;
		vec3 tilt = vec3(0.0);
		if (fine) {
			vec3 along;
			vec3 down;
			ways(n, VERTEX, UV, along, down);
			vec3 slope = texture(relief_map, UV).rgb;
			slope.rg = (slope.rg - 0.5) / RELIEF * relief_depth;
			tilt -= along * slope.r + down * slope.g;
			col *= 1.0 + (slope.b - 0.5) * 0.45 * relief_depth;
			vec2 at = UV * SKIN_SIZE / PORE_TILE;
			vec3 pore = texture(pores_map, at).rgb;
			float near = clamp(1.4 - 1.1 * length(fwidth(at)) * 12.0, 0.0, 1.0);
			slope.rg = (pore.rg - 0.5) * 0.5 * pore_depth * near * (1.0 - 0.5 * lips);
			tilt -= along * slope.r + down * slope.g;
			col *= 1.0 + (pore.b - 0.75) * 0.22 * pore_depth * near;
			v_oil = pore.b * near;
		}
		vec4 deep = min(creases + worn, vec4(1.0));
		vec4 low = min(creases_low + worn_low, vec4(1.0));
		if (front > 0.0 && dot(deep + low, vec4(1.0)) > 0.02) {
			vec4 w = mix(deep, low, smoothstep(PART - 0.01, PART + 0.01, on_face.yyyx));
			vec4 here = textureLod(folds_map, on_face, 0.0) - 0.5;
			float h = dot(here, w);
			if (fine) {
				vec2 e = 1.0 / FOLD_SIZE;
				vec2 rise = vec2(dot(textureLod(folds_map, on_face + vec2(e.x, 0.0), 0.0) - 0.5, w) - h,
					dot(textureLod(folds_map, on_face + vec2(0.0, e.y), 0.0) - 0.5, w) - h);
				rise.x *= sign(UV2.x);
				vec3 along;
				vec3 down;
				ways(n, VERTEX, UV2, along, down);
				tilt -= (along * rise.x + down * rise.y) * 2.7 * fold_depth * front;
			}
			// Little light reaches the bottom of a fold, and it comes out red.
			float dark = clamp(-h * 2.0, 0.0, 1.0) * front;
			col *= mix(vec3(1.0), vec3(0.76, 0.62, 0.57), dark * (fine ? 0.6 : 1.0) * min(fold_depth, 1.0));
			shut_in = max(shut_in, dark * 0.5);
		}
		// Hair in the skin: the roots on the scalp, a beard's, and the brows.
		vec3 hair = lin(hair_tint);
		float scalp = COLOR.g * scalp_hair;
		if (bald > 0.0) {
			scalp *= 1.0 - bald * max(smoothstep(0.075, 0.045, lp.z) * smoothstep(0.150, 0.170, lp.y),
				smoothstep(-0.040, -0.062, lp.z) * smoothstep(0.112, 0.130, lp.y));
		}
		float roots = clamp(scalp + COLOR.a * beard_hair, 0.0, 1.0);
		vec3 rooted = mix(skin * light, hair, 0.88) * clamp(light * 1.1, 0.45, 1.15);
		col = mix(col, rooted, roots * 0.95);
		vec2 on_brow = (on_face - BROW_BOX.xy) / BROW_BOX.zw;
		float brow = 0.0;
		// (Its slopes are taken before the branch, where they are known.)
		vec2 bx = dFdx(on_brow);
		vec2 by = dFdy(on_brow);
		on_brow.y += brow_lift / BROW_HIGH * clamp((0.58 - on_brow.x) / 0.45, 0.0, 1.1);
		if (front > 0.0 && on_brow.y > 0.0 && on_brow.y < 1.0 && on_brow.x < 1.0) {
			brow = clamp(dot(textureGrad(brows_map, on_brow, bx, by), brow_pick) * 1.25, 0.0, 1.0) * front;
			col = mix(col, hair * 0.9 + 0.004, brow * 0.94);
		}
		n = normalize(n + tilt * (1.0 - 0.6 * roots) * (1.0 - brow));
		// Oil lies on the forehead and nose, less on the cheeks; lips are wet.
		float t_zone = front * exp(-pow(UV2.x * 2.6, 2.0)) * smoothstep(0.62, 0.5, on_face.y);
		dull = rough - 0.07 * t_zone + 0.14 * roots + 0.1 * brow;
		dull = mix(dull, 0.34, lips * wetness);
		v_skin = 1.0 - 0.8 * max(brow, roots);
		if (tears > 0.0 && front > 0.0) {
			// A track from the lower lid down the cheek, wandering a little,
			// and the lid's own edge brimming.
			float side = sign(lp.x);
			float fallen = eye_at.y - 0.0075 - lp.y;
			float path = eye_at.x + 0.002 + 0.004 * sin(lp.y * 70.0 + side * 1.7) * smoothstep(0.0, 0.03, fallen) + 0.0012 * sin(lp.y * 310.0);
			float off = abs(abs(lp.x) - path);
			float track = smoothstep(0.0016, 0.0005, off) * (0.45 + 0.55 * smoothstep(0.3, 0.7, n3(vec3(lp.xy * 160.0, side)))) * step(0.0, fallen) * smoothstep(0.075 * tears, 0.075 * tears - 0.008, fallen);
			float brim = smoothstep(0.0035, 0.001, abs(fallen - 0.001)) * smoothstep(0.013, 0.009, off);
			v_wet = clamp(max(track, brim) * front * smoothstep(0.0, 0.25, tears), 0.0, 1.0);
			dull = mix(dull, 0.08, v_wet);
			col = mix(col, col * 1.2, v_wet * 0.6);
			col = mix(col, col * vec3(0.95, 0.72, 0.68), smoothstep(0.02, 0.006, off) * front * smoothstep(0.02, 0.0, abs(fallen - 0.004)) * 0.6 * tears);
		}
	} else if (kind == 1) {
		// The eye. How far round the ball from the middle of the pupil.
		vec3 e = normalize(lp - eye_of(lp));
		float ring = acos(clamp(-e.z, -1.0, 1.0));
		vec2 at = e.xy / sin(IRIS);
		if (fine) {
			// The iris lies behind the clear of the eye: seen aslant it moves.
			vec3 from = normalize(VIEW * mat3(VIEW_MATRIX * MODEL_MATRIX));
			at -= from.xy / max(-from.z, 0.35) * 0.32 * smoothstep(1.05, 0.0, length(at));
		}
		float r = length(at);
		vec3 seen = texture(eye_map, vec2(at.x, -at.y) * IRIS_IN_MAP * 0.5 + 0.5).rgb;
		float fibre = seen.g;
		vec3 iris = mix(vec3(dot(lin(iris_tint), vec3(0.3, 0.5, 0.2))), lin(iris_tint), 0.72) * (0.3 + 1.8 * fibre) + vec3(0.03, 0.022, 0.014) * fibre;
		// Light through the clear gathers on the far side: brighter below.
		iris *= 1.0 + 0.8 * smoothstep(0.1, -0.35, e.y);
		iris *= mix(1.0, 0.16, smoothstep(0.78, 1.02, r));
		iris = mix(vec3(0.003), iris, smoothstep(0.3, 0.37, r));
		vec3 white = mix(seen * vec3(0.92, 0.9, 0.87), vec3(0.42, 0.2, 0.16), smoothstep(0.62, 1.15, ring) * 0.55);
		white = mix(white, vec3(0.55, 0.25, 0.21), 0.4 * tears);
		iris = mix(iris, vec3(0.34, 0.37, 0.37) * (0.7 + 0.5 * fibre), 0.86 * clouded);
		float edge = smoothstep(0.94, 1.08, r);
		col = mix(iris, white, edge);
		// The upper lid and its lashes shade the top of the ball.
		col *= mix(1.0, 0.36, smoothstep(0.08, 0.5, e.y)) * mix(1.0, 0.45, smoothstep(-0.16, -0.46, e.y));
		// The clear of the eye stands out over the iris.
		vec3 out_by = (VIEW_MATRIX * MODEL_MATRIX * vec4(e.x, e.y, 0.0, 0.0)).xyz;
		n = normalize(n + normalize(out_by + 1e-6) * length(e.xy) * 0.5 * (1.0 - edge));
		v_wet = wetness;
		v_eye = 1.0 - 0.7 * clouded;
		dull = 0.07;
		shine = 0.5;
	} else if (kind == 2 || kind == 3 || kind == 6) {
		// Teeth, tongue and gums stand in the dark of the mouth.
		float lit = smoothstep(mouth_at.z + 0.034, mouth_at.z + 0.004, lp.z);
		if (kind == 2) {
			col = vec3(0.88, 0.775, 0.62) * mix(vec3(0.62, 0.52, 0.42), vec3(1.0), COLOR.b);
			// Its root is in the gum.
			col = mix(vec3(0.42, 0.15, 0.135), col, smoothstep(0.10, 0.22, COLOR.b));
			dull = 0.3;
		} else if (kind == 3) {
			col = vec3(0.33, 0.115, 0.1) * (0.75 + 0.5 * n3(lp * 900.0));
			dull = 0.32;
		} else {
			col = vec3(0.3, 0.085, 0.08);
			dull = 0.3;
		}
		col *= mix(0.14, 1.0, lit);
		shut_in = kind == 2 ? 0.3 : 0.6;
		shine = 0.12 * lit;
	} else {
		// Lashes, hair by hair: each from its root out, thinning to a tip.
		float along = fract(UV.x * 0.5) * 2.0;
		float out_to = UV.y;
		float many = kind == 4 ? LASHES.x : LASHES.y;
		// They fan: out toward the corner of the eye, the more the longer.
		float x = (along - out_to * out_to * 0.055 * (along * 1.6 - 0.3)) * many;
		float wide = fwidth(x);
		float cell = floor(x);
		float own = h3(vec3(cell, float(kind) * 3.7, 1.0));
		float reach = mix(0.45, 1.0, own) * (kind == 4 ? 0.35 + 0.65 * smoothstep(0.0, 0.7, along) : 0.8);
		float off = abs(fract(x) - 0.5 - (own - 0.5) * 0.5);
		float half_wide = mix(0.24, 0.02, clamp(out_to / reach, 0.0, 1.0));
		// Too far to tell one from the next: a dark line along the lid.
		bool far_off = wide > 0.9;
		if (far_off ? out_to > 0.3 : (off > max(half_wide, wide * 0.42) || out_to > reach)) {
			discard;
		}
		col = min(lin(hair_tint) * 0.35, vec3(0.03));
		dull = 0.6;
		shine = 0.1;
	}
	// Living skin is never one colour: a blush here, a sallow patch there.
	if (kind == 0) {
		col *= mix(vec3(0.97, 1.0, 1.01), vec3(1.05, 0.95, 0.93), n3(lp * 14.0 + 5.0));
	}
	if (stain.w > 0.0) {
		float b = blood_at(lp);
		// Thin at its edges, where the skin shows through; near black where it lies thick.
		col = mix(col, mix(vec3(0.20, 0.012, 0.008), vec3(0.055, 0.003, 0.003), b), min(b * 1.5, 0.9));
		dull = mix(dull, 0.3, b);
		v_skin *= 1.0 - b;
	}
	NORMAL = n;
	// Worked out in linear light; the Compatibility renderer takes its colours
	// in sRGB (and would otherwise darken them twice).
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)) : col;
	ROUGHNESS = dull;
	SPECULAR = shine;
	AO = 1.0 - ao_strength * clamp(shut_in, 0.0, 1.0);
	AO_LIGHT_AFFECT = kind == 0 ? ao_light : 0.6;
}

#include "res://assets/shaders/skin_light.gdshaderinc"

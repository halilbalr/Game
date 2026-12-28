// The fleece, face and horns of a sheep (see Sheep): wool in curled locks
// with a soft edge of light round it, short hair where there is no wool, horn
// and eye. Every renderer. About 9 hashes a pixel on a desktop, none on a
// phone.
shader_type spatial;

#include "res://assets/shaders/coding.gdshaderinc"

// The colour of the wool and hair over what is painted (white: as painted).
uniform vec3 dye : source_color = vec3(1.0);
// 1 on desktops; 0 on phones, where the locks are only those of the mesh.
uniform float detail_scale : hint_range(0.0, 1.0) = 1.0;
uniform float stylize : hint_range(0.0, 1.0) = 1.0;
uniform float translucent : hint_range(0.0, 1.0) = 0.0;

// Locks round the body (the pattern closes on itself under the belly) and
// their size (m); keep in step with Sheep.GIRTH.
const float LOCKS = 78.0;
const float LOCK = 0.02417;
// How high a lock stands, and the crimp that curls in it (m).
const float HEIGHT = 0.0036;
const float CRIMP = 0.0009;
const float TURNS = 13.0;
// The hairs of a lock, seen from as near as a man under its belly sees them:
// how many side by side in a turn of the curl, and how deep between them (m).
const float HAIRS = 5.0;
const float HAIR = 0.0002;
// How softly one lock runs into the next: lower is softer.
const float PARTING = 7.0;

varying float v_wool;  // 1 wool, 0 anything else
varying float v_dyed;  // 1 wool and hair, 0 horn, hoof and eye
varying float v_sheen;
varying float v_skin;
varying float v_hair;
varying float v_wet;

vec2 h22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

// The locks at p (in locks): x how high here, 0 to 1, y a tone of its own,
// z the hairs in it, -1 to 1.
vec3 locks(vec2 p) {
	// Not laid out in rows. (Whole turns round the body, so it still closes.)
	p += 0.4 * vec2(sin(p.y * 1.7), sin(p.x * TAU * 19.0 / LOCKS));
	vec2 cell = floor(p);
	vec2 best = vec2(9.0);
	vec2 off = vec2(0.0);
	float near = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			c.x = mod(c.x, LOCKS);
			vec2 h = h22(c);
			vec2 r = vec2(float(i), float(j)) + 0.15 + 0.7 * h - fract(p);
			float d = dot(r, r);
			near += exp(-PARTING * d);
			if (d < best.x) {
				best = vec2(d, h.x);
				off = r;
			}
		}
	}
	float far = sqrt(best.x);
	// The curl opens towards the lock's edge and is lost in the next one's.
	float turn = atan(off.y, off.x) + far * TURNS + best.y * TAU;
	float open = smoothstep(0.05, 0.3, far) * smoothstep(0.8, 0.45, far);
	float hairs = sin(turn * HAIRS + 1.7 * sin(p.x * 9.0 + best.y * 20.0) + 1.3 * sin(p.y * 11.0));
	return vec3(clamp(1.0 + log(max(near, 1e-4)) / PARTING, 0.0, 1.2) + sin(turn) * open * (CRIMP / HEIGHT), best.y, hairs);
}

void vertex() {
	v_wool = smoothstep(0.6, 1.0, COLOR.a);
	v_dyed = smoothstep(0.1, 0.4, COLOR.a);
}

void fragment() {
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * mix(vec3(1.0), web_lin(dye), v_dyed);
	float hollow = UV2.y;
	// The gloss of an eye or a horn.
	float rough = mix(0.94, 0.1, UV2.x);
	if (detail_scale > 0.5 && v_wool > 0.01) {
		vec2 at = UV / LOCK;
		// Locks finer than a pixel would only glitter.
		float grain = max(fwidth(at.x), fwidth(at.y));
		float fade = v_wool * (1.0 - smoothstep(0.22, 0.7, grain));
		float close = v_wool * (1.0 - smoothstep(0.02, 0.06, grain));
		vec3 lock = locks(at);
		float rise = lock.x * HEIGHT * fade + lock.z * HAIR * close;
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec3 a = cross(py, NORMAL);
		vec3 b = cross(NORMAL, px);
		float det = dot(px, a);
		vec3 slope = sign(det) * (dFdx(rise) * a + dFdy(rise) * b);
		NORMAL = normalize(abs(det) * NORMAL - slope);
		col *= mix(1.0, (0.55 + 0.5 * lock.x) * (0.95 + 0.1 * lock.y), fade) * (1.0 + 0.08 * lock.z * close);
	}
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)) : col;
	ROUGHNESS = rough;
	SPECULAR = mix(0.12, 0.5, UV2.x);
	AO = hollow;
	AO_LIGHT_AFFECT = 0.5;
	v_sheen = 0.03 + 0.2 * v_wool;
	v_skin = 0.0;
	v_hair = 0.0;
	v_wet = smoothstep(0.85, 1.0, UV2.x);
}

#include "res://assets/shaders/figure_light.gdshaderinc"

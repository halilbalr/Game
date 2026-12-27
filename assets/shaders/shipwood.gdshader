// What ships are made of (Shipwright): oak planks edge to edge with their
// pegs, tar over them, paint, rope and leather, on one material. UV.x runs
// metres along the grain; UV.y counts boards across it, its whole part which
// board; UV2.x is the width of a board there (m), UV2.y the stuff (0 wood,
// 1 rope, 2 paint or cloth, 3 leather, 4 reeds); COLOR its tone, alpha how thickly it
// is tarred. Photographed, three texture reads (Poly Haven's weathered
// planks, CC0: every board takes one of the picture's thirteen).
shader_type spatial;

#include "res://assets/shaders/coding.gdshaderinc"

#include "world_common.gdshaderinc"
#include "photo_set.gdshaderinc"

// Height (m, in the ship's own space) the sea washes to: weed and salt there.
uniform float waterline = 0.12;
// Fire: where it has taken hold (the ship's own space), how far out from there
// all is charred (m), and how it glows at the edge (0 to 1).
uniform vec3 burnt_at = vec3(0.0);
uniform float burnt = 0.0;
uniform float glow = 0.0;

varying vec3 at;
varying vec4 tone;

const float BOARDS = 13.0; // in the picture, across its 1.8 m
const float SPAN = 1.8;

void vertex() {
	at = VERTEX;
	// Kept as painted (sRGB): so few steps lie between the darks otherwise.
	tone = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
	if (UV2.y > 0.5 && UV2.y < 1.5) {
		// Rope is never drawn thinner than a pixel or so: it would break up
		// into dots far off.
		float r = UV2.x / 6.2831853;
		float far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		float px = far * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
		VERTEX += NORMAL * clamp(px * 0.62 - r, 0.0, 0.04);
	}
	WORLD_UV(VERTEX, NORMAL, MODEL_MATRIX)
}

void fragment() {
	float stuff = UV2.y;
	float board = floor(UV.y);
	float f = UV.y - board;
	float wide = max(UV2.x, 0.01);
	float edge = min(f, 1.0 - f) * wide;
	vec2 own = vec2(hash11(board * 1.37 + 3.1), hash11(board * 2.91 + 7.7));
	vec3 base = tone.rgb;
	vec3 col = base;
	float rough = 0.85;
	float shine = 0.4;
	float ao = 1.0;
	float lift = 0.0; // relief, metres
	float near = clamp(1.8 - length(VERTEX) * 0.09, 0.0, 1.0);
	vec2 bend = vec2(0.0);
	if (stuff < 0.5) {
		// Wood. Each board its own cut of timber.
		float grain = fbm(vec2(UV.x * 1.7 + board * 13.0, f * wide * 46.0));
		vec3 wood = base * (0.78 + 0.44 * own.x) * (0.72 + 0.5 * grain);
		if (use_photo) {
			float row = floor(own.y * BOARDS);
			vec2 uv = vec2(UV.x / SPAN + own.x * 7.0, (row + 0.1 + 0.8 * f) / BOARDS);
			vec2 gx = vec2(dFdx(UV.x) / SPAN, dFdx(f * wide) / SPAN);
			vec2 gy = vec2(dFdy(UV.x) / SPAN, dFdy(f * wide) / SPAN);
			vec3 taken = textureGrad(photo_albedo, uv, gx, gy).rgb;
			vec3 arm = textureGrad(photo_arm, uv, gx, gy).rgb;
			vec2 nm = textureGrad(photo_normal, uv, gx, gy).rg * 2.0 - 1.0;
			// The picture's own light and dark, on this wood's colour.
			vec3 cut = taken / photo_mean;
			wood = base * (0.82 + 0.36 * own.x) * mix(vec3(dot(cut, vec3(0.3333))), cut, 0.45);
			rough = mix(0.7, 1.0, arm.g);
			ao = arm.r;
			bend = nm * 0.9;
		}
		// Weather: greyed where it has stood in the sun.
		float grey = fbm(at.xz * 0.9 + at.y * 1.7);
		wood = mix(wood, vec3(dot(wood, vec3(0.333))) * vec3(1.12, 1.05, 0.95) * 1.2, 0.35 * grey);
		// The seam between two boards, and the pegs that hold them together.
		float seam = smoothstep(0.0, 0.006, edge);
		wood *= mix(0.22, 1.0, seam);
		lift -= 0.004 * (1.0 - smoothstep(0.0, 0.012, edge));
		float run = UV.x / 0.31 + own.x;
		vec2 peg = vec2((fract(run) - 0.5) * 0.31, edge - min(0.032, wide * 0.25));
		float hole = smoothstep(0.0105, 0.0075, length(peg)) * step(0.12, wide) * near;
		wood = mix(wood, wood * 0.5, hole);
		lift += 0.0012 * hole;
		// Butts: a board ends and the next begins.
		float butt = abs(fract(UV.x / 4.7 + own.y * 5.0) - 0.5) * 4.7;
		wood *= mix(0.3, 1.0, smoothstep(0.0, 0.006, butt));
		col = wood;
		// Tar: black, thick in the seams, gone brown and thin where she has
		// been dragged up beaches.
		float tar = tone.a;
		if (tar > 0.01) {
			float patchy = fbm(vec2(UV.x * 0.55, UV.y * 0.6) + 17.0);
			float worn = smoothstep(0.50, 0.74, patchy + 0.12 * grain - 0.16 * smoothstep(0.0, -0.9, at.y) * -1.0) * 0.55;
			float coat = tar * (1.0 - worn * 0.8);
			vec3 pitch = mix(vec3(0.0085, 0.0075, 0.007), vec3(0.026, 0.017, 0.010), fbm(vec2(UV.x * 2.0, UV.y * 1.2) + 3.0));
			col = mix(col, pitch * mix(1.7, 1.0, seam), coat);
			rough = mix(rough, 0.46 + 0.3 * patchy, coat);
			bend *= 1.0 - 0.5 * coat;
			// Salt dried white in streaks above the water; weed at it.
			float wash = at.y - waterline + (patchy - 0.5) * 0.3;
			float salt = smoothstep(0.55, 0.05, abs(wash - 0.22)) * smoothstep(0.42, 0.75, fbm(vec2(UV.x * 5.0, at.y * 2.2)));
			col = mix(col, vec3(0.20, 0.19, 0.17), salt * 0.5 * tar);
			float weed = smoothstep(0.1, -0.22, wash) * smoothstep(0.35, 0.7, fbm(vec2(UV.x * 3.1, at.y * 9.0) + 5.0));
			col = mix(col, vec3(0.030, 0.040, 0.013), weed * 0.7 * tar);
			rough = mix(rough, 0.95, max(salt, weed) * 0.8);
		}
	} else if (stuff < 1.5) {
		// Rope: three strands laid up, frayed pale on their crowns.
		float turn = UV.x * 26.0 + (UV.y - board) * 1.5;
		// (Evened out where its strands are finer than the picture.)
		float strand = mix(sin(fract(turn) * 3.14159265), 0.64, smoothstep(0.25, 0.7, fwidth(UV.x) * 26.0));
		float fibre = vnoise(vec2(UV.x * 420.0, UV.y * 30.0));
		col = base * (0.35 + 0.75 * strand) * (0.75 + 0.5 * fibre * near + 0.25 * (1.0 - near));
		lift += 0.003 * strand;
		rough = 0.97;
	} else if (stuff < 2.5) {
		// Paint over wood, crazed and rubbed; or a rolled sail.
		float crack = smoothstep(0.46, 0.5, abs(fract(fbm(at.zy * 9.0) * 6.0) - 0.5)) * 0.3;
		col = base * (0.8 + 0.35 * fbm(at.zy * 4.0)) * (1.0 - crack * near);
		rough = 0.8;
	} else if (stuff < 3.5) {
		col = base * (0.7 + 0.6 * vnoise(vec2(UV.x * 90.0, UV.y * 12.0)));
		rough = 0.6;
	} else {
		// Reeds laid down a roof, or earth-stained straw: stalk beside stalk,
		// each its own yellow or grey, weathered darker toward the butts.
		float across = UV.y * wide;
		float stalk = across * 85.0 + 0.6 * fbm(vec2(UV.x * 2.0, across * 6.0));
		float fine = 1.0 - smoothstep(0.35, 1.1, fwidth(stalk));
		float own_stalk = hash11(floor(stalk) * 1.71 + 0.3);
		float crown = mix(0.62, sin(fract(stalk) * 3.14159265), fine);
		float bundle = fbm(vec2(across * 7.0, UV.x * 0.9));
		col = base * (0.42 + 0.62 * crown) * mix(1.0, 0.7 + 0.6 * own_stalk, fine) * (0.62 + 0.76 * bundle);
		float old = fbm(at.xz * 1.1 + at.y * 1.3);
		col = mix(col, vec3(dot(col, vec3(0.333))) * vec3(1.02, 1.0, 0.94), 0.55 * old);
		lift += 0.004 * crown * fine;
		rough = 0.95;
	}
	if (burnt > 0.01) {
		float reach = length((at - burnt_at) * vec3(1.0, 0.8, 1.0)) + (fbm(vec2(UV.x * 1.9 + board * 3.0, UV.y * 1.3)) - 0.5) * 1.5;
		float coal = smoothstep(burnt + 0.35, burnt - 0.35, reach);
		// Charcoal, cracked across the grain.
		float crack = smoothstep(0.42, 0.5, abs(fract(UV.x * 9.0 + fbm(vec2(UV.x * 4.0, UV.y * 3.0)) * 2.0) - 0.5)) * near;
		col = mix(col, vec3(0.012, 0.011, 0.011) * (1.0 + 0.8 * crack), coal * 0.94);
		rough = mix(rough, 0.95, coal);
		shine *= 1.0 - 0.85 * coal;
		float rim = coal * (1.0 - smoothstep(burnt - 0.35, burnt - 1.6, reach));
		float live = smoothstep(0.45, 0.8, fbm(vec2(UV.x * 3.0, UV.y * 2.0 - TIME * 0.12)));
		EMISSION = web_out(vec3(1.0, 0.22, 0.03) * glow * rim * live * (0.5 + 2.0 * crack));
	}
	ALBEDO = web_out(col);
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = shine;
	AO = ao;
	AO_LIGHT_AFFECT = 0.4;
	// Relief: the picture's, along the grain and across it, and the joints'.
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec2 mx = vec2(dFdx(UV.x), dFdx(f * wide));
	vec2 my = vec2(dFdy(UV.x), dFdy(f * wide));
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	vec3 tang = r1 * mx.x + r2 * my.x;
	vec3 bitan = r1 * mx.y + r2 * my.y;
	float scale = inversesqrt(max(max(dot(tang, tang), dot(bitan, bitan)), 1e-12));
	vec3 n = NORMAL + (tang * bend.x - bitan * bend.y) * scale * near;
	float det = dot(px, r1);
	n -= sign(det) * (dFdx(lift) * r1 + dFdy(lift) * r2) / max(abs(det), 1e-9) * near;
	NORMAL = normalize(n);
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.4
#include "res://assets/shaders/web_light.gdshaderinc"

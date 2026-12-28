// The open sea: a swell of long waves the game can compute too (see
// Sea.height), so a ship rides exactly the water that is drawn, and an
// optional whirlpool (Charybdis) that draws the surface down into a funnel.
// On desktops the wind's chop is laid over the swell from FFT wave fields
// (GodotOceanWaves, see Sea.chop); every renderer draws the rest.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_schlick_ggx;

#include "res://assets/shaders/coding.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.012, 0.06, 0.13);
uniform vec3 shallow_color : source_color = vec3(0.04, 0.27, 0.30);
uniform vec3 foam_color : source_color = vec3(0.86, 0.9, 0.9);
uniform float sea_time = 0.0;
uniform float swell = 1.0;      // wave height scale: 1 a fair day, 3 a storm
// Whirlpool: centre x, z, radius of the funnel, depth at its eye.
uniform vec4 vortex = vec4(0.0, 0.0, 0.0, 0.0);
uniform float vortex_spin = 0.0;
// A great wave going by itself over the sea (see Sea.raise_surge): the way it
// goes (x, z), how far along it its crest is, its height (0 for none), and
// where across its way its middle is. Its shape follows Sea.SURGE_*.
uniform vec4 surge = vec4(0.0, 1.0, 0.0, 0.0);
uniform float surge_mid = 0.0;
const vec3 SURGE_SHAPE = vec3(9.0, 20.0, 120.0);
// Where a river runs out into it: from its mouth (x, z) to a place up the
// river (z, w), and how far to each side it is the river's water that is seen
// (0 for none). There the sea lies down and goes in under the river: see
// Sea.set_inlet, and keep the two in step.
uniform vec4 inlet = vec4(0.0);
uniform float inlet_half = 0.0;
// How far out, in funnel radii, the ripples still turn with the whirlpool.
const float VORTEX_REACH = 4.0;
// 1 on desktops; 0 on phones, where the fine ripples are dropped.
uniform float detail_scale = 1.0;
// The sea floor near the islands (see Sea.set_floor): height as (h + 12) / 16
// over ground_rect (x, z of the corner, width, depth in metres; 0 for none).
uniform sampler2D ground_tex : filter_linear, repeat_disable;
uniform vec4 ground_rect = vec4(0.0);
uniform vec3 sand_water : source_color = vec3(0.16, 0.5, 0.46);
// The ship's hull, kept dry inside: centre x, z, then sin and cos of its
// heading; hull_size is the half beam and half length (0 for no ship). The
// plan follows Ship._half_beam; keep the two in step.
uniform vec4 hull_xf = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec2 hull_size = vec2(0.0);
// False for a raft: the water washes in between her timbers.
uniform bool hull_dry = true;
// Her speed through the water (m/s): the wake she leaves grows with it.
uniform float hull_speed = 0.0;
// One who swims in it: where he breaks the water (x, z), how fast he goes
// (m/s, never less than the little a man treading water stirs; 0 nobody) and
// which way he heads (radians).
uniform vec4 bather = vec4(0.0);
// The far, flat sea is cut away under the near swell (centre x, z and half
// size), or it shows through the deepest troughs as dark, flat patches.
uniform vec3 near_hole = vec3(0.0, 0.0, 0.0);

// The wind's chop (see Sea.chop): one array layer per cascade, worked out on
// the graphics card; fft_count is 0 where there is none (phones, Low
// graphics, the browser). fft_disp holds the displacement (x, y, z);
// fft_norm the slope (x, z), the stretch and the foam (w). fft_scales:
// 1 / tile length, displacement scale, normal scale. fft_fade: the distance
// the chop starts to flatten, then how fast its height, slope and foam fade.
group_uniforms chop;
uniform int fft_count = 0;
uniform sampler2DArray fft_disp : filter_linear, repeat_enable;
uniform sampler2DArray fft_norm : filter_linear, repeat_enable;
uniform vec4 fft_scales[3];
uniform vec4 fft_fade = vec4(150.0, 0.007, 0.0175, 0.0075);
uniform float fft_foam = 0.75;
group_uniforms;

varying vec3 w_pos;
varying float crest;
// Where on the sea the chop's maps are read: the point before the chop moved it.
varying vec2 chop_uv;

// Keep in step with Sea.WAVES in src/sea/sea.gd: direction x, z, wavelength, amplitude.
const vec4 W0 = vec4(1.0, 0.25, 46.0, 0.34);
const vec4 W1 = vec4(0.55, 0.85, 23.0, 0.18);
const vec4 W2 = vec4(-0.4, 0.92, 11.0, 0.08);
const vec4 W3 = vec4(0.9, -0.45, 6.5, 0.04);
const vec4 W4 = vec4(-0.83, 0.56, 31.7, 0.12);
const vec4 W5 = vec4(0.27, -0.96, 14.3, 0.06);

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Height and slope (dh/dx, dh/dz) of one wave.
vec3 wave(vec4 w, vec2 p) {
	vec2 d = normalize(w.xy);
	float k = 6.2831853 / w.z;
	float c = sqrt(9.8 / k);
	float ph = k * (dot(d, p) - c * sea_time);
	float a = w.w * swell;
	return vec3(a * sin(ph), a * k * cos(ph) * d);
}

// How far the sea has given way to a river here: x how much of its waves is
// gone, y how far (m) it lies under its own level.
vec2 given_way(vec2 p) {
	if (inlet_half <= 0.0) {
		return vec2(0.0);
	}
	vec2 up = normalize(inlet.zw - inlet.xy);
	vec2 o = p - inlet.xy;
	float along = dot(o, up);
	float side = 1.0 - smoothstep(inlet_half, inlet_half + 7.0, abs(o.x * up.y - o.y * up.x));
	float calm = smoothstep(-14.0, 1.0, along) * side;
	return vec2(calm, 0.35 * calm + 2.4 * smoothstep(5.0, 30.0, along) * side);
}

vec3 swell_at(vec2 p) {
	vec2 less = given_way(p);
	vec3 s = wave(W0, p) + wave(W1, p) + wave(W2, p) + wave(W3, p) + wave(W4, p) + wave(W5, p);
	return s * (1.0 - less.x) - vec3(less.y, 0.0, 0.0);
}

// The great wave: its height here and its slope, and in w how far ahead of the
// crest this is, in lengths of its face (0 the crest, 1 the foot).
vec4 surge_wave(vec2 p) {
	if (surge.w <= 0.0) {
		return vec4(0.0, 0.0, 0.0, 9.0);
	}
	vec2 side = vec2(surge.y, -surge.x);
	float ahead = dot(surge.xy, p) - surge.z;
	float wide = (dot(side, p) - surge_mid) / SURGE_SHAPE.z;
	float is_front = step(0.0, ahead);
	float len = mix(SURGE_SHAPE.y, SURGE_SHAPE.x, is_front);
	float s = ahead / len;
	float h = surge.w * exp(-s * s - wide * wide);
	vec2 slope = surge.xy * (-2.0 * s / len * h) + side * (-2.0 * wide / SURGE_SHAPE.z * h);
	return vec4(h, slope, s);
}

// The whirlpool's draw-down and its slope.
vec3 funnel(vec2 p) {
	if (vortex.z <= 0.0) {
		return vec3(0.0);
	}
	vec2 o = p - vortex.xy;
	float r = length(o) / vortex.z;
	float f = vortex.w / (1.0 + 9.0 * r * r);
	float dfdr = -vortex.w * 18.0 * r / pow(1.0 + 9.0 * r * r, 2.0) / vortex.z;
	vec2 dir = length(o) > 0.001 ? o / length(o) : vec2(0.0);
	return vec3(-f, -dfdr * dir);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 s = swell_at(wp.xz) + funnel(wp.xz);
	float great = surge_wave(wp.xz).x;
	VERTEX.y += s.x + great;
	chop_uv = wp.xz;
	vec3 d = vec3(0.0);
	if (fft_count > 0) {
		// Full chop out to fft_fade.x metres, then flattening away.
		float reach = min(exp(-(length(wp.xz - CAMERA_POSITION_WORLD.xz) - fft_fade.x) * fft_fade.y), 1.0);
		reach *= 1.0 - given_way(wp.xz).x;
		d = (textureLod(fft_disp, vec3(wp.xz * fft_scales[0].x, 0.0), 0.0).xyz * fft_scales[0].y
			+ textureLod(fft_disp, vec3(wp.xz * fft_scales[1].x, 1.0), 0.0).xyz * fft_scales[1].y
			+ textureLod(fft_disp, vec3(wp.xz * fft_scales[2].x, 2.0), 0.0).xyz * fft_scales[2].y) * reach;
		// The grid is only ever moved, never turned or scaled (Sea._process),
		// so a shift in the world is the same shift here.
		VERTEX += d;
	}
	crest = (s.x + d.y) / max(swell * 0.6, 0.05);
	w_pos = wp + vec3(d.x, s.x + great + d.y, d.z);
}

void fragment() {
	vec2 p = w_pos.xz;
	if (near_hole.z > 0.0 && all(lessThan(abs(p - near_hole.xy), vec2(near_hole.z)))) {
		discard;
	}
	if (hull_size.x > 0.0 && hull_dry) {
		// The hull's own plan (Ship._half_beam): full beam amidships, narrowing
		// to the stem and the stern, so no water shows anywhere inside her.
		vec2 o = p - hull_xf.xy;
		float across = o.x * hull_xf.w - o.y * hull_xf.z;
		float f = (o.x * hull_xf.z + o.y * hull_xf.w) / hull_size.y;
		if (abs(f) < 1.0) {
			float half_beam = hull_size.x * pow(max(cos(f * 1.5707963), 0.0), 0.55);
			if (abs(across) < half_beam) {
				discard;
			}
		}
	}
	// How far into a stream of the water that runs over a raft's deck this is
	// (from its edge, 0), and below zero everywhere else.
	float over_deck = -1.0;
	if (hull_size.x > 0.0 && !hull_dry) {
		// Over a raft the water does not stand in a sheet with the edge of the
		// deck for its shore: it runs off aft in streams and tatters of foam.
		vec2 o = p - hull_xf.xy;
		vec2 on = vec2(o.x * hull_xf.w - o.y * hull_xf.z, o.x * hull_xf.z + o.y * hull_xf.w);
		if (all(lessThan(abs(on), hull_size))) {
			float run = vnoise(vec2(on.x * 3.1, on.y * 0.55 - sea_time * 1.9)) * 0.55
				+ vnoise(vec2(on.x * 8.3 + 3.0, on.y * 1.7 - sea_time * 2.9)) * 0.3 + vnoise(on * 17.0 - vec2(0.0, sea_time * 4.0)) * 0.15;
			if (run < 0.57) {
				discard;
			}
			over_deck = run - 0.57;
		}
	}
	vec3 s = swell_at(p) + funnel(p);
	vec4 great = surge_wave(p);
	vec2 grad = s.yz + great.yz;
	float dist = length(w_pos - CAMERA_POSITION_WORLD);
	float fade = clamp(1.0 - dist / 1800.0, 0.1, 1.0);
	// The chop's slope, strong close by and faded to a trace far off, where
	// its unfiltered maps would only glitter; and the foam its crests leave
	// where they break (the maps keep it, growing and dying away).
	float chop_near = 0.0;
	float chop_foam = 0.0;
	if (fft_count > 0) {
		vec4 n0 = texture(fft_norm, vec3(chop_uv * fft_scales[0].x, 0.0));
		vec4 n1 = texture(fft_norm, vec3(chop_uv * fft_scales[1].x, 1.0));
		vec4 n2 = texture(fft_norm, vec3(chop_uv * fft_scales[2].x, 2.0));
		vec3 g = n0.xyw * vec3(fft_scales[0].zz, 1.0) + n1.xyw * vec3(fft_scales[1].zz, 1.0) + n2.xyw * vec3(fft_scales[2].zz, 1.0);
		chop_near = exp(-dist * fft_fade.z);
		grad += g.xy * mix(0.015, 1.0, chop_near);
		// Close by, the maps are magnified past their texels and the foam
		// would show as soft blots: fray its edges with fine noise into the
		// threads and lace real foam breaks into.
		float fray = (vnoise(chop_uv * 2.3 + sea_time * 0.2) - 0.5) * 0.5 * chop_near;
		chop_foam = smoothstep(0.15 + 0.2 * chop_near, 0.85, g.z * fft_foam + fray) * exp(-dist * fft_fade.w);
		// Nearer still, bubbles: rafts of froth with holes in them, never a
		// smooth white patch.
		float hand = clamp(1.0 - dist / 45.0, 0.0, 1.0);
		if (hand > 0.0 && chop_foam > 0.0) {
			float cells = abs(vnoise(chop_uv * 5.1 + g.xy * 0.6) - 0.5) * 2.0;
			float fine = abs(vnoise(chop_uv * 13.7 - g.yx * 0.4 + 7.0) - 0.5) * 2.0;
			float web = 1.0 - smoothstep(0.05, 0.5, min(cells, fine * 1.3));
			chop_foam *= mix(1.0, clamp(web * 0.95 + (chop_foam - 0.62) * 0.9, 0.0, 1.0), hand);
		}
	}
	// Ripples on the swell, swirling in the whirlpool.
	vec2 q = p;
	vec2 vo = p - vortex.xy;
	float vr = length(vo);
	// Only within [VORTEX_REACH] of her radius does the sea turn with her:
	// the rest of it, nearly all of the screen, is spared the sums.
	if (vortex.z > 0.0 && vr < VORTEX_REACH * vortex.z) {
		float turn = vortex_spin * sea_time * 3.0 / (1.0 + vr * 0.05)
			* smoothstep(VORTEX_REACH * vortex.z, 0.5 * VORTEX_REACH * vortex.z, vr);
		float ang = atan(vo.y, vo.x) + turn;
		q = vortex.xy + vec2(cos(ang), sin(ang)) * vr;
	}
	if (detail_scale > 0.5) {
		float e = 0.3;
		float t = sea_time * 0.6;
		float n0 = vnoise(q * 0.9 + vec2(t, t * 0.7)) + 0.5 * vnoise(q * 2.7 - vec2(t * 1.3, t * 0.4));
		float nx = vnoise((q + vec2(e, 0.0)) * 0.9 + vec2(t, t * 0.7)) + 0.5 * vnoise((q + vec2(e, 0.0)) * 2.7 - vec2(t * 1.3, t * 0.4));
		float nz = vnoise((q + vec2(0.0, e)) * 0.9 + vec2(t, t * 0.7)) + 0.5 * vnoise((q + vec2(0.0, e)) * 2.7 - vec2(t * 1.3, t * 0.4));
		// Where the chop is drawn it is the ripple close by; these carry on beyond it.
		grad += vec2(nx - n0, nz - n0) / e * 0.12 * fade * swell * (1.0 - chop_near);
		// Cat's-paws: the finest ripples, close by, where the sun glitters
		// (the chop's finest cascade is these, where it is drawn).
		float near = clamp(1.0 - dist / 120.0, 0.0, 1.0) * float(fft_count == 0);
		float e2 = 0.08;
		vec2 r = q * 6.5 + vec2(-t * 2.1, t * 1.6);
		float m0 = vnoise(r);
		grad += vec2(vnoise(r + vec2(e2 * 6.5, 0.0)) - m0, vnoise(r + vec2(0.0, e2 * 6.5)) - m0) / e2 * 0.018 * near;
	}
	// Rings go out from a swimmer, and he pushes a low wave before him.
	vec2 off_him = p - bather.xy;
	float from_him = bather.z > 0.0 ? length(off_him) : 1e3;
	if (from_him < 6.0) {
		// (Broken by the ripples it meets, so that it is no target drawn on the sea.)
		float ragged = vnoise(p * 0.9 + sea_time * 0.2);
		float ring = cos(from_him * 8.5 - sea_time * 4.6 + ragged * 5.0) * exp(-from_him * 1.25) * (0.05 + 0.2 * ragged) * (1.0 + 0.3 * bather.z);
		grad += off_him / max(from_him, 0.05) * ring;
	}
	vec3 wn = normalize(vec3(-grad.x, 1.0, -grad.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0), 4.0);
	vec3 col = mix(web_lin(shallow_color), web_lin(deep_color), clamp(0.35 + fres, 0.0, 1.0));
	// Light through the thin top of a wave, green where it stands steepest,
	// and foam breaking on the crests.
	col += web_lin(shallow_color) * 0.6 * clamp(crest, 0.0, 1.0);
	col += vec3(0.0, 0.05, 0.035) * smoothstep(0.08, 0.3, length(grad)) * (1.0 - fres);
	// Whitecaps where a gust passes: wide patches of breaking crests drifting
	// with the wind, calmer water between, never on every crest alike.
	float gusts = smoothstep(0.42, 0.72, vnoise(p * 0.011 + vec2(sea_time * 0.012, sea_time * 0.006))
		* 0.7 + vnoise(p * 0.037 - sea_time * 0.02) * 0.3);
	float foam = smoothstep(0.9, 1.35, crest + (vnoise(p * 1.7 + sea_time * 0.3) - 0.5) * 0.7
		+ (vnoise(p * 0.21 + 4.0) - 0.5) * 0.5) * fade * (0.25 + 0.75 * gusts);
	// Lace: the foam a breaking crest leaves on the back of the wave, in
	// threads drawn out along the swell.
	vec2 along = normalize(W0.xy);
	vec2 lp = vec2(dot(p, along), dot(p, vec2(-along.y, along.x)));
	float lace = vnoise(lp * vec2(0.35, 1.6) + vec2(sea_time * 0.15, 0.0)) * vnoise(lp * vec2(1.1, 3.4) - sea_time * 0.1);
	foam = max(foam, smoothstep(0.4, 0.66, lace) * smoothstep(0.0, 0.7, crest) * 0.4 * fade * min(swell, 1.5));
	foam = max(foam, chop_foam);
	if (great.x > 0.2) {
		// The great wave: its head breaks white and tumbles down its face in
		// tongues; behind, it leaves the sea streaked.
		float tall = smoothstep(0.8, 4.0, great.x);
		vec2 across = vec2(dot(p, vec2(surge.y, -surge.x)), dot(p, surge.xy) - surge.z);
		float tongues = vnoise(vec2(across.x * 0.55, across.y * 0.16 - sea_time * 1.1)) * 0.6
			+ vnoise(vec2(across.x * 1.9, across.y * 0.7 - sea_time * 2.6)) * 0.4;
		float head = smoothstep(-0.28, 0.02, great.w) * smoothstep(0.75, 0.05, great.w - 0.45 * tongues);
		float curds = 0.55 + 0.6 * vnoise(p * 2.7 + sea_time * 0.8);
		foam = max(foam, clamp(head * curds * 1.25, 0.0, 1.0) * tall);
		float trail = smoothstep(-1.5, -0.2, great.w) * smoothstep(0.05, -0.2, great.w);
		foam = max(foam, smoothstep(0.5, 0.75, vnoise(vec2(across.x * 0.9, across.y * 0.14)) * 0.7 + tongues * 0.4) * trail * 0.55 * tall);
		// Light comes through it where it stands thin under the head.
		col += web_lin(shallow_color) * 0.9 * tall * smoothstep(0.9, 0.15, great.w) * smoothstep(-0.1, 0.15, great.w) * (1.0 - fres * 0.6);
	}
	// Her foam lies within 1.4 of her radius.
	if (vortex.z > 0.0 && vr < 1.4 * vortex.z) {
		float r = vr / vortex.z;
		if (vortex.w >= 0.0) {
			// Sucking down: the foam drawn out in arms that wind in toward
			// her eye, and in the eye the sea floor showing dark with sand
			// (Odyssey 12.242-243).
			float pull = clamp(vortex.w / 8.0, 0.0, 1.0);
			float arms = 0.5 + 0.5 * sin(atan(vo.y, vo.x) * 3.0 + log(max(r, 0.02)) * 7.0 - sea_time * 2.4 * vortex_spin);
			float drawn = mix(0.35, 1.0, smoothstep(0.35, 0.9, arms)) * (0.5 + 0.5 * vnoise(q * 0.8));
			foam = max(foam, smoothstep(1.3, 0.25, r) * drawn * (0.4 + 0.6 * pull));
			float eye = smoothstep(0.22, 0.06, r) * pull;
			col = mix(col, vec3(0.09, 0.08, 0.06), eye);
			foam *= 1.0 - eye;
		} else {
			// Spewing out: the water seethes like a cauldron on a great fire.
			float up = clamp(-vortex.w / 4.5, 0.0, 1.0);
			float boil = vnoise(p * 0.35 + sea_time * 1.4) * 0.6 + vnoise(p * 1.1 - sea_time * 2.1) * 0.4;
			foam = max(foam, smoothstep(1.4, 0.3, r) * clamp(0.35 + boil, 0.0, 1.0) * up);
		}
	}
	// Her wake: white water churned along her sides and from her stern, and
	// the two arms of the V spreading behind her at the angle every ship's
	// wake keeps (about 19.5 degrees each side).
	if (hull_size.x > 0.0 && abs(hull_speed) > 0.3) {
		vec2 o = p - hull_xf.xy;
		float across = abs(o.x * hull_xf.w - o.y * hull_xf.z);
		float along = o.x * hull_xf.z + o.y * hull_xf.w;
		float go = clamp(abs(hull_speed) / 5.0, 0.0, 1.2);
		float behind = along - hull_size.y;
		float churn_n = vnoise(p * 1.3 + sea_time * 0.5) * 0.6 + vnoise(p * 3.1 - sea_time * 0.8) * 0.4;
		float wake = 0.0;
		if (behind > -hull_size.y * 2.0) {
			// Along her sides, from the stem where the bow wave rises.
			float side_k = clamp(along / hull_size.y, -1.0, 1.0);
			float hb = hull_size.x * pow(max(cos(side_k * 1.5707963), 0.0), 0.55);
			float hug = smoothstep(1.4, 0.1, across - hb) * step(behind, 0.0);
			wake = max(wake, hug * mix(0.5, 1.0, smoothstep(-0.4, -1.0, side_k)));
		}
		if (behind > 0.0) {
			float fade_out = exp(-behind / (12.0 + 20.0 * go));
			// The churned lane straight behind the stern, breaking up as it spreads.
			float lane = exp(-pow(across / (hull_size.x * 0.6 + behind * 0.035), 2.0)) * fade_out;
			lane *= smoothstep(0.2, 0.65, churn_n + 0.25 * fade_out);
			// The arms of the V: thin, broken lines of foam.
			float arm = exp(-pow(abs(across - hull_size.x - behind * 0.354) / (0.45 + behind * 0.015), 2.0)) * exp(-behind / (25.0 + 35.0 * go));
			arm *= smoothstep(0.35, 0.7, churn_n);
			wake = max(wake, max(lane * 0.85, arm * 0.55));
		}
		foam = max(foam, clamp(wake * go * (0.45 + 0.75 * churn_n), 0.0, 1.0));
	}
	if (from_him < 5.0) {
		// White where the water laps about him, and in the wash behind him.
		vec2 on = vec2(-sin(bather.w), -cos(bather.w));
		float ahead = dot(off_him, on);
		float aside = abs(dot(off_him, vec2(-on.y, on.x)));
		float stirred = vnoise(p * 4.2 + sea_time * 0.9) * 0.6 + vnoise(p * 11.0 - sea_time * 1.7) * 0.4;
		float collar = smoothstep(0.52, 0.16, from_him + (stirred - 0.5) * 0.35);
		float wash_behind = smoothstep(0.1, -0.5, ahead) * exp(ahead * 0.75) * smoothstep(0.42 - 0.12 * ahead, 0.05, aside) * clamp(bather.z * 0.45, 0.0, 1.0);
		foam = max(foam, clamp(max(collar * (0.55 + 0.2 * bather.z), wash_behind) * (0.4 + 1.1 * stirred), 0.0, 1.0));
	}
	// The shallows: turquoise over pale sand, and the surf breaking at the
	// waterline in bands that roll in to the beach.
	if (ground_rect.z > 0.0) {
		vec2 uv = (p - ground_rect.xy) / ground_rect.zw;
		if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
			float floor_h = texture(ground_tex, uv).r * 16.0 - 12.0;
			float depth = w_pos.y - floor_h;
			col = mix(col, web_lin(sand_water) * (0.85 + 0.3 * vnoise(p * 0.2)), smoothstep(9.0, 0.8, depth) * 0.85);
			float roll = fract(floor_h * 0.55 + sea_time * 0.22 + vnoise(p * 0.12) * 0.9);
			float band = smoothstep(0.0, 0.12, roll) * smoothstep(0.45, 0.12, roll) * smoothstep(3.2, 0.6, depth);
			float wash = smoothstep(0.9, 0.05, depth);
			float churn = 0.6 + 0.4 * vnoise(p * 1.4 - sea_time * 0.4);
			foam = max(foam, clamp(max(band, wash) * churn, 0.0, 1.0));
		}
	}
	if (over_deck >= 0.0) {
		// A hand's breadth of it, clear over the wet timbers and white only at
		// its edges and in threads.
		float threads = 1.0 - smoothstep(0.04, 0.4, abs(vnoise(p * vec2(5.3, 5.3) + grad) - 0.5) * 2.0);
		foam = clamp(smoothstep(0.045, 0.0, over_deck) * 0.7 + threads * 0.55, 0.0, 1.0) * 0.75;
		col = mix(col, vec3(0.045, 0.04, 0.032), 0.6);
	}
	// Close by, all of it is froth: bubbles and threads with the water between
	// them, never a smooth white patch.
	float hand_near = clamp(1.0 - dist / 38.0, 0.0, 1.0);
	if (hand_near > 0.0 && foam > 0.03 && over_deck < 0.0) {
		vec2 drift = p + grad * 0.7 + vec2(sea_time * 0.06, 0.0);
		float cells = abs(vnoise(drift * 1.7) - 0.5) * 2.0;
		float fine = abs(vnoise(drift * 5.9 + 11.0) - 0.5) * 2.0;
		float web = 1.0 - smoothstep(0.04, 0.55, min(cells * 0.9, fine * 1.25));
		foam *= mix(1.0, clamp(web * 1.05 + (foam - 0.8) * 1.1, 0.06, 1.0), min(hand_near * 1.7, 1.0));
	}
	ALBEDO = web_out(mix(col, web_lin(foam_color), foam * 0.8));
	ROUGHNESS = mix(0.06 + 0.12 * (1.0 - fade), 0.7, foam);
	SPECULAR = 0.6;
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.6
#include "res://assets/shaders/web_light.gdshaderinc"

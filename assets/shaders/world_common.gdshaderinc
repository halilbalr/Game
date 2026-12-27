// Shared by every architectural shader: metric texture coordinates derived
// from world position and face normal, so generated geometry needs no UVs.

#include "res://assets/shaders/coding.gdshaderinc"

uniform bool local_space = false;
// 1 on desktops; 0 on phones, where the bump pass and half the noise octaves are dropped.
uniform float detail_scale = 1.0;

varying vec2 uv_m;
varying vec3 w_pos;
varying vec3 w_nrm;
varying flat vec3 w_udir;
varying flat vec3 w_vdir;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	int octaves = detail_scale > 0.5 ? 4 : 2;
	for (int i = 0; i < octaves; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.3);
		a *= 0.5;
	}
	// Two octaves sum to 0.75 where four sum to 0.94: keep the same brightness.
	return detail_scale > 0.5 ? s : s * 1.25;
}

// Distance to the nearest cell edge of a Voronoi tiling, plus the cell id.
float voronoi_edge(vec2 p, out vec2 cell_id) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < md) { md = d; mr = r; mg = g; }
		}
	}
	md = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 o = hash22(n + g);
			vec2 r = g + o - f;
			if (dot(mr - r, mr - r) > 0.00001) {
				md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
			}
		}
	}
	cell_id = n + mg;
	return md;
}

// Call from vertex(): fills the varyings above.
#define WORLD_UV(vertex, normal, model) { \
	vec3 wu_p = local_space ? vertex : (model * vec4(vertex, 1.0)).xyz; \
	vec3 wu_n = local_space ? normalize(normal) : normalize(mat3(model) * normal); \
	vec3 wu_u; \
	vec3 wu_v; \
	if (abs(wu_n.y) > 0.92) { \
		wu_u = vec3(1.0, 0.0, 0.0); \
		wu_v = vec3(0.0, 0.0, 1.0); \
	} else { \
		wu_u = normalize(cross(vec3(0.0, 1.0, 0.0), wu_n)); \
		wu_v = vec3(0.0, 1.0, 0.0); \
	} \
	uv_m = vec2(dot(wu_p, wu_u), dot(wu_p, wu_v)); \
	w_pos = (model * vec4(vertex, 1.0)).xyz; \
	if (local_space) { \
		wu_u = normalize(mat3(model) * wu_u); \
		wu_v = normalize(mat3(model) * wu_v); \
		wu_n = normalize(mat3(model) * wu_n); \
	} \
	w_nrm = wu_n; \
	w_udir = wu_u; \
	w_vdir = wu_v; \
}

// Bends the shading normal by a height-field gradient given in metres.
vec3 bump_normal(vec2 grad, float strength, mat4 view) {
	vec3 n = normalize(w_nrm);
	vec3 t = normalize(w_udir - n * dot(w_udir, n));
	vec3 b = normalize(w_vdir - n * dot(w_vdir, n));
	vec3 wn = normalize(n - strength * (grad.x * t + grad.y * b));
	return normalize((view * vec4(wn, 0.0)).xyz);
}

// 1 near the camera, 0 where a texel of the given size would alias.
float detail_fade(vec2 uv, float feature) {
	float fw = max(length(dFdx(uv)), length(dFdy(uv)));
	return clamp(1.5 - fw / (feature * 0.5), 0.0, 1.0);
}

// --- Photographed materials -------------------------------------------------
// A Poly Haven set (CC0; see Mats.photo_params): its colour, its OpenGL
// normal map and its ARM map (ambient occlusion, roughness, metal), read at
// one point of a surface.
struct Photo {
	vec3 albedo;
	vec2 nrm;
	float ao;
	float rough;
};

// Reads a set at metric coordinates [uv] (u to the right, v up), the
// picture upright, one repeat every [size] metres. With [vary], two looks
// from offsets that drift slowly across the surface are cross-faded so the
// repeat does not show as a grid (Inigo Quilez, "texture repetition",
// technique 3); for patterned sets (blocks, planks) it is left off, as a
// cross-fade would double their joints. Phones always take one look.
Photo photo(sampler2D alb, sampler2D nor, sampler2D arm, vec2 uv, float size, bool vary) {
	vec2 st = vec2(uv.x, -uv.y) / size;
	vec2 dx = dFdx(st);
	vec2 dy = dFdy(st);
	Photo p;
	if (!vary || detail_scale < 0.5) {
		p.albedo = web_lin(textureGrad(alb, st, dx, dy).rgb);
		p.nrm = textureGrad(nor, st, dx, dy).rg * 2.0 - 1.0;
		vec3 m = textureGrad(arm, st, dx, dy).rgb;
		p.ao = m.r;
		p.rough = m.g;
		return p;
	}
	float k = vnoise(st * 0.31) * 7.0;
	float i = floor(k);
	vec2 oa = sin(vec2(3.0, 7.0) * i);
	vec2 ob = sin(vec2(3.0, 7.0) * (i + 1.0));
	vec3 a1 = web_lin(textureGrad(alb, st + oa, dx, dy).rgb);
	vec3 a2 = web_lin(textureGrad(alb, st + ob, dx, dy).rgb);
	float t = smoothstep(0.2, 0.8, fract(k) - 0.1 * dot(a1 - a2, vec3(1.0)));
	p.albedo = mix(a1, a2, t);
	p.nrm = mix(textureGrad(nor, st + oa, dx, dy).rg, textureGrad(nor, st + ob, dx, dy).rg, t) * 2.0 - 1.0;
	vec3 m = mix(textureGrad(arm, st + oa, dx, dy).rgb, textureGrad(arm, st + ob, dx, dy).rgb, t);
	p.ao = m.r;
	p.rough = m.g;
	return p;
}

// Mixes two readings.
Photo photo_mix(Photo a, Photo b, float t) {
	Photo p;
	p.albedo = mix(a.albedo, b.albedo, t);
	p.nrm = mix(a.nrm, b.nrm, t);
	p.ao = mix(a.ao, b.ao, t);
	p.rough = mix(a.rough, b.rough, t);
	return p;
}

// A linear colour in sRGB (the standard curve).
vec3 photo_srgb(vec3 c) {
	vec3 lo = c * 12.92;
	vec3 hi = 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055;
	return mix(hi, lo, 1.0 - step(0.0031308, c));
}

// A photograph's colour [albedo] over its mean colour [mean] (linear, as the
// sets store it): its light and dark, 1 on average. Every division by a
// mean goes through here. The Compatibility renderer (the browser's) hands
// a shader colour pictures as stored, in sRGB, where Forward+ and Mobile
// hand them linear, so there the mean is moved into sRGB first; divided by
// the linear mean, the photographed world drew about 2.5 times too bright.
vec3 photo_ratio(vec3 albedo, vec3 mean) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	mean = photo_srgb(mean);
#endif
	return albedo / max(mean, vec3(0.002));
}

// The photograph's colour moved onto [tone] by [amount]: its light and
// dark kept, its mean colour [mean] (linear) swapped for [tone]. 0 leaves
// the photograph as taken.
vec3 photo_tone(vec3 albedo, vec3 mean, vec3 tone, float amount) {
	return mix(albedo, tone * photo_ratio(albedo, mean), amount);
}

// A world normal from a picture's tangent-space normal [nrm], the picture's
// x running along [right] and its y along [up] in the world, its slopes
// made [strength] times as steep.
vec3 photo_normal_axes(vec2 nrm, float strength, vec3 right, vec3 up) {
	vec3 n = normalize(w_nrm);
	vec3 t = normalize(right - n * dot(right, n));
	vec3 b = normalize(up - n * dot(up, n));
	vec2 xy = nrm * strength;
	return normalize(t * xy.x + b * xy.y + n * sqrt(max(1.0 - dot(nrm, nrm), 0.04)));
}

// The same for a reading made with photo() in the surface's own metric
// coordinates.
vec3 photo_surface_normal(vec2 nrm, float strength) {
	return photo_normal_axes(nrm, strength, w_udir, w_vdir);
}

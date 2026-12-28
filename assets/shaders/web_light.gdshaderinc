// The sun in a browser. The renderer used there (Compatibility) draws every
// light that casts shadows in a pass of its own, and lays it over the rest in
// the screen's coding instead of in light: a face in sun and sky comes out
// nearly twice as bright as it is, and its shades hard and burnt. Here the
// sun's pass is told what already lies under it (the sky's light on the same
// surface, and the haze before it), and hands over only what is missing for
// the sum to be right. In the other renderers this file does nothing.
//
// A shader with its own light() ends that function with WEB_SUN_APART. One
// without defines WEB_SPECULAR, its SPECULAR, and WEB_LIGHT before including
// this, and gets the light() the engine would have used. One whose hollows see
// little of the sky defines WEB_HOLLOW, how much of it reaches (a varying).
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY

// The sky's light on what faces up, sideways and down (rgb), told by
// Atmosphere. w of the first: 1 while the sun casts shadows; of the second:
// the exposure.
global uniform vec4 web_sky_up;
global uniform vec4 web_sky_side;
global uniform vec4 web_sky_down;
// The haze: its colour and thickness a metre; and the height it lies to (x),
// how it thickens below that (y) and how far the sun lights it (z).
global uniform vec4 web_fog;
global uniform vec4 web_fog_low;

vec3 web_sky(float up) {
	return mix(web_sky_side.rgb, up > 0.0 ? web_sky_up.rgb : web_sky_down.rgb, abs(up));
}

vec3 web_code(vec3 c) {
	return max(1.055 * pow(max(c, vec3(1e-7)), vec3(0.41666667)) - 0.055, vec3(0.0));
}

#ifndef WEB_HOLLOW
#define WEB_HOLLOW 1.0
#endif

vec3 web_missing(vec3 sunlit, vec3 albedo, float metal, float hollow, vec3 nrm, vec3 view, vec3 light, vec3 light_color, float per_depth, mat4 to_world) {
	float n_up = (to_world * vec4(nrm, 0.0)).y;
	float r_up = (to_world * vec4(reflect(-view, nrm), 0.0)).y;
	vec3 under = (web_sky(n_up) * albedo * (1.0 - metal) + web_sky(r_up) * mix(vec3(0.03), albedo, metal)) * hollow;
	float far = 1.0 / max(per_depth * view.z, 1e-5);
	float haze = 1.0 - exp(-far * web_fog.w);
	float over = (to_world * vec4(-view * far, 1.0)).y - web_fog_low.x;
	haze = min(max(haze, 1.0 - exp(min(0.0, over * web_fog_low.y))), 0.98);
	vec3 lit_haze = web_fog.rgb + light_color * pow(max(dot(-view, light), 0.0), 8.0) * web_fog_low.z;
	float seen = web_sky_side.w;
	under = mix(under, lit_haze, haze) * seen;
	float clear = (1.0 - haze) * seen;
	vec3 more = web_code(under + sunlit * clear) - web_code(under);
	return pow((more + 0.055) / 1.055, vec3(2.4)) / clear;
}

#define WEB_SUN_APART if (LIGHT_IS_DIRECTIONAL && web_sky_up.w > 0.5) { SPECULAR_LIGHT = web_missing(DIFFUSE_LIGHT * ALBEDO * (1.0 - METALLIC) + SPECULAR_LIGHT, ALBEDO, METALLIC, WEB_HOLLOW, NORMAL, VIEW, LIGHT, LIGHT_COLOR, FRAGCOORD.w, INV_VIEW_MATRIX); DIFFUSE_LIGHT = vec3(0.0); }

#ifdef WEB_LIGHT
// As the engine lights a surface that has no light() of its own.
void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float ndv = max(dot(NORMAL, VIEW), 1e-4);
	vec3 h = normalize(VIEW + LIGHT);
	float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float grazing = pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0);
	vec3 lit = LIGHT_COLOR * ATTENUATION;
	float ldh = clamp(dot(LIGHT, h), 0.0, 1.0);
	float edge = 2.0 * ldh * ldh * ROUGHNESS - 0.5;
	float d = ndl / PI * (1.0 + edge * pow(1.0 - ndl, 5.0)) * (1.0 + edge * pow(1.0 - min(ndv, 1.0), 5.0));
	DIFFUSE_LIGHT += lit * d + lit * (1.0 / PI - d) * BACKLIGHT;
	float a = max(ROUGHNESS * ROUGHNESS, 1e-3);
	float k = ndh * a;
	k = a / (1.0 - ndh * ndh + k * k);
	float vis = 0.5 / mix(2.0 * ndl * ndv, ndl + ndv, a);
	vec3 f0 = mix(vec3(0.16 * WEB_SPECULAR * WEB_SPECULAR), ALBEDO, METALLIC);
	vec3 f = f0 + (clamp(50.0 * f0.g, 0.0, 1.0) - f0) * grazing;
	SPECULAR_LIGHT += ndl * k * k / PI * vis * f * lit * SPECULAR_AMOUNT;
	WEB_SUN_APART
}
#endif

#else
#define WEB_SUN_APART
#endif

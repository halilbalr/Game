// One sky for every hour of the siege: Aegean noon, the long gold of evening,
// and the starlit night the city fell. Driven by uniforms from Atmosphere.
shader_type sky;

#include "res://assets/shaders/coding.gdshaderinc"

uniform vec3 zenith_color : source_color = vec3(0.16, 0.34, 0.66);
uniform vec3 horizon_color : source_color = vec3(0.70, 0.80, 0.90);
uniform vec3 ground_color : source_color = vec3(0.30, 0.27, 0.22);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
uniform float sun_size = 0.022;
uniform float sun_glow = 0.6;
uniform float sun_disk_energy = 12.0;
uniform bool moon = false;
uniform float star_intensity = 0.0;
uniform vec3 cloud_color : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 cloud_shadow : source_color = vec3(0.55, 0.60, 0.70);
uniform float cloud_cover = 0.35;
uniform float cloud_speed = 0.004;
uniform vec3 fire_color : source_color = vec3(1.0, 0.35, 0.08);
uniform float fire_glow = 0.0;
uniform float exposure = 1.0;
// The picture's exposure, where the renderer has laid it on the light of the
// sky once already (the browser's does).
uniform float seen_at = 1.0;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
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
	for (int i = 0; i < 5; i++) {
		s += a * vnoise(p);
		// (Each finer layer turned, so that no grid shows through.)
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.02 + vec2(11.3, 7.9);
		a *= 0.5;
	}
	return s;
}

// [t] is TIME, passed in: the Compatibility renderer (phones, browsers)
// does not declare TIME inside a sky shader's own functions, and the whole
// sky then fails to compile and draws black.
float stars(vec3 dir, float t) {
	vec3 p = dir * 190.0;
	vec3 cell = floor(p);
	vec3 f = fract(p) - 0.5;
	float h = hash31(cell);
	float present = step(0.972, h);
	vec3 off = vec3(hash31(cell + 3.1), hash31(cell + 7.7), hash31(cell + 13.3)) - 0.5;
	float d = length(f - off * 0.6);
	// Few are bright and many faint; the bright ones are a pixel or two wide,
	// so that they do not come and go between pixels as the view turns.
	float bright = pow(hash31(cell + 21.0), 5.0);
	float size = mix(0.13, 0.30, bright);
	float twinkle = 0.75 + 0.25 * sin(t * (1.5 + h * 4.0) + h * 40.0);
	return present * smoothstep(size, 0.0, d) * mix(0.22, 2.4, bright) * twinkle;
}

// The river of the sky: a faint band of unresolved stars. Its clouds are laid
// out along the band and across it (radians), so that they are drawn out
// nowhere; the seam of that map lies under the earth.
vec3 river_of_stars(vec3 dir) {
	vec3 axis = normalize(vec3(0.35, 0.5, 0.8));
	vec3 top = normalize(vec3(0.0, 1.0, 0.0) - axis * axis.y);
	float across = asin(clamp(dot(dir, axis), -1.0, 1.0));
	if (abs(across) > 0.6) {
		return vec3(0.0);
	}
	vec2 at = vec2(atan(dot(dir, cross(axis, top)), dot(dir, top)), across);
	// It wanders, and is not equally wide all along.
	vec2 bent = at + (vec2(fbm(at * 3.0 + 4.0), fbm(at * 3.0 + 31.0)) - 0.5) * 0.24;
	float wide = 0.13 + 0.09 * vnoise(vec2(at.x * 1.7, 2.0));
	float band = exp(-pow(abs(bent.y) / wide, 2.0));
	float cloud = smoothstep(0.25, 0.85, fbm(bent * vec2(5.0, 8.0) + 9.0));
	// Dark lanes run down the middle of it, as over any land without lamps.
	float lane = smoothstep(0.42, 0.62, fbm(bent * vec2(4.0, 13.0) + 57.0)) * exp(-pow(abs(bent.y) / (wide * 0.55), 2.0));
	// The nearest of its stars can almost be told apart.
	float dust = 0.75 + 0.5 * vnoise(at * 210.0);
	vec3 hue = mix(vec3(0.46, 0.56, 0.78), vec3(0.72, 0.62, 0.52), band * band * cloud);
	return hue * band * (0.25 + 0.75 * cloud) * (1.0 - 0.75 * lane) * dust * 0.05;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = dir.y;
	vec3 col = mix(web_lin(horizon_color), web_lin(zenith_color), pow(clamp(h, 0.0, 1.0), 0.42));
	if (h < 0.0) {
		col = mix(web_lin(horizon_color), web_lin(ground_color), clamp(-h * 6.0, 0.0, 1.0));
	}

	vec3 light = web_lin(sun_color);
	float sd = 0.0;
	if (LIGHT0_ENABLED) {
		sd = max(dot(dir, LIGHT0_DIRECTION), 0.0);
		// Forward-scatter haze around the light, widest near the horizon.
		float haze = pow(sd, 6.0) * 0.35 + pow(sd, 48.0) * 0.6;
		col += light * haze * sun_glow * (1.0 - clamp(h, 0.0, 1.0) * 0.5);
	}

	if (star_intensity > 0.0 && h > -0.02) {
		float fade = smoothstep(-0.02, 0.25, h);
		col += vec3(0.85, 0.9, 1.0) * stars(dir, TIME) * star_intensity * fade;
		col += river_of_stars(dir) * star_intensity * smoothstep(0.03, 0.55, h);
	}

	float disk = 0.0;
	if (LIGHT0_ENABLED) {
		float ang = acos(clamp(dot(dir, LIGHT0_DIRECTION), -1.0, 1.0));
		disk = smoothstep(sun_size, sun_size * 0.82, ang);
		if (moon) {
			// Mottled lunar face.
			float maria = fbm(dir.xy * 60.0 + dir.z * 40.0);
			col = mix(col, light * sun_disk_energy * (0.65 + 0.5 * maria), disk);
		} else {
			col += light * sun_disk_energy * disk;
		}
	}

	if (cloud_cover > 0.0 && h > 0.0) {
		vec2 cuv = dir.xz / (h + 0.12);
		cuv += vec2(TIME * cloud_speed, TIME * cloud_speed * 0.4);
		float dens = fbm(cuv * 0.55);
		float detail = fbm(cuv * 2.3 + 5.0);
		float c = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.28, dens * 0.75 + detail * 0.25);
		float lit = clamp(0.55 + 0.45 * (dens - detail) * 2.0 + pow(sd, 4.0) * 0.5, 0.0, 1.0);
		vec3 ccol = mix(web_lin(cloud_shadow), web_lin(cloud_color), lit);
		ccol += light * pow(sd, 10.0) * 0.5 * sun_glow;
		float horizon_fade = smoothstep(0.0, 0.18, h);
		col = mix(col, ccol, c * horizon_fade * 0.92 * (1.0 - disk * 0.5));
	}

	if (fire_glow > 0.0) {
		// Underlight from a burning city: strongest low on the sky.
		float low = exp(-max(h, 0.0) * 4.5);
		float flicker = 0.85 + 0.15 * sin(TIME * 2.3) * sin(TIME * 3.7 + 1.0);
		float smoke = fbm(dir.xz * 3.0 / (abs(h) + 0.3) + vec2(TIME * 0.02, 0.0));
		col = mix(col, col * 0.4, smoke * fire_glow * 0.6 * smoothstep(0.0, 0.4, h));
		col += web_lin(fire_color) * low * fire_glow * flicker * (0.5 + 0.7 * smoke);
	}

	// (A sky, too, is taken in the screen's coding there: uncoded, it would be
	// darkened twice, and all the shade in the world with it.)
	COLOR = web_out(col * exposure / (AT_CUBEMAP_PASS ? seen_at : 1.0));
}

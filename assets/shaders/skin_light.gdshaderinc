// How light falls on living skin, on wet eyes and on teeth (skin.gdshader).
// Light that goes into flesh comes out again beside where it fell, red
// farther than green and green farther than blue: so each colour sees the
// skin's relief as sharp as it can, and turns into shade that much softer.
// The shader that includes this has: uniform float scatter; varying vec3
// v_round; varying float v_thin, v_skin, v_wet, v_oil, v_eye.

// The share of light a surface [a] rough throws back into the eye.
float lobe(float ndh, float a) {
	float a2 = a * a * a * a;
	float d = ndh * ndh * (a2 - 1.0) + 1.0;
	return a2 / (PI * d * d);
}

#include "res://assets/shaders/web_light.gdshaderinc"

void light() {
	vec3 lit = LIGHT_COLOR / PI * ATTENUATION;
	float ndl = dot(NORMAL, LIGHT);
	float broad = dot(v_round, LIGHT);
	float s = scatter * v_skin;
	// Red sees mostly the broad form, blue every pore.
	vec3 falls = mix(vec3(ndl), vec3(mix(ndl, broad, 0.75), mix(ndl, broad, 0.4), mix(ndl, broad, 0.2)), s);
	vec3 wrap = vec3(0.24, 0.12, 0.08) * s;
	vec3 d = clamp((falls + wrap) / (1.0 + wrap), 0.0, 1.0);
	// (Squared at its foot, or the turn into shade would show as a line.)
	d = mix(d, d * d * (3.0 - 2.0 * d), 0.35 * s);
	DIFFUSE_LIGHT += d * lit;
	// Through an ear or the wing of a nose, from behind.
	float through = v_thin * s * pow(clamp(dot(VIEW, -normalize(LIGHT + v_round * 0.35)), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += vec3(1.0, 0.24, 0.1) * through * 1.6 * LIGHT_COLOR / PI * mix(ATTENUATION, 1.0, 0.25);
	// The sheen: one lobe for the skin, a sharper one for the oil on it.
	if (ndl > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float ldh = clamp(dot(LIGHT, h), 0.0, 1.0);
		float ndv = max(dot(NORMAL, VIEW), 0.05);
		float f = 0.028 + 0.972 * pow(1.0 - ldh, 5.0);
		float a = max(ROUGHNESS, 0.05);
		float both = mix(lobe(ndh, a), lobe(ndh, a * 0.6), 0.22 * s);
		float vis = 0.25 / mix(ndl * ndv, 1.0, a * a * 0.5 + 0.04);
		float keep = 1.0 - 0.35 * (1.0 - v_oil) * s;
		SPECULAR_LIGHT += min(both * vis * f * ndl * keep, 6.0) * LIGHT_COLOR * ATTENUATION * 1.15;
		// A small hard glint of every light on what is wet.
		SPECULAR_LIGHT += v_wet * smoothstep(0.35, 0.7, pow(ndh, 260.0)) * 1.4 * min(ATTENUATION, 1.0) * LIGHT_COLOR / PI;
	}
	// The sky seen in an eye, high on one side of it: without it no eye lives.
	if (v_eye > 0.0) {
		float sky = dot(NORMAL, normalize(vec3(-0.38, 0.46, 0.62) + VIEW));
		SPECULAR_LIGHT += v_eye * (smoothstep(0.986, 0.994, sky) * 0.55 + smoothstep(0.9, 1.0, sky) * 0.05) * mix(0.35, 1.0, min(ATTENUATION, 1.0)) * LIGHT_COLOR / PI;
	}
	// Down on the skin's edge takes the light where it grazes.
	float edge = pow(1.0 - clamp(dot(v_round, VIEW), 0.0, 1.0), 4.0);
	DIFFUSE_LIGHT += edge * 0.35 * s * smoothstep(-0.2, 0.4, broad) * lit;
	WEB_SUN_APART
}

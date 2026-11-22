// The film look over the whole picture: a soft vignette and a fine grain
// that changes 24 times a second, like film. Drawn as one translucent layer
// (no screen read), so it costs next to nothing on any renderer.
// See src/missions/cinema.gd.
shader_type canvas_item;

uniform float vignette = 0.32;  // darkening at the corners, 0..1
uniform float grain = 0.035;    // grain strength, 0..1
uniform float aspect = 1.78;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 c = (UV - 0.5) * vec2(aspect, 1.0);
	float v = smoothstep(0.45, 1.15, length(c)) * vignette;
	float g = hash(floor(FRAGCOORD.xy * 0.75) + floor(TIME * 24.0) * vec2(17.0, 29.0));
	// Grain: a speck lighter or darker than the picture, a little warm in the
	// light and cool in the dark.
	vec3 speck = g > 0.5 ? vec3(1.0, 0.97, 0.9) : vec3(0.0, 0.02, 0.05);
	float ga = abs(g - 0.5) * 2.0 * grain;
	// The two layers (black vignette, then grain) as one.
	float a = 1.0 - (1.0 - v) * (1.0 - ga);
	COLOR = vec4(speck * ga / max(a, 1e-4), a);
}

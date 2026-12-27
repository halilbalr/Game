// The dark of an opening: a window, the water of a well. A window built as
// lit (vertex alpha 0.5, see TroyBuilder._window) glows with lamplight
// within at night (window_glow, set by Atmosphere), each a little unsteady.
// Compatibility (web), Mobile and Forward+ alike; no texture reads.
shader_type spatial;
render_mode cull_back;

#include "res://assets/shaders/coding.gdshaderinc"

uniform float window_glow = 0.0;
uniform vec3 lamp_color : source_color = vec3(1.0, 0.56, 0.24);
// How far a lit window's alpha may be from 0.5 and still count as lit.
const float LIT_BAND = 0.15;

void fragment() {
	ALBEDO = web_out(vec3(0.015, 0.012, 0.01));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float lit = 1.0 - step(LIT_BAND, abs(COLOR.a - 0.5));
	// Each window its own flicker, from where it is.
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float seed = fract(sin(dot(floor(w.xz * 0.5), vec2(12.9898, 78.233))) * 43758.5453);
	float flicker = 0.85 + 0.15 * sin(TIME * (2.0 + seed * 3.0) + seed * 40.0);
	EMISSION = web_out(web_lin(lamp_color) * window_glow * lit * flicker * (0.6 + 0.6 * seed));
}

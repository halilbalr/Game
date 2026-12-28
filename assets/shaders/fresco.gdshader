// Fine lime plaster, brushed smooth, and the painting on it: the walls of a
// lord's hall. Painted, it is one band along the wall: spirals running into
// one another, blue on cream with a red heart, between lines of red, ochre
// and black, as in the houses of Mycenae and Pylos. Vertex alpha carries the
// height up the piece (0 at its foot, 1 at its top); a piece with a band is
// band_height metres high.
// Forward+, Mobile and Compatibility alike; no texture reads.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

#include "res://assets/shaders/coding.gdshaderinc"

#include "world_common.gdshaderinc"

group_uniforms plaster;
uniform vec3 lime_color : source_color = vec3(0.86, 0.80, 0.68);
// How unevenly it was brushed on, and how much the brush left standing.
uniform float brushed = 1.0;
uniform float soot = 0.0;
group_uniforms;

group_uniforms band;
uniform bool painted = false;
// Height of the whole band, and the radius of its spirals (m).
uniform float band_height = 0.62;
uniform float spiral_radius = 0.135;
// Width of a painted line of the spiral (m).
uniform float line_width = 0.019;
uniform vec3 ground_color : source_color = vec3(0.88, 0.80, 0.62);
uniform vec3 spiral_color : source_color = vec3(0.13, 0.25, 0.40);
uniform vec3 heart_color : source_color = vec3(0.56, 0.13, 0.08);
uniform vec3 ochre_color : source_color = vec3(0.76, 0.50, 0.16);
uniform vec3 black_color : source_color = vec3(0.07, 0.06, 0.06);
// How much of the paint has gone.
uniform float worn : hint_range(0.0, 1.0) = 0.3;
group_uniforms;

// One spiral to the next, in radii: the line between them leaves each at a
// tangent only when this is over PI.
const float STEP = 3.45;
// Turns of each spiral's two arms from its heart to its rim.
const float TURNS = 1.35;

// How far [p] (metres along the band and over its middle) is from the painted
// line that runs through all the spirals.
float to_spiral(vec2 p) {
	float w = STEP * spiral_radius;
	float n = floor(p.x / w + 0.5);
	vec2 q = vec2(p.x - n * w, p.y);
	float r = length(q);
	float k = TAU * TURNS / spiral_radius;
	// Two arms, wound outward clockwise, that reach the rim at its top and foot.
	float turn = atan(q.y, q.x) + k * (r - spiral_radius) - PI * 0.5;
	float off = mod(turn + PI * 0.5, PI) - PI * 0.5;
	float arms = abs(off) * r / sqrt(1.0 + k * k * r * r);
	// And over from the top of one to the foot of the next.
	float x = p.x - floor(p.x / w) * w;
	float slope = spiral_radius * PI / w * sin(PI * x / w);
	float over = abs(p.y - spiral_radius * cos(PI * x / w)) / sqrt(1.0 + slope * slope);
	float rim = step(spiral_radius, r);
	return mix(arms, over, rim);
}

vec3 band(vec2 uv, float up, float px) {
	float y = (up - 0.5) * band_height;
	vec3 c = web_lin(ground_color);
	float s = to_spiral(vec2(uv.x, y));
	c = mix(c, web_lin(spiral_color), 1.0 - smoothstep(line_width - px, line_width + px, s));
	// The heart of each: a red disc in a black ring.
	float w = STEP * spiral_radius;
	float r = length(vec2(uv.x - floor(uv.x / w + 0.5) * w, y));
	c = mix(c, web_lin(black_color), 1.0 - smoothstep(0.034 - px, 0.034 + px, r));
	c = mix(c, web_lin(heart_color), 1.0 - smoothstep(0.026 - px, 0.026 + px, r));
	// Lines along it, from the edge in: red, a black thread, ochre, a thread.
	float e = band_height * 0.5 - abs(y);
	c = mix(c, web_lin(black_color), 1.0 - smoothstep(0.118 - px, 0.118 + px, e));
	c = mix(c, web_lin(ochre_color), 1.0 - smoothstep(0.110 - px, 0.110 + px, e));
	c = mix(c, web_lin(black_color), 1.0 - smoothstep(0.076 - px, 0.076 + px, e));
	c = mix(c, web_lin(heart_color), 1.0 - smoothstep(0.068 - px, 0.068 + px, e));
	return c;
}

void vertex() {
	WORLD_UV(VERTEX, NORMAL, MODEL_MATRIX)
}

float relief(vec2 uv) {
	return (fbm(uv * vec2(2.6, 3.4)) - 0.5) * 0.010 + (vnoise(uv * vec2(9.0, 34.0)) - 0.5) * 0.0016;
}

void fragment() {
	float px = max(length(dFdx(uv_m)), length(dFdy(uv_m))) * 0.7;
	float broad = fbm(uv_m * 0.9 + 4.0);
	vec3 lime = web_lin(lime_color) * COLOR.rgb;
	// Where the damp has been, and where the smoke of years has gone up.
	lime *= 0.86 + 0.26 * broad;
	lime = mix(lime, lime * vec3(0.93, 0.84, 0.70), smoothstep(0.45, 0.8, fbm(uv_m * 0.45 + 21.0)));
	float rough = 0.82;
	if (painted) {
		vec3 paint = band(uv_m, COLOR.a, px);
		// The brush went on unevenly, and here and there it has come away.
		paint *= 0.88 + 0.24 * fbm(uv_m * vec2(5.0, 14.0));
		float gone = smoothstep(1.0 - worn * 0.55, 1.0 - worn * 0.55 + 0.08, fbm(uv_m * 5.5 + 9.0));
		lime = mix(paint, lime, gone);
		rough = 0.7;
	}
	lime = mix(lime, vec3(0.045, 0.04, 0.035), soot * smoothstep(0.25, 0.85, broad + COLOR.a * 0.3));
	ALBEDO = web_out(lime);
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	float fade = detail_fade(uv_m, 0.06);
	if (fade > 0.01 && detail_scale > 0.5) {
		float e = 0.012;
		float h0 = relief(uv_m);
		vec2 grad = vec2(relief(uv_m + vec2(e, 0.0)) - h0, relief(uv_m + vec2(0.0, e)) - h0) / e;
		NORMAL = bump_normal(grad, brushed * fade, VIEW_MATRIX);
	}
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.25
#include "res://assets/shaders/web_light.gdshaderinc"

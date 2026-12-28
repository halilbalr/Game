// The wood an axe lays bare (Felling): pale sapwood round darker heart, the
// year rings where they are cut across, and the facets of the strokes. UV is
// the place in the trunk, metres from its middle; UV2.x the metres to the bark.
shader_type spatial;
render_mode cull_back;

#include "res://assets/shaders/coding.gdshaderinc"
#include "world_common.gdshaderinc"

uniform vec3 sapwood : source_color = vec3(0.76, 0.59, 0.36);
uniform vec3 heartwood : source_color = vec3(0.60, 0.38, 0.20);
uniform vec3 bast : source_color = vec3(0.33, 0.20, 0.11);

void fragment() {
	float r = length(UV * vec2(1.0, 1.08)) + 0.012 * vnoise(UV * 14.0);
	float ring = 0.5 + 0.5 * sin(r * 520.0 + 5.0 * vnoise(vec2(r * 40.0, 3.0)));
	// (Evened out where they are finer than the picture.)
	ring = mix(ring, 0.5, smoothstep(0.3, 1.2, fwidth(r) * 520.0 / 3.14159265));
	vec3 col = mix(web_lin(heartwood), web_lin(sapwood), smoothstep(0.03, 0.13, r));
	col *= 0.80 + 0.28 * ring;
	// Every stroke leaves its own flat, and torn fibres between them.
	vec2 at = UV * vec2(11.0, 26.0);
	float flat_ = vnoise(floor(at + vnoise(at * 0.7) * 1.6) * 1.37);
	float torn = vnoise(UV * vec2(160.0, 30.0));
	col *= 0.80 + 0.26 * flat_ + 0.14 * torn;
	// The bast under the bark.
	col = mix(web_lin(bast), col, smoothstep(0.004, 0.013, UV2.x));
	ALBEDO = web_out(col);
	NORMAL = normalize(NORMAL + (vec3(flat_, vnoise(at * 1.3 + 9.0), torn) - 0.5) * 0.5);
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	// Deep in it there is less of the sky.
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.3
#include "res://assets/shaders/web_light.gdshaderinc"

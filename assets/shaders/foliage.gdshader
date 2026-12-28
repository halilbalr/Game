// Tufts of grass, meadow flowers and low scrub (Clutter), moved by the wind
// and by people (foliage_sway). Colour is painted per vertex; the light falls
// on it as on the ground it stands in, and shines a little through the blades.
// Targets: Forward+, Mobile and Compatibility. Cost: vertex work only (three
// sines and four distances a vertex); no texture is read.
shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

#include "res://assets/shaders/coding.gdshaderinc"

#include "foliage_sway.gdshaderinc"

group_uniforms surface;
uniform float rough = 0.85;
uniform float shine_through = 0.35; // light let through a blade

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 up = vec3(0.0, 1.0, 0.0);
	sway(root, VERTEX.x - root.x, VERTEX, up);
	NORMAL = up;
}

void fragment() {
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ALBEDO = web_out(col);
	ROUGHNESS = rough;
	SPECULAR = 0.2;
	BACKLIGHT = col * shine_through;
	// Lit from above on both faces: a blade has no dark side at this size.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.2
#include "res://assets/shaders/web_light.gdshaderinc"

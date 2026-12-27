// The leaves of trees (Arbor). The crown breathes in the wind and each sprig
// flutters at its tip. One texture read a pixel (leaf_look.gdshaderinc).
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

#include "leaf_look.gdshaderinc"

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float slow = sin(TIME * 1.1 + at.x * 0.35 + at.z * 0.27);
	float quick = sin(TIME * 4.3 + at.x * 2.1 + at.y * 2.7 + UV2.x * 6.0);
	where = VERTEX;
	// (UV2.y: how far out on its sprig.)
	VERTEX += vec3(0.05 * slow, 0.0, 0.03 * slow) + vec3(0.03, 0.022, -0.022) * quick * UV2.y;
}

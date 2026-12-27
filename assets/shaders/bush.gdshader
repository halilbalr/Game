// The leaves of bushes (Arbor.bush): as the trees' (leaf_look.gdshaderinc),
// leaning in the wind and pushed aside by whoever wades through them.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, world_vertex_coords;

#include "leaf_look.gdshaderinc"
#include "foliage_sway.gdshaderinc"

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	where = VERTEX - root;
	sway(root, UV2.x, VERTEX, NORMAL);
}

// The bark of a tree (Tree): a photographed one (Poly Haven, CC0) toned to its
// kind, wound round trunk and limbs by the mesh's own coordinates in metres;
// deeper furrows toward the foot, lichen on the side away from the sun.
shader_type spatial;
render_mode cull_back;

#include "bark_look.gdshaderinc"

#define WEB_LIGHT
#define WEB_SPECULAR 0.2
#include "res://assets/shaders/web_light.gdshaderinc"

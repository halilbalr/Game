// Bark that an axe has cut into (Felling): as bark.gdshader, with the wedge
// taken out of it. (Its own shader: a tree that nobody fells need not ask.)
shader_type spatial;
render_mode cull_back;

#define FELLED
#include "bark_look.gdshaderinc"

#define WEB_LIGHT
#define WEB_SPECULAR 0.2
#include "res://assets/shaders/web_light.gdshaderinc"

// Colours in light, whatever the renderer. The browser's (Compatibility) hands
// a shader its source_color colours and pictures as the screen codes them, and
// takes ALBEDO and EMISSION back so; the others deal in light. Everything a
// shader mixes, shades and darkens is meant in light: web_lin() for what comes
// in, web_out() for what goes out, and a stone has one colour everywhere.
#ifndef WEB_CODING
#define WEB_CODING
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 web_lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

vec3 web_out(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2));
}
#else
vec3 web_lin(vec3 c) {
	return c;
}

vec3 web_out(vec3 c) {
	return c;
}
#endif
#endif

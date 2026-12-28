// A drop of blood in flight (Blood.spray): a quad drawn out along the way it
// flies (the particle's own Y) and turned to face the eye. No two alike, and
// with the light on its wet back.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, shadows_disabled;

#include "res://assets/shaders/coding.gdshaderinc"

uniform vec3 blood : source_color = vec3(0.34, 0.012, 0.01);

varying float own;

void vertex() {
	own = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	mat4 mv = MODELVIEW_MATRIX;
	vec3 mid = mv[3].xyz;
	vec3 along = mv[1].xyz;
	float size = length(along);
	along /= max(size, 1e-5);
	vec3 side = normalize(cross(along, normalize(-mid)));
	// Long and thin, or short and fat; the smallest of them many.
	float fat = mix(0.35, 1.0, own * own);
	float drawn = mix(5.0, 1.8, own);
	vec3 p = mid + (side * VERTEX.x * fat + along * VERTEX.y * fat * drawn) * size;
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
	VERTEX = p;
	NORMAL = normalize(-mid);
	TANGENT = side;
	BINORMAL = along;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// A head and a tail that thins out behind it, its edge uneven.
	float w = mix(1.0, 0.16, smoothstep(-0.2, 1.0, p.y)) * sqrt(max(1.0 - p.y * p.y, 0.0));
	w *= 0.9 + 0.1 * sin(p.y * 4.0 + own * 40.0);
	float x = p.x / max(w, 0.001);
	if (abs(x) > 1.0) {
		discard;
	}
	vec3 n = normalize(TANGENT * x + BINORMAL * p.y * -0.5 + NORMAL * sqrt(max(1.0 - x * x, 0.05)));
	NORMAL = n;
	ALBEDO = web_out(web_lin(blood) * mix(0.6, 1.25, x * x));
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.6
#include "res://assets/shaders/web_light.gdshaderinc"
